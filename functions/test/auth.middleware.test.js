const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const express = require('express');
const request = require('supertest');
const {
  createAuthMiddleware,
  requireRole,
} = require('../src/middleware/auth.middleware');
const { errorMiddleware } = require('../src/middleware/error.middleware');
const { sendSuccess } = require('../src/utils/response');

function createHarness({
  verifyIdToken = async () => ({ uid: 'user-123', email: 'person@example.com' }),
  userExists = true,
  userData = { role: 'employer' },
  firestoreError,
} = {}) {
  const tokenVerifier = { verifyIdToken };
  const userStore = {
    collection(name) {
      assert.equal(name, 'users');
      return {
        doc(uid) {
          assert.equal(uid, 'user-123');
          return {
            async get() {
              if (firestoreError) throw firestoreError;
              return {
                exists: userExists,
                data: () => userData,
              };
            },
          };
        },
      };
    },
  };
  const app = express();
  app.get(
    '/protected',
    createAuthMiddleware({ tokenVerifier, userStore }),
    (req, res) => sendSuccess(res, req.user),
  );
  app.use(errorMiddleware);
  return app;
}

describe('auth middleware', () => {
  it('rejects missing and malformed bearer tokens with 401', async () => {
    const app = createHarness();

    for (const authorization of [undefined, 'Basic abc', 'Bearer', 'Bearer one two']) {
      const response = await request(app)
        .get('/protected')
        .set(authorization ? 'Authorization' : 'X-Test', authorization || 'missing');

      assert.equal(response.status, 401);
      assert.equal(response.body.error.code, 'UNAUTHORIZED');
    }
  });

  it('rejects invalid and expired tokens with 401', async () => {
    for (const tokenError of [
      new Error('invalid token'),
      Object.assign(new Error('expired token'), { code: 'auth/id-token-expired' }),
    ]) {
      const app = createHarness({
        verifyIdToken: async () => {
          throw tokenError;
        },
      });
      const response = await request(app)
        .get('/protected')
        .set('Authorization', 'Bearer token');

      assert.equal(response.status, 401);
      assert.equal(response.body.error.code, 'UNAUTHORIZED');
    }
  });

  it('attaches the verified identity and role for an existing user', async () => {
    const response = await request(createHarness())
      .get('/protected')
      .set('Authorization', 'Bearer token');

    assert.equal(response.status, 200);
    assert.deepEqual(response.body.data, {
      uid: 'user-123',
      email: 'person@example.com',
      role: 'employer',
    });
  });

  it('attaches a null role when the Firestore user does not exist', async () => {
    const response = await request(createHarness({ userExists: false }))
      .get('/protected')
      .set('Authorization', 'Bearer token');

    assert.equal(response.status, 200);
    assert.deepEqual(response.body.data, {
      uid: 'user-123',
      email: 'person@example.com',
      role: null,
    });
  });

  it('normalizes a null role in an existing user document', async () => {
    const response = await request(createHarness({ userData: { role: null } }))
      .get('/protected')
      .set('Authorization', 'Bearer token');

    assert.equal(response.body.data.role, null);
  });

  it('passes Firestore failures to error middleware', async () => {
    const response = await request(
      createHarness({ firestoreError: new Error('Firestore unavailable') }),
    )
      .get('/protected')
      .set('Authorization', 'Bearer token');

    assert.equal(response.status, 500);
    assert.equal(response.body.error.code, 'INTERNAL_SERVER_ERROR');
  });

  it('rejects unverified email tokens with 403 EMAIL_NOT_VERIFIED', async () => {
    const response = await request(
      createHarness({
        verifyIdToken: async () => ({
          uid: 'user-123',
          email: 'person@example.com',
          email_verified: false,
        }),
      }),
    )
      .get('/protected')
      .set('Authorization', 'Bearer token');

    assert.equal(response.status, 403);
    assert.equal(response.body.error.code, 'EMAIL_NOT_VERIFIED');
  });
});

describe('requireRole', () => {
  function createRoleApp(role) {
    const app = express();
    app.get(
      '/role',
      (req, res, next) => {
        if (role !== undefined) req.user = { uid: 'user-123', role };
        next();
      },
      requireRole('employer', 'admin'),
      (req, res) => sendSuccess(res, { allowed: true }),
    );
    return app;
  }

  it('allows an authorized role', async () => {
    const response = await request(createRoleApp('employer')).get('/role');
    assert.equal(response.status, 200);
    assert.deepEqual(response.body.data, { allowed: true });
  });

  it('returns 403 for null roles, missing users, and unauthorized roles', async () => {
    for (const role of [null, undefined, 'job_seeker']) {
      const response = await request(createRoleApp(role)).get('/role');
      assert.equal(response.status, 403);
      assert.equal(response.body.error.code, 'FORBIDDEN');
    }
  });
});

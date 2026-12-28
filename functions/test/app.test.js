const assert = require('node:assert/strict');
const { afterEach, describe, it } = require('node:test');
const request = require('supertest');
const app = require('../src/app');
const { errorMiddleware, HttpError } = require('../src/middleware/error.middleware');
const { errorResponse, successResponse } = require('../src/utils/response');

const previousNodeEnv = process.env.NODE_ENV;

afterEach(() => {
  if (previousNodeEnv === undefined) {
    delete process.env.NODE_ENV;
  } else {
    process.env.NODE_ENV = previousNodeEnv;
  }
});

describe('API app', () => {
  it('serves the health endpoint', async () => {
    const response = await request(app).get('/health');

    assert.equal(response.status, 200);
    assert.deepEqual(response.body, {
      success: true,
      data: { status: 'ok' },
    });
  });

  it('returns a consistent not-found response', async () => {
    const response = await request(app).get('/unknown');

    assert.equal(response.status, 404);
    assert.deepEqual(response.body, {
      success: false,
      error: {
        code: 'NOT_FOUND',
        message: 'The requested resource was not found.',
      },
    });
  });
  it("mounts POST /auth/register and requires authentication", async () => {
    const response = await request(app)
      .post("/auth/register")
      .send({ fullName: "Test User", role: "jobSeeker" });

    assert.equal(response.status, 401);
    assert.equal(response.body.error.code, "UNAUTHORIZED");
  });

  it("mounts GET /auth/me and requires authentication", async () => {
    const response = await request(app).get("/auth/me");

    assert.equal(response.status, 401);
    assert.equal(response.body.error.code, "UNAUTHORIZED");
  });

  it("mounts GET /profile/seeker and requires authentication", async () => {
    const response = await request(app).get("/profile/seeker");

    assert.equal(response.status, 401);
    assert.equal(response.body.error.code, "UNAUTHORIZED");
  });
});

describe('response helpers', () => {
  it('formats success and error responses consistently', () => {
    assert.deepEqual(successResponse({ value: 1 }), {
      success: true,
      data: { value: 1 },
    });
    assert.deepEqual(errorResponse('INVALID', 'Invalid request.'), {
      success: false,
      error: { code: 'INVALID', message: 'Invalid request.' },
    });
  });
});

describe('error middleware', () => {
  function createErrorApp(error) {
    const app = require('express')();
    app.get('/error', (req, res, next) => next(error));
    app.use(errorMiddleware);
    return app;
  }

  it('uses the status and message from an HttpError', async () => {
    const response = await request(
      createErrorApp(new HttpError(422, 'INVALID_INPUT', 'Input is invalid.')),
    ).get('/error');

    assert.equal(response.status, 422);
    assert.deepEqual(response.body.error, {
      code: 'INVALID_INPUT',
      message: 'Input is invalid.',
    });
  });

  it('hides unexpected error details in production', async () => {
    process.env.NODE_ENV = 'production';
    const response = await request(
      createErrorApp(new Error('database password leaked')),
    ).get('/error');

    assert.equal(response.status, 500);
    assert.deepEqual(response.body.error, {
      code: 'INTERNAL_SERVER_ERROR',
      message: 'An unexpected error occurred.',
    });
    assert.equal(JSON.stringify(response.body).includes('password'), false);
  });

  it('hides server error details from HttpErrors in production', async () => {
    process.env.NODE_ENV = 'production';
    const response = await request(
      createErrorApp(new HttpError(500, 'INTERNAL', 'private server detail')),
    ).get('/error');

    assert.equal(response.status, 500);
    assert.deepEqual(response.body.error, {
      code: 'INTERNAL_SERVER_ERROR',
      message: 'An unexpected error occurred.',
    });
  });

  it('maps malformed JSON to a safe 400 response', async () => {
    const app = require('express')();
    app.use(require('express').json());
    app.post('/json', (req, res) => res.sendStatus(200));
    app.use(errorMiddleware);

    const response = await request(app)
      .post('/json')
      .set('Content-Type', 'application/json')
      .send('{"broken":');

    assert.equal(response.status, 400);
    assert.equal(response.body.error.code, 'BAD_REQUEST');
  });
});

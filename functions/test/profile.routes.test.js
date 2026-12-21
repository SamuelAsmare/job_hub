const test = require('node:test');
const assert = require('node:assert/strict');
const express = require('express');
const request = require('supertest');

const { createProfileRouter } = require('../src/routes/profile.routes');
const { errorMiddleware } = require('../src/middleware/error.middleware');

function createApp(role = 'jobSeeker') {
  const app = express();
  app.use(express.json());

  const authMiddleware = (req, res, next) => {
    req.user = { uid: 'user-123', role };
    next();
  };

  const profileService = {
    async getSeekerProfile(uid) {
      return { userId: uid, bio: null, skills: [] };
    },

    async updateSeekerProfile(uid, updates) {
      return { userId: uid, ...updates };
    },
  };

  app.use(
    '/profile',
    createProfileRouter({ authMiddleware, profileService }),
  );
  app.use(errorMiddleware);

  return app;
}

test('GET /profile/seeker returns the authenticated seeker profile', async () => {
  const response = await request(createApp()).get('/profile/seeker');

  assert.equal(response.status, 200);
  assert.equal(response.body.data.userId, 'user-123');
});

test('PUT /profile/seeker updates the authenticated seeker profile', async () => {
  const response = await request(createApp())
    .put('/profile/seeker')
    .send({ bio: 'Software developer', skills: ['Flutter'] });

  assert.equal(response.status, 200);
  assert.equal(response.body.data.bio, 'Software developer');
  assert.deepEqual(response.body.data.skills, ['Flutter']);
});

test('PUT /profile/seeker rejects invalid profile data', async () => {
  const response = await request(createApp())
    .put('/profile/seeker')
    .send({ skills: 'Flutter' });

  assert.equal(response.status, 400);
  assert.equal(response.body.success, false);
});

test('employers cannot access seeker self-profile endpoints', async () => {
  const response = await request(createApp('employer'))
    .get('/profile/seeker');

  assert.equal(response.status, 403);
});
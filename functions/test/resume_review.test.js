const assert = require('node:assert/strict');
const express = require('express');
const request = require('supertest');
const { test } = require('node:test');

const { errorMiddleware } = require('../src/middleware/error.middleware');
const { requireRole } = require('../src/middleware/auth.middleware');
const { createResumeReviewController } = require('../src/controllers/resume_review.controller');
const { createApplicationsRouter } = require('../src/routes/applications.routes');
const {
  DEFAULT_MODEL,
  GROQ_COMPLETIONS_URL,
  createResumeReviewService,
} = require('../src/services/resume_review.service');

const validReview = {
  summary: 'A clear resume with relevant experience.',
  strengths: ['Strong technical background'],
  improvements: ['Add more outcome metrics'],
  tailoredTips: ['Highlight Flutter project work'],
};

function createTestApp({ role = 'jobSeeker', service } = {}) {
  const app = express();
  app.use(express.json());
  app.use(
    '/applications',
    createApplicationsRouter({
      authenticate: (req, res, next) => {
        req.user = { uid: 'seeker_1', role };
        next();
      },
      roleMiddleware: requireRole,
      resumeReviewController: createResumeReviewController(service),
    }),
  );
  app.use(errorMiddleware);
  return app;
}

test('Groq service sends a structured review request and parses its result', async () => {
  let capturedUrl;
  let capturedOptions;
  const service = createResumeReviewService({
    apiKey: 'test-key-not-a-real-credential',
    fetchImpl: async (url, options) => {
      capturedUrl = url;
      capturedOptions = options;
      return {
        ok: true,
        status: 200,
        json: async () => ({
          choices: [{ message: { content: JSON.stringify(validReview) } }],
        }),
      };
    },
  });

  const result = await service.reviewResume({
    resumeText: 'Resume text',
    jobTitle: 'Flutter Engineer',
    jobDescription: 'Build mobile applications.',
  });

  assert.equal(capturedUrl, GROQ_COMPLETIONS_URL);
  assert.equal(capturedOptions.method, 'POST');
  assert.equal(capturedOptions.headers.Authorization, 'Bearer test-key-not-a-real-credential');
  const body = JSON.parse(capturedOptions.body);
  assert.equal(body.model, DEFAULT_MODEL);
  assert.deepEqual(body.response_format, { type: 'json_object' });
  assert.match(body.messages[1].content, /Flutter Engineer/);
  assert.match(body.messages[1].content, /Resume text/);
  assert.deepEqual(result, validReview);
});

test('Groq service reports when the API key is not configured', async () => {
  const service = createResumeReviewService({ apiKey: '' });

  await assert.rejects(
    service.reviewResume({ resumeText: 'Resume', jobTitle: '', jobDescription: '' }),
    {
      status: 503,
      code: 'AI_REVIEW_NOT_CONFIGURED',
    },
  );
});

test('review requires consent and returns tailored feedback to a job seeker', async () => {
  const service = {
    async reviewResume(payload) {
      assert.equal(payload.resumeText, 'Private resume');
      return validReview;
    },
  };
  const app = createTestApp({ service });
  const denied = await request(app).post('/applications/resume-review')
    .send({ resumeText: 'Private resume' });
  assert.equal(denied.status, 422);
  assert.equal(denied.body.error.code, 'CONSENT_REQUIRED');
  const response = await request(app)
    .post('/applications/resume-review')
    .send({ resumeText: 'Private resume', consent: true });
  assert.equal(response.status, 200);
  assert.deepEqual(response.body.data, validReview);
  const forbidden = await request(createTestApp({ role: 'employer', service }))
    .post('/applications/resume-review')
    .send({ resumeText: 'Private resume', consent: true });
  assert.equal(forbidden.status, 403);
});

test('document review extracts text after consent and rejects invalid files', async () => {
  let extracted = 0;
  const app = createTestApp({
    service: { async reviewResume({ resumeText }) {
      assert.equal(resumeText, 'Extracted resume');
      return validReview;
    } },
  });
  const invalid = await request(app).post('/applications/resume-review')
    .send({ consent: true, document: { type: 'pdf', base64: 'bm90IGEgcGRm' } });
  assert.equal(invalid.status, 422);
  const missingConsent = await request(app).post('/applications/resume-review')
    .send({ document: { type: 'pdf', base64: 'bm90IGEgcGRm' } });
  assert.equal(missingConsent.body.error.code, 'CONSENT_REQUIRED');
  const custom = createResumeReviewController({
    async reviewResume({ resumeText }) {
      assert.equal(resumeText, 'Extracted resume');
      return validReview;
    },
  }, async () => { extracted++; return 'Extracted resume'; });
  const response = { status() { return this; }, json(body) { this.body = body; return this; } };
  await custom.review({ body: { consent: true, document: { type: 'pdf', base64: 'YWJj' } } },
    response, (error) => { throw error; });
  assert.equal(extracted, 1);
  assert.deepEqual(response.body.data, validReview);
});

test('Groq provider failures are returned without exposing provider details', async () => {
  const service = createResumeReviewService({
    apiKey: 'test-key-not-a-real-credential',
    fetchImpl: async () => ({
      ok: false,
      status: 401,
      json: async () => ({ error: { message: 'private upstream detail' } }),
    }),
  });

  await assert.rejects(
    service.reviewResume({ resumeText: 'Resume', jobTitle: '', jobDescription: '' }),
    (error) => {
      assert.equal(error.status, 502);
      assert.equal(error.code, 'AI_REVIEW_PROVIDER_ERROR');
      assert.doesNotMatch(error.message, /private upstream detail/);
      return true;
    },
  );
});

test('Groq token or quota limit returns 429 with clear message even in production', async () => {
  const prevEnv = process.env.NODE_ENV;
  process.env.NODE_ENV = 'production';
  try {
    const service = createResumeReviewService({
      apiKey: 'test-key-not-a-real-credential',
      fetchImpl: async () => ({
        ok: false,
        status: 429,
        json: async () => ({
          error: {
            code: 'rate_limit_exceeded',
            message: 'Rate limit reached for tokens per minute',
          },
        }),
      }),
    });

    const response = await request(createTestApp({ service }))
      .post('/applications/resume-review')
      .send({ resumeText: 'Resume text', consent: true });

    assert.equal(response.status, 429);
    assert.equal(response.body.error.code, 'AI_REVIEW_QUOTA_EXCEEDED');
    assert.match(response.body.error.message, /token limit or quota/i);
  } finally {
    process.env.NODE_ENV = prevEnv;
  }
});

test('Groq response wrapped in markdown json fences parses cleanly', async () => {
  const service = createResumeReviewService({
    apiKey: 'test-key-not-a-real-credential',
    fetchImpl: async () => ({
      ok: true,
      status: 200,
      json: async () => ({
        choices: [
          {
            message: {
              content: `\`\`\`json\n${JSON.stringify(validReview)}\n\`\`\``,
            },
          },
        ],
      }),
    }),
  });

  const result = await service.reviewResume({
    resumeText: 'Resume text',
    jobTitle: '',
    jobDescription: '',
  });
  assert.deepEqual(result, validReview);
});

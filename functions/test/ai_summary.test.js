const test = require('node:test');
const assert = require('node:assert/strict');
const express = require('express');
const request = require('supertest');
const { createJobSummaryRouter } = require('../src/routes/job_summary.routes');
const { createSummaryService } = require('../src/summary');
const { errorMiddleware, HttpError } = require('../src/middleware/error.middleware');

const job = { title: 'Flutter Engineer', description: 'Build mobile applications.', requirements: ['Flutter', 'Dart'] };

test('configured summaries call Groq and parse the structured response', async () => {
  let request;
  const summarize = createSummaryService({
    apiKey: 'test-key',
    model: 'test-model',
    fetcher: async (url, options) => {
      request = { url, options };
      return {
        ok: true,
        json: async () => ({ choices: [{ message: { content: JSON.stringify({
          responsibilities: ['Build mobile applications.'],
          qualifications: ['Flutter'], skills: ['Dart'],
        }) } }] }),
      };
    },
  });
  const result = await summarize(job);
  assert.equal(request.url, 'https://api.groq.com/openai/v1/chat/completions');
  assert.equal(request.options.headers.Authorization, 'Bearer test-key');
  assert.equal(JSON.parse(request.options.body).model, 'test-model');
  assert.equal(result.fallback, false);
  assert.deepEqual(result.skills, ['Dart']);
});

test('summary route requires authentication and uses the stored job', async () => {
  const app = express();
  app.use(express.json());
  app.use('/jobs', createJobSummaryRouter({
    authenticate(req, res, next) {
      return req.get('authorization') === 'Bearer good' ? next() : res.sendStatus(401);
    },
    getJob: async (id) => {
      if (id !== '1') throw new HttpError(404, 'NOT_FOUND', 'Job not found.');
      return job;
    },
    summarize: createSummaryService({}),
  }));
  app.use(errorMiddleware);
  assert.equal((await request(app).post('/jobs/1/summary')).status, 401);
  const response = await request(app).post('/jobs/1/summary')
    .set('authorization', 'Bearer good').send({ job: { title: 'Untrusted' } });
  assert.equal(response.status, 200);
  assert.equal(response.body.summary.fallback, true);
  assert.match(response.body.summary.overview, /Build mobile applications/);
  assert.equal((await request(app).post('/jobs/missing/summary')
    .set('authorization', 'Bearer good')).status, 404);
});

test('summary falls back when the AI provider fails or times out', async () => {
  const failed = createSummaryService({ apiKey: 'test', fetcher: async () => ({ ok: false }) });
  assert.equal((await failed(job)).fallback, true);
  const timed = createSummaryService({
    apiKey: 'test', timeoutMs: 5,
    fetcher: (_url, { signal }) => new Promise((resolve, reject) => {
      signal.addEventListener('abort', () => reject(new Error('aborted')));
    }),
  });
  assert.equal((await timed(job)).fallback, true);
});

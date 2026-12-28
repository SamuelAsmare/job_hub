'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createApp } = require('../src/app');
const { createSummaryService } = require('../src/summary');

async function withServer(app, run) {
  const server = app.listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  try {
    await run(`http://127.0.0.1:${server.address().port}`);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
}

const job = {
  title: 'Flutter Engineer',
  description: 'Build mobile applications for customers.',
  requirements: ['Flutter', 'Dart'],
};

test('health endpoint responds without authentication', async () => {
  const app = createApp({ verifyIdToken: async () => ({ uid: 'user-1' }) });
  await withServer(app, async (base) => {
    const response = await fetch(`${base}/health`);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { status: 'ok' });
  });
});

test('summary endpoint requires and verifies a Firebase token', async () => {
  const app = createApp({
    verifyIdToken: async (token) => {
      if (token !== 'good-token') throw new Error('invalid');
    },
    summarize: async () => ({ overview: 'Summary', keyRequirements: [], skills: [], fallback: false }),
  });
  await withServer(app, async (base) => {
    const missing = await fetch(`${base}/jobs/1/summary`, { method: 'POST' });
    assert.equal(missing.status, 401);
    const invalid = await fetch(`${base}/jobs/1/summary`, {
      method: 'POST', headers: { authorization: 'Bearer bad-token' },
    });
    assert.equal(invalid.status, 401);
    const response = await fetch(`${base}/jobs/1/summary`, {
      method: 'POST',
      headers: { authorization: 'Bearer good-token', 'content-type': 'application/json' },
      body: JSON.stringify({ job }),
    });
    assert.equal(response.status, 200);
    assert.equal((await response.json()).summary.overview, 'Summary');
  });
});

test('missing and closed jobs return 404', async () => {
  const app = createApp({ verifyIdToken: async () => ({}), summarize: createSummaryService({}) });
  await withServer(app, async (base) => {
    for (const body of [{}, { job: { ...job, status: 'closed' } }]) {
      const response = await fetch(`${base}/jobs/1/summary`, {
        method: 'POST',
        headers: { authorization: 'Bearer token', 'content-type': 'application/json' },
        body: JSON.stringify(body),
      });
      assert.equal(response.status, 404);
    }
  });
});

test('AI upstream failure returns a usable fallback summary', async () => {
  const summarize = createSummaryService({
    apiKey: 'test-key',
    fetcher: async () => ({ ok: false, status: 503 }),
  });
  const result = await summarize(job);
  assert.equal(result.fallback, true);
  assert.match(result.overview, /Build mobile applications/);
  assert.deepEqual(result.skills, ['Flutter', 'Dart']);
});

test('AI upstream timeout returns a usable fallback summary', async () => {
  const summarize = createSummaryService({
    apiKey: 'test-key',
    timeoutMs: 5,
    fetcher: (_url, { signal }) => new Promise((resolve, reject) => {
      signal.addEventListener('abort', () => reject(new Error('aborted')));
    }),
  });
  const result = await summarize(job);
  assert.equal(result.fallback, true);
});

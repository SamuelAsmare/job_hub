'use strict';

const express = require('express');
const cors = require('cors');
const { createSummaryService } = require('./summary');

function createApp({ verifyIdToken, summarize = createSummaryService({
  apiKey: process.env.OPENAI_API_KEY,
  model: process.env.OPENAI_MODEL,
}) }) {
  const app = express();
  app.use(cors({ origin: process.env.CORS_ORIGIN || true }));
  app.use(express.json({ limit: '24kb' }));

  app.get('/health', (_req, res) => res.json({ status: 'ok' }));

  app.post('/jobs/:jobId/summary', async (req, res) => {
    const authorization = req.get('authorization') || '';
    const match = authorization.match(/^Bearer\s+(.+)$/i);
    if (!match) return res.status(401).json({ error: 'A Firebase ID token is required.' });
    try {
      await verifyIdToken(match[1]);
    } catch (_) {
      return res.status(401).json({ error: 'The Firebase ID token is invalid or expired.' });
    }

    try {
      const summary = await summarize(req.body?.job);
      return res.json({ jobId: req.params.jobId, summary });
    } catch (error) {
      const status = error.status === 404 ? 404 : 500;
      return res.status(status).json({ error: status === 404 ? error.message : 'Could not summarize this job.' });
    }
  });

  return app;
}

module.exports = { createApp };

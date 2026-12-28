const express = require('express');
const { authMiddleware } = require('../middleware/auth.middleware');
const { validateJobId } = require('../validators/jobs.validator');
const { getJobById } = require('../services/jobs.service');
const { createSummaryService } = require('../summary');

function createJobSummaryRouter({
  authenticate = authMiddleware,
  getJob = getJobById,
  summarize = createSummaryService({
    apiKey: process.env.GROQ_API_KEY,
    model: process.env.GROQ_MODEL || 'openai/gpt-oss-20b',
  }),
} = {}) {
  const router = express.Router();
  router.post('/:jobId/summary', authenticate, validateJobId, async (req, res, next) => {
    try {
      // Read the open job from the server. Client-supplied text is not trusted.
      const job = await getJob(req.jobId);
      const summary = await summarize(job);
      return res.json({ jobId: req.jobId, summary });
    } catch (error) {
      return next(error);
    }
  });
  return router;
}

module.exports = { createJobSummaryRouter };

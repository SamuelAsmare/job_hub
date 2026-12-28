'use strict';

const { createJobSummaryService } = require('./services/job_summary.service');

function fallbackSummary(job) {
  const sentences = `${job.description} ${job.requirements.join('. ')}`
    .split(/(?<=[.!?])\s+/)
    .map((sentence) => sentence.trim())
    .filter(Boolean);
  return {
    overview: sentences.slice(0, 2).join(' ').slice(0, 500) || job.title,
    keyRequirements: job.requirements.slice(0, 6),
    skills: [],
    fallback: true,
  };
}

function validateJob(job) {
  if (!job || typeof job !== 'object' || Array.isArray(job)) return null;
  if (job.isActive === false || String(job.status || '').toLowerCase() === 'closed') return null;
  if (typeof job.title !== 'string' || !job.title.trim() ||
      typeof job.description !== 'string' || !job.description.trim()) return null;
  const requirements = Array.isArray(job.requirements)
    ? job.requirements.filter((item) => typeof item === 'string').slice(0, 20) : [];
  if (job.description.length > 20000) return null;
  return { title: job.title.trim(), description: job.description.trim(), requirements };
}

function createSummaryService({ apiKey, model = 'openai/gpt-oss-20b', fetcher = globalThis.fetch, timeoutMs = 12000 } = {}) {
  const service = createJobSummaryService({ apiKey, model, fetchImpl: fetcher, timeoutMs });
  return async function summarize(rawJob) {
    const job = validateJob(rawJob);
    if (!job) {
      const error = new Error('Job is missing, closed, or invalid.');
      error.status = 404;
      throw error;
    }
    try {
      const result = await service.summarize(job);
      return {
        overview: result.responsibilities.join(' '),
        keyRequirements: result.qualifications,
        skills: result.skills,
        fallback: false,
      };
    } catch (_) {
      return fallbackSummary(job);
    }
  };
}

module.exports = { createSummaryService, fallbackSummary, validateJob };

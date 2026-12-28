'use strict';

const fetchImpl = globalThis.fetch;

function fallbackSummary(job) {
  const sentences = `${job.description} ${job.requirements.join('. ')}`
    .split(/(?<=[.!?])\s+/)
    .map((sentence) => sentence.trim())
    .filter(Boolean);
  return {
    overview: sentences.slice(0, 2).join(' ').slice(0, 500) || job.title,
    keyRequirements: job.requirements.slice(0, 6),
    skills: job.requirements.slice(0, 8),
    fallback: true,
  };
}

function validateJob(job) {
  if (!job || typeof job !== 'object' || Array.isArray(job)) return null;
  if (job.isActive === false || String(job.status || '').toLowerCase() === 'closed') {
    return null;
  }
  if (typeof job.title !== 'string' || !job.title.trim() ||
      typeof job.description !== 'string' || !job.description.trim()) return null;
  const requirements = Array.isArray(job.requirements)
    ? job.requirements.filter((item) => typeof item === 'string').slice(0, 20)
    : [];
  if (job.description.length > 20000) return null;
  return { title: job.title.trim(), description: job.description.trim(), requirements };
}

function createSummaryService({ apiKey, model = 'gpt-4o-mini', fetcher = fetchImpl, timeoutMs = 12000 }) {
  return async function summarize(rawJob) {
    const job = validateJob(rawJob);
    if (!job) {
      const error = new Error('Job is missing, closed, or invalid.');
      error.status = 404;
      throw error;
    }
    if (!apiKey) return fallbackSummary(job);

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), timeoutMs);
    try {
      const response = await fetcher('https://api.openai.com/v1/chat/completions', {
        method: 'POST',
        signal: controller.signal,
        headers: {
          Authorization: `Bearer ${apiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          model,
          temperature: 0.2,
          response_format: { type: 'json_object' },
          messages: [
            { role: 'system', content: 'Summarize the supplied job accurately. Return JSON with string overview, string array keyRequirements, and string array skills. Do not invent qualifications.' },
            { role: 'user', content: JSON.stringify(job) },
          ],
        }),
      });
      if (!response.ok) throw new Error(`AI upstream returned ${response.status}`);
      const payload = await response.json();
      const parsed = JSON.parse(payload.choices?.[0]?.message?.content || '{}');
      if (typeof parsed.overview !== 'string' || !Array.isArray(parsed.keyRequirements) || !Array.isArray(parsed.skills)) {
        throw new Error('AI upstream returned an invalid summary.');
      }
      return {
        overview: parsed.overview,
        keyRequirements: parsed.keyRequirements.filter((x) => typeof x === 'string').slice(0, 8),
        skills: parsed.skills.filter((x) => typeof x === 'string').slice(0, 10),
        fallback: false,
      };
    } catch (_) {
      return fallbackSummary(job);
    } finally {
      clearTimeout(timeout);
    }
  };
}

module.exports = { createSummaryService, fallbackSummary, validateJob };

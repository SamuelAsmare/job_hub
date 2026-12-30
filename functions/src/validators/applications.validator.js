const { HttpError } = require('../middleware/error.middleware');

const APPLICATION_STATUSES = [
  'pending',
  'reviewed',
  'shortlisted',
  'accepted',
  'rejected',
];

function validateCreateApplication(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(400, 'VALIDATION_ERROR', 'A valid application body is required.');
  }

  const payload = {};
  for (const field of ['jobId', 'cvReference', 'cvFileName', 'coverLetter']) {
    if (typeof body[field] !== 'string' || !body[field].trim()) {
      throw new HttpError(422, 'VALIDATION_ERROR', `${field} is required.`);
    }
    payload[field] = body[field].trim();
  }

  return payload;
}

function validateApplicationStatus(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'A valid status body is required.');
  }
  if (!APPLICATION_STATUSES.includes(body.status)) {
    throw new HttpError(
      422,
      'VALIDATION_ERROR',
      `status must be one of: ${APPLICATION_STATUSES.join(', ')}`,
    );
  }

  if (
    body.employerFeedback !== undefined &&
    (typeof body.employerFeedback !== 'string')
  ) {
    throw new HttpError(
      422,
      'VALIDATION_ERROR',
      'employerFeedback must be a string.',
    );
  }

  return {
    status: body.status,
    employerFeedback:
      body.employerFeedback === undefined ? undefined : body.employerFeedback.trim(),
  };
}

function validateUpdateApplicationCv(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'A valid CV payload is required.');
  }

  const payload = {};
  for (const field of ['cvReference', 'cvFileName']) {
    if (typeof body[field] !== 'string' || !body[field].trim()) {
      throw new HttpError(422, 'VALIDATION_ERROR', `${field} is required.`);
    }
    payload[field] = body[field].trim();
  }
  return payload;
}

module.exports = {
  APPLICATION_STATUSES,
  validateCreateApplication,
  validateApplicationStatus,
  validateUpdateApplicationCv,
};

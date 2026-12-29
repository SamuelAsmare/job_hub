const { HttpError } = require('../middleware/error.middleware');

const MAX_RESUME_LENGTH = 25000;
const MAX_JOB_TITLE_LENGTH = 180;
const MAX_JOB_DESCRIPTION_LENGTH = 5000;
const MAX_DOCUMENT_BYTES = 2 * 1024 * 1024;

function validateResumeReview(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(400, 'VALIDATION_ERROR', 'A valid resume review body is required.');
  }

  if (body.consent !== true) {
    throw new HttpError(
      422,
      'CONSENT_REQUIRED',
      'Consent is required before sending resume text to the AI provider.',
    );
  }

  const document = body.document;
  if (document !== undefined && document !== null) {
    if (!['pdf', 'docx'].includes(document.type) ||
        typeof document.base64 !== 'string' ||
        document.base64.length > Math.ceil(MAX_DOCUMENT_BYTES / 3) * 4 ||
        !document.base64.length || document.base64.length % 4 !== 0 ||
        !/^[A-Za-z0-9+/]*={0,2}$/.test(document.base64) ||
        Buffer.byteLength(document.base64, 'base64') > MAX_DOCUMENT_BYTES) {
      throw new HttpError(422, 'INVALID_DOCUMENT', 'Choose a PDF or DOCX file up to 2 MB.');
    }
  } else if (
    typeof body.resumeText !== 'string' ||
    !body.resumeText.trim() ||
    body.resumeText.length > MAX_RESUME_LENGTH
  ) {
    throw new HttpError(
      422,
      'VALIDATION_ERROR',
      `resumeText is required and must be at most ${MAX_RESUME_LENGTH} characters.`,
    );
  }

  const jobTitle = body.jobTitle ?? '';
  const jobDescription = body.jobDescription ?? '';
  if (
    typeof jobTitle !== 'string' ||
    jobTitle.length > MAX_JOB_TITLE_LENGTH
  ) {
    throw new HttpError(
      422,
      'VALIDATION_ERROR',
      `jobTitle must be a string of at most ${MAX_JOB_TITLE_LENGTH} characters.`,
    );
  }
  if (
    typeof jobDescription !== 'string' ||
    jobDescription.length > MAX_JOB_DESCRIPTION_LENGTH
  ) {
    throw new HttpError(
      422,
      'VALIDATION_ERROR',
      `jobDescription must be a string of at most ${MAX_JOB_DESCRIPTION_LENGTH} characters.`,
    );
  }

  return {
    ...(document != null
      ? { document: { type: document.type, base64: document.base64 } }
      : { resumeText: body.resumeText.trim() }),
    jobTitle: jobTitle.trim(),
    jobDescription: jobDescription.trim(),
    consent: true,
  };
}

module.exports = {
  MAX_RESUME_LENGTH,
  validateResumeReview,
};

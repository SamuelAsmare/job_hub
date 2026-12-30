const { sendError } = require('../utils/response');

class HttpError extends Error {
  constructor(status, code, message, { expose = false } = {}) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.code = code;
    this.expose = expose;
  }
}

function errorMiddleware(error, req, res, next) {
  if (res.headersSent) {
    return next(error);
  }

  if (error?.type === 'entity.parse.failed') {
    return sendError(res, 400, 'BAD_REQUEST', 'The request body contains invalid JSON.');
  }

  if (error?.type === 'entity.too.large') {
    return sendError(res, 413, 'FILE_TOO_LARGE', 'CV file must be 5 MB or smaller.');
  }

  const status =
    Number.isInteger(error?.status) && error.status >= 400 && error.status < 600
      ? error.status
      : Number.isInteger(error?.statusCode) &&
          error.statusCode >= 400 &&
          error.statusCode < 600
        ? error.statusCode
        : 500;
  const isHttpError = error instanceof HttpError;
  const isProduction = process.env.NODE_ENV === 'production';
  const canExposeDetails =
    !isProduction || (isHttpError && (status < 500 || error.expose === true));
  const code =
    (canExposeDetails && isHttpError) ||
    (!isProduction && typeof error?.code === 'string')
      ? error.code
      : status >= 500
        ? 'INTERNAL_SERVER_ERROR'
        : 'HTTP_ERROR';
  const message =
    canExposeDetails
      ? error.message
      : status >= 500
        ? 'An unexpected error occurred.'
        : 'The request could not be completed.';

  return sendError(res, status, code, message);
}

module.exports = { errorMiddleware, HttpError };

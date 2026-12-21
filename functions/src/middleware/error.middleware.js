class AppError extends Error {
  constructor(statusCode, code, message, details = undefined) {
    super(message);
    this.name = 'AppError';
    this.statusCode = statusCode;
    this.code = code;
    this.details = details;
  }
}

function sendSuccess(res, statusCode, data, meta = undefined) {
  const payload = {
    success: true,
    data,
  };
  if (meta !== undefined) {
    payload.meta = meta;
  }
  return res.status(statusCode).json(payload);
}

function errorHandler(err, req, res, _next) {
  const statusCode = err instanceof AppError ? err.statusCode : (err.statusCode || 500);
  const code = err instanceof AppError ? err.code : (err.code || 'INTERNAL_ERROR');
  const message =
    statusCode >= 500 && !(err instanceof AppError)
      ? 'An unexpected internal error occurred.'
      : err.message || 'Request failed.';

  const errorBody = {
    code,
    message,
  };

  if (err instanceof AppError && err.details !== undefined) {
    errorBody.details = err.details;
  }

  return res.status(statusCode).json({
    success: false,
    error: errorBody,
  });
}

module.exports = {
  AppError,
  sendSuccess,
  errorHandler,
};

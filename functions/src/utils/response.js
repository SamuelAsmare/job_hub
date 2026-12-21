function successResponse(data) {
  return { success: true, data };
}

function errorResponse(code, message) {
  return {
    success: false,
    error: { code, message },
  };
}

function sendSuccess(res, data, status = 200) {
  return res.status(status).json(successResponse(data));
}

function sendError(res, status, code, message) {
  return res.status(status).json(errorResponse(code, message));
}

module.exports = {
  successResponse,
  errorResponse,
  sendSuccess,
  sendError,
};

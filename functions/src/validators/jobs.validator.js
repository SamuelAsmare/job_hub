
const { HttpError } = require('../middleware/error.middleware');

function parseNumber(value, field, { min = -Infinity, max = Infinity } = {}) {
  if (value === undefined) return undefined;

  const parsed = Number(value);

  if (!Number.isFinite(parsed) || parsed < min || parsed > max) {
    throw new HttpError(
      400,
      'INVALID_QUERY',
      `${field} must be a valid number between ${min} and ${max}.`,
    );
  }

  return parsed;
}

function parseOptionalString(value, field) {
  if (value === undefined) return undefined;
  if (typeof value !== 'string') {
    throw new HttpError(400, 'INVALID_QUERY', `${field} must be a string.`);
  }
  return value.trim() || undefined;
}

function validateJobsQuery(req, res, next) {
  try {
    const q = parseOptionalString(req.query.q, 'q');
    const location = parseOptionalString(req.query.location, 'location');
    const employmentType = parseOptionalString(
      req.query.employmentType,
      'employmentType',
    );
    const lat = parseNumber(req.query.lat, 'lat', {
      min: -90,
      max: 90,
    });

    const lng = parseNumber(req.query.lng, 'lng', {
      min: -180,
      max: 180,
    });

    const radiusKm = parseNumber(req.query.radiusKm, 'radiusKm', {
      min: 0,
      max: 20000,
    });

    const page = parseNumber(req.query.page, 'page', {
      min: 1,
      max: Number.MAX_SAFE_INTEGER,
    }) ?? 1;

    const limit = parseNumber(req.query.limit, 'limit', {
      min: 1,
      max: 100,
    }) ?? 20;

    if ((lat === undefined) !== (lng === undefined)) {
      throw new HttpError(
        400,
        'INVALID_QUERY',
        'Both lat and lng are required for nearby job searches.',
      );
    }

    if (radiusKm !== undefined && lat === undefined) {
      throw new HttpError(
        400,
        'INVALID_QUERY',
        'lat and lng are required when radiusKm is provided.',
      );
    }

    req.jobsQuery = {
      q,
      location,
      employmentType,
      lat,
      lng,
      radiusKm,
      page,
      limit,
    };

    return next();
  } catch (error) {
    return next(error);
  }
}

function validateJobId(req, res, next) {
  const jobId = req.params.jobId;

  if (typeof jobId !== 'string' || !jobId.trim()) {
    return next(
      new HttpError(400, 'INVALID_JOB_ID', 'A valid job ID is required.'),
    );
  }

  req.jobId = jobId.trim();
  return next();
}

module.exports = {
  validateJobsQuery,
  validateJobId,
};

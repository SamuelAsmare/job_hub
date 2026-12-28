const { HttpError } = require('../middleware/error.middleware');

const ALLOWED_EMPLOYMENT_TYPES = [
  'Full-time',
  'Part-time',
  'Contract',
  'Internship',
  'Remote',
];

const EXPERIENCE_LEVELS = ['Entry-level', 'Mid-level', 'Senior', 'Internship'];
const WORK_MODES = ['On-site', 'Hybrid', 'Remote'];

const ALLOWED_JOB_STATUSES = ['open', 'closed'];

function isNonEmptyString(value) {
  return typeof value === 'string' && value.trim().length > 0;
}

function isNullableString(value) {
  return value === undefined || value === null || typeof value === 'string';
}

function isNullableNumber(value) {
  return (
    value === undefined ||
    value === null ||
    (typeof value === 'number' && Number.isFinite(value))
  );
}

function isValidIsoDate(value) {
  if (typeof value !== 'string') return false;
  const parsed = Date.parse(value);
  return !Number.isNaN(parsed);
}

function validateEmployerProfile(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'Request body must be a JSON object.');
  }

  const errors = {};
  if (!isNonEmptyString(body.companyName)) {
    errors.companyName = 'companyName is required and must be a non-empty string.';
  }
  if (!isNonEmptyString(body.industry)) {
    errors.industry = 'industry is required and must be a non-empty string.';
  }
  if (!isNonEmptyString(body.description)) {
    errors.description = 'description is required and must be a non-empty string.';
  }
  if (!isNullableString(body.location)) {
    errors.location = 'location must be a string or null.';
  }
  if (!isNullableString(body.website)) {
    errors.website = 'website must be a string or null.';
  }
  if (!isNullableString(body.phone)) {
    errors.phone = 'phone must be a string or null.';
  }
  if (!isNullableString(body.logoUrl)) {
    errors.logoUrl = 'logoUrl must be a string or null.';
  }

  if (Object.keys(errors).length > 0) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'Invalid employer profile data.');
  }

  return {
    companyName: body.companyName.trim(),
    industry: body.industry.trim(),
    description: body.description.trim(),
    location: body.location != null ? body.location.trim() || null : null,
    website: body.website != null ? body.website.trim() || null : null,
    phone: body.phone != null ? body.phone.trim() || null : null,
    logoUrl: body.logoUrl != null ? body.logoUrl.trim() || null : null,
  };
}

function validateCreateVacancy(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'Request body must be a JSON object.');
  }

  const errors = {};
  if (!isNonEmptyString(body.title)) {
    errors.title = 'title is required and must be a non-empty string.';
  }
  if (!isNullableString(body.companyName)) {
    errors.companyName = 'companyName must be a string or null.';
  }
  if (!isNullableString(body.companyLogo)) {
    errors.companyLogo = 'companyLogo must be a string or null.';
  }
  if (!isNonEmptyString(body.location)) {
    errors.location = 'location is required and must be a non-empty string.';
  }
  if (!isNonEmptyString(body.description)) {
    errors.description = 'description is required and must be a non-empty string.';
  }
  if (
    !Array.isArray(body.requirements) ||
    body.requirements.length === 0 ||
    !body.requirements.every((item) => isNonEmptyString(item))
  ) {
    errors.requirements =
      'requirements is required and must be a non-empty array of strings.';
  }
  if (!ALLOWED_EMPLOYMENT_TYPES.includes(body.employmentType)) {
    errors.employmentType = `employmentType must be one of: ${ALLOWED_EMPLOYMENT_TYPES.join(', ')}.`;
  }
  if (!isNullableString(body.salary)) {
    errors.salary = 'salary must be a string or null.';
  }
  if (!EXPERIENCE_LEVELS.includes(body.experienceLevel)) errors.experienceLevel = 'Invalid experience level.';
  if (!WORK_MODES.includes(body.workMode)) errors.workMode = 'Invalid work mode.';
  if (!Array.isArray(body.skills) || !body.skills.length || !body.skills.every(isNonEmptyString)) {
    errors.skills = 'At least one skill is required.';
  }
  if (!isValidIsoDate(body.deadline) || Date.parse(body.deadline) <= Date.now()) {
    errors.deadline = 'deadline must be a valid ISO 8601 date string or null.';
  }
  if (!isNullableNumber(body.latitude)) {
    errors.latitude = 'latitude must be a finite number or null.';
  }
  if (!isNullableNumber(body.longitude)) {
    errors.longitude = 'longitude must be a finite number or null.';
  }

  if (Object.keys(errors).length > 0) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'Invalid vacancy data.');
  }

  return {
    title: body.title.trim(),
    companyName:
      body.companyName != null ? body.companyName.trim() || null : null,
    companyLogo:
      body.companyLogo != null ? body.companyLogo.trim() || null : null,
    location: body.location.trim(),
    description: body.description.trim(),
    requirements: body.requirements.map((item) => item.trim()),
    experienceLevel: body.experienceLevel,
    workMode: body.workMode,
    skills: body.skills.map((skill) => skill.trim()),
    employmentType: body.employmentType,
    salary: body.salary != null ? body.salary.trim() || null : null,
    deadline: body.deadline ?? null,
    latitude: body.latitude ?? null,
    longitude: body.longitude ?? null,
  };
}

function validateUpdateVacancy(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'Request body must be a JSON object.');
  }

  const allowedKeys = [
    'title',
    'companyName',
    'companyLogo',
    'location',
    'description',
    'requirements',
    'employmentType',
    'experienceLevel',
    'workMode',
    'skills',
    'salary',
    'deadline',
    'latitude',
    'longitude',
    'status',
  ];

  const presentKeys = allowedKeys.filter((k) => body[k] !== undefined);
  if (presentKeys.length === 0) {
    throw new HttpError(
      422,
      'VALIDATION_ERROR',
      'At least one updatable vacancy field must be provided.',
    );
  }

  const errors = {};
  const updates = {};

  if (body.title !== undefined) {
    if (!isNonEmptyString(body.title)) {
      errors.title = 'title must be a non-empty string.';
    } else {
      updates.title = body.title.trim();
    }
  }
  if (body.companyName !== undefined) {
    if (!isNonEmptyString(body.companyName)) {
      errors.companyName = 'companyName must be a non-empty string.';
    } else {
      updates.companyName = body.companyName.trim();
    }
  }
  if (body.companyLogo !== undefined) {
    if (!isNullableString(body.companyLogo)) {
      errors.companyLogo = 'companyLogo must be a string or null.';
    } else {
      updates.companyLogo = body.companyLogo != null ? body.companyLogo.trim() || null : null;
    }
  }
  if (body.location !== undefined) {
    if (!isNonEmptyString(body.location)) {
      errors.location = 'location must be a non-empty string.';
    } else {
      updates.location = body.location.trim();
    }
  }
  if (body.description !== undefined) {
    if (!isNonEmptyString(body.description)) {
      errors.description = 'description must be a non-empty string.';
    } else {
      updates.description = body.description.trim();
    }
  }
  if (body.requirements !== undefined) {
    if (
      !Array.isArray(body.requirements) ||
      body.requirements.length === 0 ||
      !body.requirements.every((item) => isNonEmptyString(item))
    ) {
      errors.requirements = 'requirements must be a non-empty array of strings.';
    } else {
      updates.requirements = body.requirements.map((item) => item.trim());
    }
  }
  if (body.employmentType !== undefined) {
    if (!ALLOWED_EMPLOYMENT_TYPES.includes(body.employmentType)) {
      errors.employmentType = `employmentType must be one of: ${ALLOWED_EMPLOYMENT_TYPES.join(', ')}.`;
    } else {
      updates.employmentType = body.employmentType;
    }
  }
  if (body.experienceLevel !== undefined) {
    if (!EXPERIENCE_LEVELS.includes(body.experienceLevel)) errors.experienceLevel = 'Invalid experience level.';
    else updates.experienceLevel = body.experienceLevel;
  }
  if (body.workMode !== undefined) {
    if (!WORK_MODES.includes(body.workMode)) errors.workMode = 'Invalid work mode.';
    else updates.workMode = body.workMode;
  }
  if (body.skills !== undefined) {
    if (!Array.isArray(body.skills) || !body.skills.length || !body.skills.every(isNonEmptyString)) {
      errors.skills = 'At least one skill is required.';
    } else updates.skills = body.skills.map((skill) => skill.trim());
  }
  if (body.salary !== undefined) {
    if (!isNullableString(body.salary)) {
      errors.salary = 'salary must be a string or null.';
    } else {
      updates.salary = body.salary != null ? body.salary.trim() || null : null;
    }
  }
  if (body.deadline !== undefined) {
    if (!isValidIsoDate(body.deadline) || Date.parse(body.deadline) <= Date.now()) {
      errors.deadline = 'deadline must be a valid ISO 8601 date string or null.';
    } else {
      updates.deadline = body.deadline;
    }
  }
  if (body.latitude !== undefined) {
    if (!isNullableNumber(body.latitude)) {
      errors.latitude = 'latitude must be a finite number or null.';
    } else {
      updates.latitude = body.latitude;
    }
  }
  if (body.longitude !== undefined) {
    if (!isNullableNumber(body.longitude)) {
      errors.longitude = 'longitude must be a finite number or null.';
    } else {
      updates.longitude = body.longitude;
    }
  }
  if (body.status !== undefined) {
    if (!ALLOWED_JOB_STATUSES.includes(body.status)) {
      errors.status = `status must be one of: ${ALLOWED_JOB_STATUSES.join(', ')}.`;
    } else {
      updates.status = body.status;
    }
  }

  if (Object.keys(errors).length > 0) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'Invalid vacancy update data.');
  }

  return updates;
}

module.exports = {
  ALLOWED_EMPLOYMENT_TYPES,
  ALLOWED_JOB_STATUSES,
  validateEmployerProfile,
  validateCreateVacancy,
  validateUpdateVacancy,
};

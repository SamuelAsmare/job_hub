const ARRAY_FIELDS = ["skills", "education", "experience"];
const STRING_FIELDS = ["phone", "bio", "cvUrl"];

function validateProfileUpdate(body) {
  const errors = [];

  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return ["Request body must be a JSON object."];
  }

  for (const field of STRING_FIELDS) {
    if (
      body[field] !== undefined &&
      body[field] !== null &&
      typeof body[field] !== "string"
    ) {
      errors.push(`${field} must be a string or null.`);
    }
  }

  for (const field of ARRAY_FIELDS) {
    if (
      body[field] !== undefined &&
      (!Array.isArray(body[field]) ||
        !body[field].every((item) => typeof item === "string"))
    ) {
      errors.push(`${field} must be an array of strings.`);
    }
  }

  return errors;
}

module.exports = { validateProfileUpdate };

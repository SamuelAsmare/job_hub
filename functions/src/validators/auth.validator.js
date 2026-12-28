const ALLOWED_ROLES = ["jobSeeker", "employer"];

function validateRegistration(body) {
  const errors = [];

  if (!body || typeof body !== "object" || Array.isArray(body)) {
    return ["Request body must be a JSON object."];
  }

  if (typeof body.fullName !== "string" || !body.fullName.trim()) {
    errors.push("Full name is required.");
  } else if (body.fullName.trim().length < 2) {
    errors.push("Full name must contain at least 2 characters.");
  }

  if (!ALLOWED_ROLES.includes(body.role)) {
    errors.push("Role must be either jobSeeker or employer.");
  }

  return errors;
}

module.exports = {
  ALLOWED_ROLES,
  validateRegistration,
};

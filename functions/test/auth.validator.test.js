const test = require("node:test");
const assert = require("node:assert/strict");

const { validateRegistration } = require("../src/validators/auth.validator");

test("accepts a valid job seeker registration", () => {
  assert.deepEqual(
    validateRegistration({
      fullName: "Yadelew Zemene",
      role: "jobSeeker",
    }),
    [],
  );
});

test("accepts a valid employer registration", () => {
  assert.deepEqual(
    validateRegistration({
      fullName: "Example Employer",
      role: "employer",
    }),
    [],
  );
});

test("rejects a missing request body", () => {
  assert.deepEqual(validateRegistration(null), [
    "Request body must be a JSON object.",
  ]);
});

test("rejects a missing full name", () => {
  assert.deepEqual(validateRegistration({ role: "jobSeeker" }), [
    "Full name is required.",
  ]);
});

test("rejects a full name shorter than two characters", () => {
  assert.deepEqual(validateRegistration({ fullName: "A", role: "jobSeeker" }), [
    "Full name must contain at least 2 characters.",
  ]);
});

test("rejects unsupported roles", () => {
  assert.deepEqual(
    validateRegistration({ fullName: "Example User", role: "admin" }),
    ["Role must be either jobSeeker or employer."],
  );
});

test("rejects a missing role", () => {
  assert.deepEqual(validateRegistration({ fullName: "Example User" }), [
    "Role must be either jobSeeker or employer.",
  ]);
});

test("collects multiple validation errors", () => {
  assert.deepEqual(validateRegistration({ fullName: " ", role: "guest" }), [
    "Full name is required.",
    "Role must be either jobSeeker or employer.",
  ]);
});

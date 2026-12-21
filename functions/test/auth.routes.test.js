const test = require("node:test");
const assert = require("node:assert/strict");
const express = require("express");
const request = require("supertest");

const { createAuthRouter } = require("../src/routes/auth.routes");
const { errorMiddleware } = require("../src/middleware/error.middleware");

function createApp() {
  const app = express();
  app.use(express.json());

  const authMiddleware = (req, res, next) => {
    req.user = {
      uid: "firebase-uid-123",
      email: "user@example.com",
      role: null,
    };
    next();
  };

  const authService = {
    async registerUser(data) {
      return {
        id: data.uid,
        fullName: data.fullName.trim(),
        email: data.email,
        role: data.role,
        profileImage: null,
      };
    },

    async getUser(uid) {
      if (uid === "firebase-uid-123") {
        return {
          id: uid,
          fullName: "Example User",
          email: "user@example.com",
          role: "jobSeeker",
          profileImage: null,
        };
      }

      return null;
    },
  };

  app.use("/auth", createAuthRouter({ authMiddleware, authService }));
  app.use(errorMiddleware);

  return app;
}

test("POST /auth/register registers an authenticated user", async () => {
  const response = await request(createApp())
    .post("/auth/register")
    .send({ fullName: "Example User", role: "jobSeeker" });

  assert.equal(response.status, 201);
  assert.equal(response.body.success, true);
  assert.equal(response.body.data.id, "firebase-uid-123");
  assert.equal(response.body.data.role, "jobSeeker");
});

test("POST /auth/register rejects invalid registration data", async () => {
  const response = await request(createApp())
    .post("/auth/register")
    .send({ fullName: "A", role: "admin" });

  assert.equal(response.status, 400);
  assert.equal(response.body.success, false);
});

test("GET /auth/me returns the authenticated user", async () => {
  const response = await request(createApp()).get("/auth/me");

  assert.equal(response.status, 200);
  assert.equal(response.body.data.id, "firebase-uid-123");
  assert.equal(response.body.data.role, "jobSeeker");
});

const express = require("express");
const { createAuthController } = require("../controllers/auth.controller");

function createAuthRouter({ authMiddleware, authService }) {
  const router = express.Router();
  const controller = createAuthController(authService);

  router.post("/register", authMiddleware, controller.register);
  router.get("/me", authMiddleware, controller.getMe);

  return router;
}

module.exports = { createAuthRouter };

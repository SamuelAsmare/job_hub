const express = require("express");
const {
  createProfileController,
} = require("../controllers/profile.controller");
const { requireRole } = require("../middleware/auth.middleware");

function createProfileRouter({ authMiddleware, profileService }) {
  const router = express.Router();
  const controller = createProfileController(profileService);

  router.get(
    "/seeker",
    authMiddleware,
    requireRole("jobSeeker"),
    controller.getSeekerProfile,
  );

  router.get(
    "/seeker/:userId",
    authMiddleware,
    requireRole("jobSeeker", "employer"),
    controller.getSeekerProfileByUserId,
  );

  router.put(
    "/seeker",
    authMiddleware,
    requireRole("jobSeeker"),
    controller.updateSeekerProfile,
  );

  return router;
}

module.exports = { createProfileRouter };

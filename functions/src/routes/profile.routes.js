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

  router.get(
    "/seeker/:userId",
    authMiddleware,
    (req, res, next) => {
      if (!["jobSeeker", "employer"].includes(req.user.role)) {
        return requireRole("jobSeeker", "employer")(req, res, next);
      }
      return next();
    },
    controller.getSeekerProfileByUserId,
  );

  return router;
}

module.exports = { createProfileRouter };

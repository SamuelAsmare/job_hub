const { HttpError } = require("../middleware/error.middleware");
const { validateProfileUpdate } = require("../validators/profile.validator");

function createProfileController(profileService) {
  async function getSeekerProfile(req, res, next) {
    try {
      const profile = await profileService.getSeekerProfile(req.user.uid);

      return res.json({ success: true, data: profile });
    } catch (error) {
      return next(error);
    }
  }

  async function updateSeekerProfile(req, res, next) {
    try {
      const errors = validateProfileUpdate(req.body);

      if (errors.length) {
        throw new HttpError(400, "VALIDATION_ERROR", errors.join(" "));
      }

      const profile = await profileService.updateSeekerProfile(
        req.user.uid,
        req.body,
      );

      return res.json({ success: true, data: profile });
    } catch (error) {
      return next(error);
    }
  }

  async function getSeekerProfileByUserId(req, res, next) {
    try {
      const result = await profileService.getSeekerProfileForViewer(
        req.user,
        req.params.userId,
      );
      return res.json({ success: true, data: result });
    } catch (error) {
      return next(error);
    }
  }

  return {
    getSeekerProfile,
    updateSeekerProfile,
    getSeekerProfileByUserId,
  };
}

module.exports = { createProfileController };

const { HttpError } = require("../middleware/error.middleware");
const { validateRegistration } = require("../validators/auth.validator");

function createAuthController(authService) {
  async function register(req, res, next) {
    try {
      const errors = validateRegistration(req.body);

      if (errors.length) {
        throw new HttpError(400, "VALIDATION_ERROR", errors.join(" "));
      }

      const user = await authService.registerUser({
        uid: req.user.uid,
        email: req.user.email,
        fullName: req.body.fullName,
        role: req.body.role,
      });

      return res.status(201).json({
        success: true,
        data: user,
      });
    } catch (error) {
      return next(error);
    }
  }

  async function getMe(req, res, next) {
    try {
      const user = await authService.getUser(req.user.uid);

      if (!user) {
        throw new HttpError(
          404,
          "USER_NOT_REGISTERED",
          "Your account has not been registered with JobHub.",
        );
      }

      return res.json({
        success: true,
        data: user,
      });
    } catch (error) {
      return next(error);
    }
  }

  return { register, getMe };
}

module.exports = { createAuthController };

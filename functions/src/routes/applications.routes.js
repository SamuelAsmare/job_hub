const express = require('express');
const { authMiddleware, requireRole } = require('../middleware/auth.middleware');
const { createResumeReviewController } = require('../controllers/resume_review.controller');
const { createApplicationsController } = require('../controllers/applications.controller');

function createApplicationsRouter({
  authenticate = authMiddleware,
  roleMiddleware = requireRole,
  controller = createApplicationsController(),
  resumeReviewController = createResumeReviewController(),
} = {}) {
  const router = express.Router();

  router.post('/resume-review', authenticate, roleMiddleware('jobSeeker'), resumeReviewController.review);
  router.post(
    '/cv',
    authenticate,
    roleMiddleware('jobSeeker'),
    controller.uploadCv,
  );
  router.post(
    '/',
    authenticate,
    roleMiddleware('jobSeeker'),
    controller.create,
  );
  router.get(
    '/me',
    authenticate,
    roleMiddleware('jobSeeker'),
    controller.getMine,
  );
  router.get(
    '/job/:jobId',
    authenticate,
    roleMiddleware('employer'),
    controller.getByJob,
  );
  router.get(
    '/:applicationId/cv',
    authenticate,
    controller.getCvUrl,
  );
  router.patch(
    '/:applicationId/cv',
    authenticate,
    roleMiddleware('jobSeeker'),
    controller.updateCv,
  );
  router.get('/:applicationId', authenticate, controller.getById);
  router.patch(
    '/:applicationId/status',
    authenticate,
    roleMiddleware('employer'),
    controller.updateStatus,
  );

  return router;
}

module.exports = createApplicationsRouter();
module.exports.createApplicationsRouter = createApplicationsRouter;

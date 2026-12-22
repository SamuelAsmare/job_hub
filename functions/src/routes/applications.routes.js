const express = require('express');
const { authMiddleware, requireRole } = require('../middleware/auth.middleware');
const { createApplicationsController } = require('../controllers/applications.controller');

function createApplicationsRouter({
  authenticate = authMiddleware,
  roleMiddleware = requireRole,
  controller = createApplicationsController(),
} = {}) {
  const router = express.Router();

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

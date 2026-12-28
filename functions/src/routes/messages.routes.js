const express = require('express');
const { authMiddleware, requireRole } = require('../middleware/auth.middleware');
const { sendSuccess } = require('../utils/response');
const { createMessagingService } = require('../services/messaging.service');

function createMessagesRouter({ authenticate = authMiddleware, role = requireRole, service = createMessagingService() } = {}) {
  const router = express.Router();
  const handle = (action) => async (req, res, next) => {
    try { return sendSuccess(res, await action(req)); } catch (error) { return next(error); }
  };
  router.use(authenticate, role('employer', 'jobSeeker'));
  router.patch('/applications/:id/permission', role('employer'),
    handle((req) => service.setPermission(req.user.uid, req.params.id, req.body?.enabled)));
  router.post('/conversations', role('jobSeeker'),
    handle((req) => service.startForJob(req.user.uid, req.body?.jobId)));
  router.get('/conversations', handle((req) => service.listConversations(req.user.uid)));
  router.get('/conversations/:id/messages', handle((req) => service.getMessages(req.user.uid, req.params.id)));
  router.post('/conversations/:id/messages', handle((req) => service.sendMessage(req.user.uid, req.params.id, req.body?.content)));
  router.patch('/conversations/:id/read', handle((req) => service.markRead(req.user.uid, req.params.id)));
  return router;
}

module.exports = { createMessagesRouter };

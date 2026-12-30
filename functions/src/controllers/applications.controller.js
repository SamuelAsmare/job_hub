const { sendSuccess } = require('../utils/response');
const applicationsService = require('../services/applications.service');
const {
  validateCreateApplication,
  validateApplicationStatus,
} = require('../validators/applications.validator');

function createApplicationsController(service = applicationsService) {
  return {
    async create(req, res, next) {
      try {
        const payload = validateCreateApplication(req.body);
        const application = await service.createApplication(req.user.uid, payload);
        return sendSuccess(res, application, 201);
      } catch (error) {
        return next(error);
      }
    },
    async getMine(req, res, next) {
      try {
        const applications = await service.getApplicationsByApplicant(req.user.uid);
        return sendSuccess(res, applications);
      } catch (error) {
        return next(error);
      }
    },
    async getById(req, res, next) {
      try {
        const application = await service.getApplicationById(
          req.user.uid,
          req.user.role,
          req.params.applicationId,
        );
        return sendSuccess(res, application);
      } catch (error) {
        return next(error);
      }
    },
    async getByJob(req, res, next) {
      try {
        const applications = await service.getApplicationsByJob(
          req.user.uid,
          req.params.jobId,
        );
        return sendSuccess(res, applications);
      } catch (error) {
        return next(error);
      }
    },
    async downloadCv(req, res, next) {
      try {
        const result = await service.getCvFile(
          req.user.uid,
          req.user.role,
          req.params.applicationId,
        );
        res.setHeader('Content-Type', result.contentType);
        res.setHeader('X-Content-Type-Options', 'nosniff');
        res.setHeader('Cache-Control', 'private, no-store');
        res.attachment(result.fileName);
        const stream = result.file.createReadStream();
        stream.on('error', next);
        stream.pipe(res);
      } catch (error) {
        return next(error);
      }
    },
    async updateStatus(req, res, next) {
      try {
        const payload = validateApplicationStatus(req.body);
        const application = await service.updateApplicationStatus(
          req.user.uid,
          req.params.applicationId,
          payload,
        );
        return sendSuccess(res, application);
      } catch (error) {
        return next(error);
      }
    },
  };
}

const defaultController = createApplicationsController();
module.exports = { createApplicationsController, ...defaultController };

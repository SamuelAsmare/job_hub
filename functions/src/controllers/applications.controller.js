const { sendSuccess } = require('../utils/response');
const applicationsService = require('../services/applications.service');
const {
  validateCreateApplication,
  validateApplicationStatus,
  validateUpdateApplicationCv,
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
    async uploadCv(req, res, next) {
      try {
        const rawHeader = req.get('x-file-name');
        let fileName = 'cv';
        if (typeof rawHeader === 'string' && rawHeader.trim()) {
          try {
            fileName = decodeURIComponent(rawHeader.trim());
          } catch {
            fileName = rawHeader.trim();
          }
        }
        const result = await service.uploadCv(req.user.uid, {
          bytes: req.body,
          fileName,
          contentType: req.get('content-type'),
        });
        return sendSuccess(res, result, 201);
      } catch (error) {
        return next(error);
      }
    },
    async getCvUrl(req, res, next) {
      try {
        const result = await service.getCvSignedUrl(
          req.user.uid,
          req.user.role,
          req.params.applicationId,
        );
        res.setHeader('Cache-Control', 'private, no-store');
        return sendSuccess(res, result);
      } catch (error) {
        return next(error);
      }
    },
    async updateCv(req, res, next) {
      try {
        const payload = validateUpdateApplicationCv(req.body);
        const application = await service.updateApplicationCv(
          req.user.uid,
          req.params.applicationId,
          payload,
        );
        return sendSuccess(res, application);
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

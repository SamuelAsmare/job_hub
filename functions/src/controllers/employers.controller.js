const { sendSuccess } = require('../middleware/error.middleware');
const employersService = require('../services/employers.service');
const {
  validateEmployerProfile,
  validateCreateVacancy,
  validateUpdateVacancy,
} = require('../validators/employers.validator');

function createEmployersController(service = employersService) {
  return {
    async getProfile(req, res, next) {
      try {
        const profile = await service.getEmployerProfile(req.user.uid);
        return sendSuccess(res, 200, profile);
      } catch (err) {
        return next(err);
      }
    },

    async putProfile(req, res, next) {
      try {
        const payload = validateEmployerProfile(req.body);
        const profile = await service.upsertEmployerProfile(req.user.uid, payload);
        return sendSuccess(res, 200, profile);
      } catch (err) {
        return next(err);
      }
    },

    async getVacancies(req, res, next) {
      try {
        const vacancies = await service.getVacancies(req.user.uid);
        return sendSuccess(res, 200, vacancies);
      } catch (err) {
        return next(err);
      }
    },

    async getVacancyById(req, res, next) {
      try {
        const vacancy = await service.getVacancyById(
          req.user.uid,
          req.params.jobId,
        );
        return sendSuccess(res, 200, vacancy);
      } catch (err) {
        return next(err);
      }
    },

    async createVacancy(req, res, next) {
      try {
        const payload = validateCreateVacancy(req.body);
        const vacancy = await service.createVacancy(req.user.uid, payload);
        return sendSuccess(res, 201, vacancy);
      } catch (err) {
        return next(err);
      }
    },

    async updateVacancy(req, res, next) {
      try {
        const payload = validateUpdateVacancy(req.body);
        const vacancy = await service.updateVacancy(
          req.user.uid,
          req.params.jobId,
          payload,
        );
        return sendSuccess(res, 200, vacancy);
      } catch (err) {
        return next(err);
      }
    },

    async deleteVacancy(req, res, next) {
      try {
        const result = await service.deleteVacancy(
          req.user.uid,
          req.params.jobId,
        );
        return sendSuccess(res, 200, result);
      } catch (err) {
        return next(err);
      }
    },
  };
}

const defaultController = createEmployersController();

module.exports = {
  createEmployersController,
  ...defaultController,
};

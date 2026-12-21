const express = require('express');
const { authMiddleware, requireRole } = require('../middleware/auth.middleware');
const {
  createEmployersController,
} = require('../controllers/employers.controller');

function createEmployersRouter({
  authenticate = authMiddleware,
  roleMiddleware = requireRole,
  controller = createEmployersController(),
} = {}) {
  const router = express.Router();

  router.use(authenticate, roleMiddleware('employer'));

  router.get('/profile', controller.getProfile);
  router.put('/profile', controller.putProfile);
  router.get('/vacancies', controller.getVacancies);
  router.get('/vacancies/:jobId', controller.getVacancyById);
  router.post('/vacancies', controller.createVacancy);
  router.put('/vacancies/:jobId', controller.updateVacancy);
  router.delete('/vacancies/:jobId', controller.deleteVacancy);

  return router;
}

module.exports = createEmployersRouter();
module.exports.createEmployersRouter = createEmployersRouter;

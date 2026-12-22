
const express = require('express');

const jobsController = require('../controllers/jobs.controller');
const {
  validateJobsQuery,
  validateJobId,
} = require('../validators/jobs.validator');

const router = express.Router();

router.get('/', validateJobsQuery, jobsController.getJobs);
router.get('/:jobId', validateJobId, jobsController.getJobById);

module.exports = router;

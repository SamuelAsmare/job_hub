
const jobsService = require('../services/jobs.service');
const { sendSuccess } = require('../utils/response');

async function getJobs(req, res, next) {
  try {
    const result = await jobsService.getJobs(req.jobsQuery);

    return res.status(200).json({
      success: true,
      data: result.jobs,
      meta: result.meta,
    });
  } catch (error) {
    return next(error);
  }
}

async function getJobById(req, res, next) {
  try {
    const job = await jobsService.getJobById(req.jobId);

    return sendSuccess(res, job);
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  getJobs,
  getJobById,
};

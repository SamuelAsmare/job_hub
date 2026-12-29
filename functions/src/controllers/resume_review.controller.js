const { sendSuccess } = require('../utils/response');
const { createResumeReviewService } = require('../services/resume_review.service');
const { validateResumeReview } = require('../validators/resume_review.validator');
const { extractResumeText } = require('../services/resume_text_extraction.service');

function createResumeReviewController(service = createResumeReviewService(), extract = extractResumeText) {
  return {
    async review(req, res, next) {
      try {
        const payload = validateResumeReview(req.body);
        const resumeText = payload.document ? await extract(payload.document) : payload.resumeText;
        const result = await service.reviewResume({
          resumeText,
          jobTitle: payload.jobTitle,
          jobDescription: payload.jobDescription,
        });
        return sendSuccess(res, result);
      } catch (error) {
        return next(error);
      }
    },
  };
}

module.exports = { createResumeReviewController };

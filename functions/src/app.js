const express = require("express");
const cors = require("cors");
const { sendSuccess } = require("./utils/response");
const { errorMiddleware, HttpError } = require("./middleware/error.middleware");
const { authMiddleware } = require("./middleware/auth.middleware");
const { firestore } = require("./config/firebase");
const { createAuthService } = require("./services/auth.service");
const { createProfileService } = require("./services/profile.service");
const { createAuthRouter } = require("./routes/auth.routes");
const { createProfileRouter } = require("./routes/profile.routes");
const employersRoutes = require("./routes/employers.routes");
const jobsRoutes = require("./routes/jobs.routes");
const { createJobSummaryRouter } = require("./routes/job_summary.routes");
const applicationsRoutes = require("./routes/applications.routes");

const { createMessagesRouter } = require("./routes/messages.routes");

const app = express();

app.use(cors());
app.use("/applications/resume-review", express.json({ limit: "3mb" }));
app.use("/applications/cv", express.raw({ type: () => true, limit: "6mb" }));
app.use(express.json());

app.get("/health", (req, res) => {
  return sendSuccess(res, { status: "ok" });
});

const authService = createAuthService({ firestore });
const profileService = createProfileService({ firestore });

app.use("/auth", createAuthRouter({ authMiddleware, authService }));
app.use("/profile", createProfileRouter({ authMiddleware, profileService }));
app.use("/employer", employersRoutes);
app.use("/jobs", createJobSummaryRouter());
app.use("/jobs", jobsRoutes);
app.use("/applications", applicationsRoutes);
app.use("/messages", createMessagesRouter());

app.use((req, res, next) => {
  next(
    new HttpError(404, "NOT_FOUND", "The requested resource was not found."),
  );
});

app.use(errorMiddleware);

module.exports = app;

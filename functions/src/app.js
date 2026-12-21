const express = require('express');
const cors = require('cors');
const { sendSuccess, errorHandler } = require('./middleware/error.middleware');
const employersRoutes = require('./routes/employers.routes');

function createApp({ employerRouter = employersRoutes } = {}) {
  const app = express();

  app.use(cors({ origin: true }));
  app.use(express.json());

  app.get('/health', (_req, res) => {
    return sendSuccess(res, 200, { status: 'ok' });
  });

  // Feature routers (PR 2 mount points)
  // app.use('/auth', authRoutes);
  // app.use('/profile', profileRoutes);
  // app.use('/jobs', jobsRoutes);
  app.use('/employer', employerRouter);
  // app.use('/applications', applicationsRoutes);

  app.use(errorHandler);
  return app;
}

const app = createApp();

module.exports = app;
module.exports.createApp = createApp;

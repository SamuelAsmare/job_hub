const express = require('express');
const cors = require('cors');
const { sendSuccess } = require('./utils/response');
const { errorMiddleware, HttpError } = require('./middleware/error.middleware');

const app = express();

app.use(cors());
app.use(express.json());

app.get('/health', (req, res) => {
  return sendSuccess(res, { status: 'ok' });
});

for (const path of ['/auth', '/profile', '/jobs', '/employer', '/applications']) {
  app.use(path, express.Router());
}

app.use((req, res, next) => {
  next(new HttpError(404, 'NOT_FOUND', 'The requested resource was not found.'));
});
app.use(errorMiddleware);

module.exports = app;

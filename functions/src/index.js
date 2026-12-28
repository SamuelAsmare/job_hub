'use strict';

const admin = require('firebase-admin');
const { onRequest } = require('firebase-functions/v2/https');
const { createApp } = require('./app');

admin.initializeApp();
const app = createApp({ verifyIdToken: (token) => admin.auth().verifyIdToken(token) });

exports.api = onRequest({ cors: true, timeoutSeconds: 30 }, app);

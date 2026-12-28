'use strict';

require('dotenv').config();
const admin = require('firebase-admin');
const { createApp } = require('./app');

admin.initializeApp();
const port = Number(process.env.PORT || 3000);
createApp({ verifyIdToken: (token) => admin.auth().verifyIdToken(token) })
  .listen(port, () => console.log(`JobHub API listening on ${port}`));

const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const groqApiKey = defineSecret('GROQ_API_KEY');
const app = require('./src/app');

exports.api = onRequest({ secrets: [groqApiKey] }, app);

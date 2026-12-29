// Local development only. Firebase emulators provide Auth and Firestore;
// this process serves the same Express API used by the deployed function.
const express = require('express');
const dotenv = require('dotenv');
const path = require('path');
// Firebase's local secret file takes precedence over .env. Existing process
// variables retain precedence over both files.
dotenv.config({ path: path.join(__dirname, '.secret.local') });
dotenv.config({ path: path.join(__dirname, '.env') });

if (process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099' ||
    process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080' ||
    process.env.GCLOUD_PROJECT !== 'jobhub-smny') {
  throw new Error('Start the local API with start-emulators.ps1.');
}

const app = express();
app.use('/jobhub-smny/us-central1/api', require('./src/app'));
app.listen(Number(process.env.JOBHUB_LOCAL_API_PORT || 5001), '127.0.0.1', () => {
  console.log('JobHub local API is ready.');
  console.log(process.env.GROQ_API_KEY?.trim()
    ? 'Groq key configured for local API.'
    : 'Groq key missing. Set GROQ_API_KEY in functions/.secret.local.');
});

require('dotenv').config();

const admin = require('firebase-admin');

const projectId =
  process.env.FIREBASE_PROJECT_ID ||
  process.env.GCLOUD_PROJECT ||
  process.env.GOOGLE_CLOUD_PROJECT;

if (admin.apps.length === 0) {
  admin.initializeApp(projectId ? { projectId } : {});
}

const firestore = admin.firestore();

module.exports = {
  admin,
  auth: admin.auth(),
  firestore,
};

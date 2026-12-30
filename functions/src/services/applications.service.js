const crypto = require('node:crypto');
const path = require('node:path');
const { admin, firestore: defaultFirestore } = require('../config/firebase');
const { HttpError } = require('../middleware/error.middleware');
const { createSupabaseStorageService } = require('./supabase_storage.service');

const MAX_CV_BYTES = 5 * 1024 * 1024;
const PDF_CONTENT_TYPE = 'application/pdf';
const DOCX_CONTENT_TYPE =
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

function toIsoString(value) {
  if (value === null || value === undefined) return null;
  if (typeof value === 'string') return value;
  if (value instanceof Date) return value.toISOString();
  if (typeof value.toDate === 'function') return value.toDate().toISOString();
  return String(value);
}

function serializeApplication(doc) {
  const data = doc.data();
  return {
    id: data.id || doc.id,
    jobId: data.jobId,
    jobTitle: data.jobTitle,
    companyName: data.companyName,
    applicantId: data.applicantId,
    employerId: data.employerId,
    cvReference: data.cvReference,
    cvFileName: data.cvFileName,
    coverLetter: data.coverLetter,
    appliedAt: toIsoString(data.appliedAt),
    status: data.status || 'pending',
    messagingEnabled: data.messagingEnabled === true,
    aiReview: data.aiReview ?? null,
    employerFeedback: data.employerFeedback ?? null,
    updatedAt: toIsoString(data.updatedAt),
  };
}

function isPdfBuffer(bytes) {
  return (
    bytes.length >= 5 &&
    bytes[0] === 0x25 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x44 &&
    bytes[3] === 0x46 &&
    bytes[4] === 0x2d
  );
}

function isDocxBuffer(bytes) {
  return (
    bytes.length >= 4 &&
    bytes[0] === 0x50 &&
    bytes[1] === 0x4b &&
    bytes[2] === 0x03 &&
    bytes[3] === 0x04
  );
}

function resolveValidatedCvFile({ bytes, fileName, contentType }) {
  if (!Buffer.isBuffer(bytes) || bytes.length === 0) {
    throw new HttpError(422, 'VALIDATION_ERROR', 'CV file must not be empty.');
  }
  if (bytes.length > MAX_CV_BYTES) {
    throw new HttpError(413, 'FILE_TOO_LARGE', 'CV file must be 5 MB or smaller.');
  }

  const baseName = path.basename(String(fileName || '').trim());
  const safeBaseName = baseName.replace(/[^A-Za-z0-9._-]/g, '_');
  const ext = path.extname(safeBaseName).toLowerCase();
  const normalizedType = String(contentType || '')
    .split(';')[0]
    .trim()
    .toLowerCase();

  const isPdf = ext === '.pdf' || (!ext && normalizedType === PDF_CONTENT_TYPE);
  const isDocx =
    ext === '.docx' || (!ext && normalizedType === DOCX_CONTENT_TYPE);

  if (isPdf && isPdfBuffer(bytes)) {
    return {
      safeFileName: safeBaseName.toLowerCase().endsWith('.pdf')
        ? safeBaseName
        : 'cv.pdf',
      contentType: PDF_CONTENT_TYPE,
    };
  }
  if (isDocx && isDocxBuffer(bytes)) {
    return {
      safeFileName: safeBaseName.toLowerCase().endsWith('.docx')
        ? safeBaseName
        : 'cv.docx',
      contentType: DOCX_CONTENT_TYPE,
    };
  }

  throw new HttpError(
    422,
    'INVALID_FILE_TYPE',
    'Choose a valid PDF or DOCX file.',
  );
}

function resolveSupabaseObjectPath(applicantId, cvReference) {
  if (typeof cvReference !== 'string') return null;
  const trimmed = cvReference.trim();
  if (!trimmed || trimmed.includes('..')) return null;

  const normalized = trimmed.startsWith('cvs/')
    ? trimmed.slice('cvs/'.length)
    : trimmed;

  const expectedPrefix = `${applicantId}/`;
  if (!normalized.startsWith(expectedPrefix) || normalized.length <= expectedPrefix.length) {
    return null;
  }
  return normalized;
}

function createApplicationsService({
  firestore = defaultFirestore,
  FieldValue = admin.firestore.FieldValue,
  storageService,
} = {}) {
  function getStorageService() {
    return storageService || createSupabaseStorageService();
  }

  async function uploadCv(uid, { bytes, fileName, contentType }) {
    const validated = resolveValidatedCvFile({ bytes, fileName, contentType });
    const objectPath = `${uid}/${Date.now()}_${crypto.randomUUID()}_${validated.safeFileName}`;

    await getStorageService().uploadObject({
      objectPath,
      bytes,
      contentType: validated.contentType,
    });

    return {
      cvReference: objectPath,
      cvFileName: validated.safeFileName,
    };
  }

  async function createApplication(uid, payload) {

    const jobRef = firestore.collection('jobs').doc(payload.jobId);
    const jobDoc = await jobRef.get();
    if (!jobDoc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Job not found.');
    }

    const job = jobDoc.data();
    if (job.status !== 'open') {
      throw new HttpError(409, 'CONFLICT', 'This job is not open for applications.');
    }

    if (job.deadline != null) {
      const deadline = typeof job.deadline.toDate === 'function'
        ? job.deadline.toDate()
        : new Date(job.deadline);
      if (Number.isFinite(deadline.getTime()) && deadline.getTime() <= Date.now()) {
        throw new HttpError(409, 'DEADLINE_PASSED', 'The application deadline has passed.');
      }
    }

    const applicationRef = firestore
      .collection('applications')
      .doc(`${payload.jobId}_${uid}`);
    const now = FieldValue.serverTimestamp();

    let created;
    if (typeof firestore.runTransaction === 'function') {
      await firestore.runTransaction(async (transaction) => {
        const existing = await transaction.get(applicationRef);
        if (existing.exists) {
          throw new HttpError(409, 'CONFLICT', 'You have already applied to this job.');
        }
        transaction.set(applicationRef, {
          id: applicationRef.id,
          jobId: payload.jobId,
          jobTitle: job.title,
          companyName: job.companyName,
          applicantId: uid,
          employerId: job.employerId,
          cvReference: payload.cvReference,
          cvFileName: payload.cvFileName,
          coverLetter: payload.coverLetter,
          appliedAt: now,
          status: 'pending',
          aiReview: null,
          employerFeedback: null,
          updatedAt: now,
        });
      });
      created = await applicationRef.get();
    } else {
      const existing = await applicationRef.get();
      if (existing.exists) {
        throw new HttpError(409, 'CONFLICT', 'You have already applied to this job.');
      }
      await applicationRef.set({
        id: applicationRef.id,
        jobId: payload.jobId,
        jobTitle: job.title,
        companyName: job.companyName,
        applicantId: uid,
        employerId: job.employerId,
        cvReference: payload.cvReference,
        cvFileName: payload.cvFileName,
        coverLetter: payload.coverLetter,
        appliedAt: now,
        status: 'pending',
        aiReview: null,
        employerFeedback: null,
        updatedAt: now,
      });
      created = await applicationRef.get();
    }

    const notificationRef = firestore
      .collection('notifications')
      .doc(`application_${applicationRef.id}_submitted`);
    await notificationRef.set(
      {
        id: notificationRef.id,
        userId: job.employerId,
        title: 'New application received',
        message: `${job.title}: a new application was submitted.`,
        type: 'application_status',
        isRead: false,
        createdAt: now,
      },
      { merge: true },
    );

    const seekerNotification = firestore.collection('notifications')
      .doc(`application_${applicationRef.id}_submitted_seeker`);
    await seekerNotification.set({
      id: seekerNotification.id, userId: uid, title: 'Application submitted',
      message: `Your application for ${job.title} was submitted.`,
      type: 'application_status', isRead: false, createdAt: now,
    }, { merge: true });
    return serializeApplication(created);
  }

  async function getApplicationsByApplicant(uid) {
    const snap = await firestore
      .collection('applications')
      .where('applicantId', '==', uid)
      .orderBy('appliedAt', 'desc')
      .get();
    return snap.docs.map(serializeApplication);
  }

  async function getApplicationById(uid, role, applicationId) {
    const doc = await firestore.collection('applications').doc(applicationId).get();
    if (!doc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Application not found.');
    }

    const data = doc.data();
    if (role === 'jobSeeker' && data.applicantId === uid) {
      return serializeApplication(doc);
    }
    if (role === 'employer' && data.employerId === uid) {
      const job = await firestore.collection('jobs').doc(data.jobId).get();
      if (job.exists && job.data().employerId === uid) {
        return serializeApplication(doc);
      }
    }

    throw new HttpError(403, 'FORBIDDEN', 'You do not have access to this application.');
  }

  async function getApplicationsByJob(uid, jobId) {
    const jobDoc = await firestore.collection('jobs').doc(jobId).get();
    if (!jobDoc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Job not found.');
    }
    if (jobDoc.data().employerId !== uid) {
      throw new HttpError(403, 'FORBIDDEN', 'You do not own this vacancy.');
    }

    const snap = await firestore
      .collection('applications')
      .where('jobId', '==', jobId)
      .orderBy('appliedAt', 'desc')
      .get();
    return snap.docs.map(serializeApplication);
  }

  async function getCvSignedUrl(uid, role, applicationId) {
    const application = await getApplicationById(uid, role, applicationId);
    const objectPath = resolveSupabaseObjectPath(
      application.applicantId,
      application.cvReference,
    );
    if (!objectPath) {
      throw new HttpError(
        404,
        'CV_UNAVAILABLE',
        'CV unavailable, please upload again',
      );
    }

    const { signedUrl, expiresIn } = await getStorageService().createSignedUrl({
      objectPath,
      expiresIn: 60,
    });

    return {
      signedUrl,
      fileName: application.cvFileName,
      expiresIn,
    };
  }

  async function updateApplicationCv(uid, applicationId, payload) {
    const objectPath = resolveSupabaseObjectPath(uid, payload.cvReference);
    if (!objectPath) {
      throw new HttpError(
        422,
        'VALIDATION_ERROR',
        'cvReference must reference an uploaded CV for the applicant.',
      );
    }

    const ref = firestore.collection('applications').doc(applicationId);
    const doc = await ref.get();
    if (!doc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Application not found.');
    }

    const data = doc.data();
    if (data.applicantId !== uid) {
      throw new HttpError(
        403,
        'FORBIDDEN',
        'You do not have access to this application.',
      );
    }

    const now = FieldValue.serverTimestamp();
    await ref.update({
      cvReference: objectPath,
      cvFileName: payload.cvFileName,
      updatedAt: now,
    });
    const updated = await ref.get();
    return serializeApplication(updated);
  }

  async function updateApplicationStatus(uid, applicationId, payload) {
    const ref = firestore.collection('applications').doc(applicationId);
    const doc = await ref.get();
    if (!doc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Application not found.');
    }

    const data = doc.data();
    if (data.employerId !== uid) {
      throw new HttpError(403, 'FORBIDDEN', 'You do not own this application.');
    }

    const jobDoc = await firestore.collection('jobs').doc(data.jobId).get();
    if (!jobDoc.exists || jobDoc.data().employerId !== uid) {
      throw new HttpError(403, 'FORBIDDEN', 'You do not own this application.');
    }

    const now = FieldValue.serverTimestamp();
    const updates = { status: payload.status, updatedAt: now };
    if (payload.employerFeedback !== undefined) {
      updates.employerFeedback = payload.employerFeedback;
    }
    await ref.update(updates);
    const updated = await ref.get();

    const notificationRef = firestore
      .collection('notifications')
      .doc(`application_${applicationId}_status_${payload.status}`);
    await notificationRef.set(
      {
        id: notificationRef.id,
        userId: data.applicantId,
        title: 'Application status updated',
        message: `Your application for ${data.jobTitle} is now ${payload.status}.`,
        type: 'application_status',
        isRead: false,
        createdAt: now,
      },
      { merge: true },
    );

    return serializeApplication(updated);
  }

  return {
    uploadCv,
    createApplication,
    getApplicationsByApplicant,
    getApplicationById,
    getApplicationsByJob,
    getCvSignedUrl,
    updateApplicationCv,
    updateApplicationStatus,
  };
}

const defaultService = createApplicationsService();

module.exports = {
  createApplicationsService,
  serializeApplication,
  ...defaultService,
};

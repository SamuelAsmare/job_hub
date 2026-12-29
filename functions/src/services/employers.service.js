const { FieldValue, Timestamp } = require('firebase-admin/firestore');
const { firestore: defaultFirestore } = require('../config/firebase');
const { HttpError } = require('../middleware/error.middleware');

function toIsoString(value) {
  if (value === null || value === undefined) return null;
  if (typeof value === 'string') return value;
  if (value instanceof Date) return value.toISOString();
  if (typeof value.toDate === 'function') {
    return value.toDate().toISOString();
  }
  return String(value);
}

function serializeEmployerProfile(doc) {
  const data = doc.data();
  return {
    employerId: data.employerId || doc.id,
    companyName: data.companyName,
    industry: data.industry,
    description: data.description,
    location: data.location ?? null,
    website: data.website ?? null,
    phone: data.phone ?? null,
    logoUrl: data.logoUrl ?? null,
    updatedAt: toIsoString(data.updatedAt),
  };
}

function serializeJob(doc) {
  const data = doc.data();
  return {
    id: data.id || doc.id,
    title: data.title,
    companyName: data.companyName,
    companyLogo: data.companyLogo ?? null,
    location: data.location,
    description: data.description,
    requirements: Array.isArray(data.requirements) ? data.requirements : [],
    experienceLevel: data.experienceLevel || 'Entry-level',
    workMode: data.workMode || 'On-site',
    skills: Array.isArray(data.skills) ? data.skills : [],
    employmentType: data.employmentType,
    salary: data.salary ?? null,
    postedAt: toIsoString(data.postedAt),
    deadline: toIsoString(data.deadline),
    employerId: data.employerId,
    latitude: data.latitude ?? null,
    longitude: data.longitude ?? null,
    status: data.status || 'open',
    updatedAt: toIsoString(data.updatedAt),
  };
}

function createEmployersService({
  firestore = defaultFirestore,
  FieldValue: fieldValue = FieldValue,
  Timestamp: timestamp = Timestamp,
} = {}) {
  async function getEmployerProfile(uid) {
    const doc = await firestore.collection('employerProfiles').doc(uid).get();
    if (!doc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Employer profile not found.');
    }
    return serializeEmployerProfile(doc);
  }

  async function upsertEmployerProfile(uid, payload) {
    const profileRef = firestore.collection('employerProfiles').doc(uid);
    const now = fieldValue.serverTimestamp();

    await profileRef.set(
      {
        employerId: uid,
        companyName: payload.companyName,
        industry: payload.industry,
        description: payload.description,
        location: payload.location ?? null,
        website: payload.website ?? null,
        phone: payload.phone ?? null,
        logoUrl: payload.logoUrl ?? null,
        updatedAt: now,
      },
      { merge: true },
    );

    // Canonical company rule: batch-update companyName & companyLogo on all jobs where employerId == uid
    const jobsSnap = await firestore
      .collection('jobs')
      .where('employerId', '==', uid)
      .get();

    if (!jobsSnap.empty) {
      const docs = jobsSnap.docs;
      for (let i = 0; i < docs.length; i += 500) {
        const batch = firestore.batch();
        const chunk = docs.slice(i, i + 500);
        for (const jobDoc of chunk) {
          batch.update(jobDoc.ref, {
            companyName: payload.companyName,
            companyLogo: payload.logoUrl ?? null,
            updatedAt: now,
          });
        }
        await batch.commit();
      }
    }

    const updatedDoc = await profileRef.get();
    return serializeEmployerProfile(updatedDoc);
  }

  async function getVacancies(uid) {
    const snap = await firestore
      .collection('jobs')
      .where('employerId', '==', uid)
      .orderBy('postedAt', 'desc')
      .get();

    return snap.docs.map(serializeJob);
  }

  async function getVacancyById(uid, jobId) {
    const doc = await firestore.collection('jobs').doc(jobId).get();
    if (!doc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Vacancy not found.');
    }
    const data = doc.data();
    if (data.employerId !== uid) {
      throw new HttpError(403, 'FORBIDDEN', 'You do not own this vacancy.');
    }
    return serializeJob(doc);
  }

  async function createVacancy(uid, payload) {
    const profileDoc = await firestore.collection('employerProfiles').doc(uid).get();
    const profileData = profileDoc.exists ? profileDoc.data() : null;

    const companyName = profileData?.companyName || payload.companyName;
    if (!companyName) {
      throw new HttpError(
        422,
        'VALIDATION_ERROR',
        'companyName is required when no employer profile exists.',
      );
    }

    const companyLogo =
      profileData !== null
        ? (profileData.logoUrl ?? null)
        : (payload.companyLogo ?? null);

    const jobRef = firestore.collection('jobs').doc();
    const now = fieldValue.serverTimestamp();
    const deadlineValue = payload.deadline
      ? timestamp.fromDate(new Date(payload.deadline))
      : null;

    await jobRef.set({
      id: jobRef.id,
      title: payload.title,
      companyName,
      companyLogo,
      location: payload.location,
      description: payload.description,
      requirements: payload.requirements,
      experienceLevel: payload.experienceLevel,
      workMode: payload.workMode,
      skills: payload.skills,
      employmentType: payload.employmentType,
      salary: payload.salary ?? null,
      postedAt: now,
      deadline: deadlineValue,
      employerId: uid,
      latitude: payload.latitude ?? null,
      longitude: payload.longitude ?? null,
      status: 'open',
      updatedAt: now,
    });

    const createdDoc = await jobRef.get();
    return serializeJob(createdDoc);
  }

  async function updateVacancy(uid, jobId, payload) {
    const jobRef = firestore.collection('jobs').doc(jobId);
    const doc = await jobRef.get();
    if (!doc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Vacancy not found.');
    }
    if (doc.data().employerId !== uid) {
      throw new HttpError(403, 'FORBIDDEN', 'You do not own this vacancy.');
    }

    const updates = { ...payload };
    if (updates.deadline !== undefined) {
      updates.deadline = updates.deadline
        ? timestamp.fromDate(new Date(updates.deadline))
        : null;
    }
    updates.updatedAt = fieldValue.serverTimestamp();

    await jobRef.update(updates);
    const updatedDoc = await jobRef.get();
    return serializeJob(updatedDoc);
  }

  async function deleteVacancy(uid, jobId) {
    const jobRef = firestore.collection('jobs').doc(jobId);
    const doc = await jobRef.get();
    if (!doc.exists) {
      throw new HttpError(404, 'NOT_FOUND', 'Vacancy not found.');
    }
    if (doc.data().employerId !== uid) {
      throw new HttpError(403, 'FORBIDDEN', 'You do not own this vacancy.');
    }

    await jobRef.delete();
    return { deleted: true, id: jobId };
  }

  return {
    getEmployerProfile,
    upsertEmployerProfile,
    getVacancies,
    getVacancyById,
    createVacancy,
    updateVacancy,
    deleteVacancy,
  };
}

const defaultService = createEmployersService();

module.exports = {
  createEmployersService,
  ...defaultService,
};

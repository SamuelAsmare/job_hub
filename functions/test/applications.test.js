const { describe, it, beforeEach, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const express = require('express');
const request = require('supertest');

const { admin, auth, firestore: db } = require('../src/config/firebase');
const app = require('../src/app');
const { createApplicationsRouter } = require('../src/routes/applications.routes');
const { createApplicationsController } = require('../src/controllers/applications.controller');
const { createApplicationsService } = require('../src/services/applications.service');
const { errorMiddleware, HttpError } = require('../src/middleware/error.middleware');

class InMemoryFirestore {
  constructor() {
    this.collections = new Map();
  }

  seed(collectionName, docId, data) {
    if (!this.collections.has(collectionName)) this.collections.set(collectionName, new Map());
    this.collections.get(collectionName).set(docId, { ...data });
  }

  get(collectionName, docId) {
    return this.collections.get(collectionName)?.get(docId) ?? null;
  }

  collection(name) {
    if (!this.collections.has(name)) this.collections.set(name, new Map());
    const store = this.collections.get(name);
    const makeDoc = (id) => ({
      id,
      async get() {
        const data = store.get(id);
        return {
          id,
          exists: data !== undefined,
          ref: makeDoc(id),
          data: () => ({ ...data }),
        };
      },
      async set(data, options = {}) {
        const resolved = {};
        for (const [key, value] of Object.entries(data)) {
          resolved[key] =
            value && value._isServerTimestamp ? new Date().toISOString() : value;
        }
        store.set(id, options.merge && store.has(id)
          ? { ...store.get(id), ...resolved }
          : resolved);
      },
      async update(data) {
        const resolved = {};
        for (const [key, value] of Object.entries(data)) {
          resolved[key] =
            value && value._isServerTimestamp ? new Date().toISOString() : value;
        }
        store.set(id, { ...store.get(id), ...resolved });
      },
    });

    const buildQuery = (filters = [], orderField = null) => ({
      where(field, op, value) {
        return buildQuery([...filters, { field, op, value }], orderField);
      },
      orderBy(field) {
        return buildQuery(filters, field);
      },
      async get() {
        let entries = Array.from(store.entries()).map(([id, data]) => ({ id, data }));
        for (const filter of filters) {
          entries = entries.filter((entry) => entry.data[filter.field] === filter.value);
        }
        if (orderField) {
          entries.sort((a, b) =>
            String(b.data[orderField] ?? '').localeCompare(String(a.data[orderField] ?? '')),
          );
        }
        const docs = entries.map((entry) => ({
          id: entry.id,
          exists: true,
          data: () => ({ ...entry.data }),
        }));
        return { empty: docs.length === 0, docs };
      },
    });

    return {
      doc: (id) => makeDoc(id),
      where: (field, op, value) => buildQuery([{ field, op, value }]),
    };
  }
}

describe('Applications backend API', () => {
  let mockDb;
  let mockFiles;
  let failNextUpload;
  let cvApp;
  let originals;

  beforeEach(() => {
    mockDb = new InMemoryFirestore();
    mockFiles = new Map();
    failNextUpload = false;
    originals = {
      collection: db.collection,
      runTransaction: db.runTransaction,
      verifyIdToken: auth.verifyIdToken,
      serverTimestamp: admin.firestore.FieldValue.serverTimestamp,
    };

    mockDb.seed('users', 'seeker_1', { id: 'seeker_1', role: 'jobSeeker', fullName: 'Seeker One', email: 's1@example.com' });
    mockDb.seed('users', 'seeker_2', { id: 'seeker_2', role: 'jobSeeker', fullName: 'Seeker Two', email: 's2@example.com' });
    mockDb.seed('users', 'emp_1', { id: 'emp_1', role: 'employer', fullName: 'Employer One' });
    mockDb.seed('users', 'emp_2', { id: 'emp_2', role: 'employer', fullName: 'Employer Two' });

    db.collection = (name) => mockDb.collection(name);
    db.runTransaction = undefined;
    admin.firestore.FieldValue.serverTimestamp = () => ({ _isServerTimestamp: true });

    const mockStorage = {
      async uploadObject({ objectPath, bytes, contentType }) {
        if (failNextUpload) {
          throw new HttpError(
            502,
            'CV_UPLOAD_FAILED',
            'Could not upload CV right now. Please try again.',
          );
        }
        mockFiles.set(objectPath, { bytes, contentType });
        return { objectPath };
      },
      async createSignedUrl({ objectPath, expiresIn = 60 }) {
        if (!mockFiles.has(objectPath)) {
          throw new HttpError(
            404,
            'CV_UNAVAILABLE',
            'CV unavailable, please upload again',
          );
        }
        return {
          signedUrl: `https://example.supabase.co/storage/v1/object/sign/cvs/${objectPath}?token=short-lived`,
          expiresIn,
        };
      },
    };
    const cvService = createApplicationsService({ storageService: mockStorage });
    cvApp = express();
    cvApp.use('/applications/cv', express.raw({ type: () => true, limit: '6mb' }));
    cvApp.use(express.json());
    cvApp.use('/applications', createApplicationsRouter({
      controller: createApplicationsController(cvService),
    }));
    cvApp.use(errorMiddleware);
    auth.verifyIdToken = async (token) => {
      const tokens = {
        'token-seeker-1': { uid: 'seeker_1' },
        'token-seeker-2': { uid: 'seeker_2' },
        'token-emp-1': { uid: 'emp_1' },
        'token-emp-2': { uid: 'emp_2' },
      };
      if (!tokens[token]) throw new Error('Invalid token');
      return tokens[token];
    };
  });

  afterEach(() => {
    db.collection = originals.collection;
    db.runTransaction = originals.runTransaction;
    auth.verifyIdToken = originals.verifyIdToken;
    admin.firestore.FieldValue.serverTimestamp = originals.serverTimestamp;
  });

  function bearer(role) {
    return `Bearer token-${role}`;
  }

  it('submits successfully, returns employerId, and creates an idempotent notification', async () => {
    mockDb.seed('jobs', 'job_1', {
      id: 'job_1', title: 'Flutter Developer', companyName: 'Acme',
      employerId: 'emp_1', status: 'open',
    });

    const first = await request(app).post('/applications')
      .set('Authorization', bearer('seeker-1'))
      .send({ jobId: 'job_1', cvReference: 'cvs/seeker_1/resume.pdf', cvFileName: 'resume.pdf', coverLetter: 'Hello' });
    assert.equal(first.status, 201);
    assert.equal(first.body.success, true);
    assert.equal(first.body.data.applicantId, 'seeker_1');
    assert.equal(first.body.data.employerId, 'emp_1');
    assert.equal(first.body.data.status, 'pending');

    const stored = mockDb.get('applications', 'job_1_seeker_1');
    assert.equal(stored.jobTitle, 'Flutter Developer');
    assert.equal(mockDb.get('notifications', 'application_job_1_seeker_1_submitted').userId, 'emp_1');
    assert.equal(mockDb.get('notifications', 'application_job_1_seeker_1_submitted_seeker').userId, 'seeker_1');
  });

  it('returns 409 for duplicate applications', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });
    const payload = { jobId: 'job_1', cvReference: 'cvs/seeker_1/cv.pdf', cvFileName: 'cv.pdf', coverLetter: 'Hi' };
    await request(app).post('/applications').set('Authorization', bearer('seeker-1')).send(payload);
    const duplicate = await request(app).post('/applications').set('Authorization', bearer('seeker-1')).send(payload);
    assert.equal(duplicate.status, 409);
    assert.equal(duplicate.body.error.code, 'CONFLICT');
  });

  it('returns 404 for missing jobs and 409 for closed jobs', async () => {
    const missing = await request(app).post('/applications').set('Authorization', bearer('seeker-1'))
      .send({ jobId: 'missing', cvReference: 'cvs/seeker_1/cv.pdf', cvFileName: 'cv.pdf', coverLetter: 'Hi' });
    assert.equal(missing.status, 404);

    mockDb.seed('jobs', 'closed', { id: 'closed', title: 'Closed', companyName: 'Co', employerId: 'emp_1', status: 'closed' });
    const closed = await request(app).post('/applications').set('Authorization', bearer('seeker-1'))
      .send({ jobId: 'closed', cvReference: 'cvs/seeker_1/cv.pdf', cvFileName: 'cv.pdf', coverLetter: 'Hi' });
    assert.equal(closed.status, 409);
  });

  it('rejects applications after the deadline and allows future deadlines', async () => {
    const job = { title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' };
    mockDb.seed('jobs', 'expired', { ...job, deadline: new Date(Date.now() - 60000).toISOString() });
    mockDb.seed('jobs', 'future', { ...job, deadline: { toDate: () => new Date(Date.now() + 60000) } });
    const payload = { cvReference: 'cvs/seeker_1/cv.pdf', cvFileName: 'cv.pdf', coverLetter: 'Hi' };
    const expired = await request(app).post('/applications').set('Authorization', bearer('seeker-1'))
      .send({ ...payload, jobId: 'expired' });
    assert.equal(expired.status, 409);
    assert.equal(expired.body.error.code, 'DEADLINE_PASSED');
    assert.equal(mockDb.get('applications', 'expired_seeker_1'), null);
    const future = await request(app).post('/applications').set('Authorization', bearer('seeker-1'))
      .send({ ...payload, jobId: 'future' });
    assert.equal(future.status, 201);
  });

  it('enforces roles and cross-user/cross-employer authorization', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });
    mockDb.seed('applications', 'job_1_seeker_1', {
      id: 'job_1_seeker_1', jobId: 'job_1', jobTitle: 'Job', companyName: 'Co',
      applicantId: 'seeker_1', employerId: 'emp_1', cvReference: 'cv', cvFileName: 'cv.pdf',
      coverLetter: 'Hi', appliedAt: '2026-12-20T00:00:00.000Z', status: 'pending',
    });

    const employerPost = await request(app).post('/applications').set('Authorization', bearer('emp-1'))
      .send({ jobId: 'job_1', cvReference: 'cvs/emp_1/cv.pdf', cvFileName: 'cv.pdf', coverLetter: 'Hi' });
    assert.equal(employerPost.status, 403);

    const crossSeeker = await request(app).get('/applications/job_1_seeker_1').set('Authorization', bearer('seeker-2'));
    assert.equal(crossSeeker.status, 403);

    const crossEmployer = await request(app).get('/applications/job_1_seeker_1').set('Authorization', bearer('emp-2'));
    assert.equal(crossEmployer.status, 403);

    const wrongJobEmployer = await request(app).get('/applications/job/job_1').set('Authorization', bearer('emp-2'));
    assert.equal(wrongJobEmployer.status, 403);
  });

  it('updates status for the owner and creates an idempotent applicant notification', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });
    mockDb.seed('applications', 'job_1_seeker_1', {
      id: 'job_1_seeker_1', jobId: 'job_1', jobTitle: 'Job', companyName: 'Co',
      applicantId: 'seeker_1', employerId: 'emp_1', cvReference: 'cv', cvFileName: 'cv.pdf',
      coverLetter: 'Hi', appliedAt: '2026-12-20T00:00:00.000Z', status: 'pending',
    });

    const updated = await request(app).patch('/applications/job_1_seeker_1/status')
      .set('Authorization', bearer('emp-1'))
      .send({ status: 'shortlisted', employerFeedback: 'Strong candidate' });
    assert.equal(updated.status, 200);
    assert.equal(updated.body.data.status, 'shortlisted');
    assert.equal(updated.body.data.employerFeedback, 'Strong candidate');
    assert.equal(mockDb.get('notifications', 'application_job_1_seeker_1_status_shortlisted').userId, 'seeker_1');

    const repeated = await request(app).patch('/applications/job_1_seeker_1/status')
      .set('Authorization', bearer('emp-1'))
      .send({ status: 'shortlisted' });
    assert.equal(repeated.status, 200);
  });

  it('rejects invalid status values', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', employerId: 'emp_1', title: 'Job', status: 'open' });
    mockDb.seed('applications', 'job_1_seeker_1', { id: 'job_1_seeker_1', jobId: 'job_1', jobTitle: 'Job', applicantId: 'seeker_1', employerId: 'emp_1' });
    const response = await request(app).patch('/applications/job_1_seeker_1/status')
      .set('Authorization', bearer('emp-1'))
      .send({ status: 'invalid' });
    assert.equal(response.status, 422);
    assert.equal(response.body.error.code, 'VALIDATION_ERROR');
  });

  it('lists seeker applications and employer job applicants', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });
    mockDb.seed('applications', 'job_1_seeker_1', {
      id: 'job_1_seeker_1', jobId: 'job_1', jobTitle: 'Job', companyName: 'Co',
      applicantId: 'seeker_1', employerId: 'emp_1', cvReference: 'cv', cvFileName: 'cv.pdf',
      coverLetter: 'Hi', appliedAt: '2026-12-20T00:00:00.000Z', status: 'pending',
    });

    const mine = await request(app).get('/applications/me').set('Authorization', bearer('seeker-1'));
    assert.equal(mine.status, 200);
    assert.equal(mine.body.data.length, 1);

    const applicants = await request(app).get('/applications/job/job_1').set('Authorization', bearer('emp-1'));
    assert.equal(applicants.status, 200);
    assert.equal(applicants.body.data.length, 1);
  });

  it('accepts legacy local cvReference from older app versions on POST /applications', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });

    const legacy = await request(app).post('/applications')
      .set('Authorization', bearer('seeker-1'))
      .send({
        jobId: 'job_1',
        cvReference: '/data/data/com.smny.job_hub/cache/file_picker/123/cv.pdf',
        cvFileName: 'cv.pdf',
        coverLetter: 'Hi',
      });
    assert.equal(legacy.status, 201);
    assert.equal(
      legacy.body.data.cvReference,
      '/data/data/com.smny.job_hub/cache/file_picker/123/cv.pdf',
    );
  });

  it('uploads PDF and DOCX CVs to Supabase storage with validation and size limit', async () => {
    const pdfBytes = Buffer.from('%PDF-1.4 sample content');
    const pdfRes = await request(cvApp)
      .post('/applications/cv')
      .set('Authorization', bearer('seeker-1'))
      .set('Content-Type', 'application/pdf')
      .set('X-File-Name', 'my resume.pdf')
      .send(pdfBytes);
    assert.equal(pdfRes.status, 201);
    assert.match(pdfRes.body.data.cvReference, /^seeker_1\/\d+_[0-9a-f-]+_my_resume\.pdf$/);
    assert.equal(pdfRes.body.data.cvFileName, 'my_resume.pdf');
    assert.equal(mockFiles.has(pdfRes.body.data.cvReference), true);

    const docxBytes = Buffer.from([0x50, 0x4b, 0x03, 0x04, 0x14, 0x00]);
    const docxRes = await request(cvApp)
      .post('/applications/cv')
      .set('Authorization', bearer('seeker-1'))
      .set('Content-Type', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document')
      .set('X-File-Name', 'resume.docx')
      .send(docxBytes);
    assert.equal(docxRes.status, 201);
    assert.match(docxRes.body.data.cvReference, /^seeker_1\/\d+_[0-9a-f-]+_resume\.docx$/);

    const employerUpload = await request(cvApp)
      .post('/applications/cv')
      .set('Authorization', bearer('emp-1'))
      .set('Content-Type', 'application/pdf')
      .set('X-File-Name', 'resume.pdf')
      .send(pdfBytes);
    assert.equal(employerUpload.status, 403);

    const wrongType = await request(cvApp)
      .post('/applications/cv')
      .set('Authorization', bearer('seeker-1'))
      .set('Content-Type', 'text/plain')
      .set('X-File-Name', 'notes.txt')
      .send(Buffer.from('plain text'));
    assert.equal(wrongType.status, 422);
    assert.equal(wrongType.body.error.code, 'INVALID_FILE_TYPE');

    const spoofedPdf = await request(cvApp)
      .post('/applications/cv')
      .set('Authorization', bearer('seeker-1'))
      .set('Content-Type', 'application/pdf')
      .set('X-File-Name', 'fake.pdf')
      .send(Buffer.from('not a pdf'));
    assert.equal(spoofedPdf.status, 422);
    assert.equal(spoofedPdf.body.error.code, 'INVALID_FILE_TYPE');

    const oversized = await request(cvApp)
      .post('/applications/cv')
      .set('Authorization', bearer('seeker-1'))
      .set('Content-Type', 'application/pdf')
      .set('X-File-Name', 'big.pdf')
      .send(Buffer.concat([Buffer.from('%PDF-1.4'), Buffer.alloc(5 * 1024 * 1024)]));
    assert.equal(oversized.status, 413);
    assert.equal(oversized.body.error.code, 'FILE_TOO_LARGE');

    failNextUpload = true;
    const failedUpload = await request(cvApp)
      .post('/applications/cv')
      .set('Authorization', bearer('seeker-1'))
      .set('Content-Type', 'application/pdf')
      .set('X-File-Name', 'resume.pdf')
      .send(pdfBytes);
    assert.equal(failedUpload.status, 502);
    assert.equal(failedUpload.body.error.code, 'CV_UPLOAD_FAILED');
  });

  it('returns short-lived signed CV URL to applicant and owning employer, enforces 403/404, and supports re-upload', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });
    mockDb.seed('applications', 'job_1_seeker_1', {
      id: 'job_1_seeker_1', jobId: 'job_1', jobTitle: 'Job', companyName: 'Co',
      applicantId: 'seeker_1', employerId: 'emp_1',
      cvReference: 'seeker_1/123_abebe_cv.pdf', cvFileName: 'abebe_cv.pdf',
      coverLetter: 'Hi', appliedAt: '2026-12-20T00:00:00.000Z', status: 'pending',
    });
    mockFiles.set('seeker_1/123_abebe_cv.pdf', {
      bytes: Buffer.from('%PDF-1.4 sample'),
      contentType: 'application/pdf',
    });

    const empOk = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('emp-1'));
    assert.equal(empOk.status, 200);
    assert.equal(empOk.headers['cache-control'], 'private, no-store');
    assert.match(empOk.body.data.signedUrl, /^https:\/\/example\.supabase\.co\/storage\/v1\/object\/sign\/cvs\/seeker_1\/123_abebe_cv\.pdf/);
    assert.equal(empOk.body.data.fileName, 'abebe_cv.pdf');

    const seekerOk = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('seeker-1'));
    assert.equal(seekerOk.status, 200);
    assert.equal(seekerOk.body.data.signedUrl, empOk.body.data.signedUrl);

    const otherEmployer = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('emp-2'));
    assert.equal(otherEmployer.status, 403);

    const otherSeeker = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('seeker-2'));
    assert.equal(otherSeeker.status, 403);

    // Legacy local-path application returns CV_UNAVAILABLE
    mockDb.seed('applications', 'job_1_seeker_legacy', {
      id: 'job_1_seeker_legacy', jobId: 'job_1', jobTitle: 'Job', companyName: 'Co',
      applicantId: 'seeker_1', employerId: 'emp_1',
      cvReference: '/data/data/com.smny.job_hub/cache/file_picker/old.pdf',
      cvFileName: 'old.pdf',
      coverLetter: 'Hi', appliedAt: '2026-12-20T00:00:00.000Z', status: 'pending',
    });
    const legacyGet = await request(cvApp).get('/applications/job_1_seeker_legacy/cv')
      .set('Authorization', bearer('emp-1'));
    assert.equal(legacyGet.status, 404);
    assert.equal(legacyGet.body.error.code, 'CV_UNAVAILABLE');
    assert.equal(legacyGet.body.error.message, 'CV unavailable, please upload again');

    // Applicant can re-upload CV on legacy application
    const otherReupload = await request(cvApp).patch('/applications/job_1_seeker_legacy/cv')
      .set('Authorization', bearer('seeker-2'))
      .send({ cvReference: 'seeker_2/new.pdf', cvFileName: 'new.pdf' });
    assert.equal(otherReupload.status, 403);

    const reupload = await request(cvApp).patch('/applications/job_1_seeker_legacy/cv')
      .set('Authorization', bearer('seeker-1'))
      .send({ cvReference: 'seeker_1/123_abebe_cv.pdf', cvFileName: 'abebe_cv.pdf' });
    assert.equal(reupload.status, 200);
    assert.equal(reupload.body.data.cvReference, 'seeker_1/123_abebe_cv.pdf');
  });
});

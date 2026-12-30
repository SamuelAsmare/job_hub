const { describe, it, beforeEach, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const { Readable } = require('node:stream');
const express = require('express');
const request = require('supertest');

const { admin, auth, firestore: db } = require('../src/config/firebase');
const app = require('../src/app');
const { createApplicationsRouter } = require('../src/routes/applications.routes');
const { createApplicationsController } = require('../src/controllers/applications.controller');
const { createApplicationsService } = require('../src/services/applications.service');
const { errorMiddleware } = require('../src/middleware/error.middleware');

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
  let cvApp;
  let originals;

  beforeEach(() => {
    mockDb = new InMemoryFirestore();
    mockFiles = new Map();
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

    const mockBucket = {
      file: (path) => ({
        exists: async () => [mockFiles.has(path)],
        createReadStream: () => Readable.from([mockFiles.get(path) ?? Buffer.alloc(0)]),
      }),
    };
    const cvService = createApplicationsService({ storageBucket: mockBucket });
    cvApp = express();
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

  it('rejects application creation with an invalid or cross-user cvReference', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });

    const crossUser = await request(app).post('/applications')
      .set('Authorization', bearer('seeker-1'))
      .send({ jobId: 'job_1', cvReference: 'cvs/seeker_2/cv.pdf', cvFileName: 'cv.pdf', coverLetter: 'Hi' });
    assert.equal(crossUser.status, 422);
    assert.equal(crossUser.body.error.code, 'VALIDATION_ERROR');

    const localPath = await request(app).post('/applications')
      .set('Authorization', bearer('seeker-1'))
      .send({ jobId: 'job_1', cvReference: '/storage/emulated/0/cv.pdf', cvFileName: 'cv.pdf', coverLetter: 'Hi' });
    assert.equal(localPath.status, 422);
    assert.equal(localPath.body.error.code, 'VALIDATION_ERROR');
  });

  it('streams applicant CV only to the owning employer and enforces 403/404', async () => {
    mockDb.seed('jobs', 'job_1', { id: 'job_1', title: 'Job', companyName: 'Co', employerId: 'emp_1', status: 'open' });
    mockDb.seed('applications', 'job_1_seeker_1', {
      id: 'job_1_seeker_1', jobId: 'job_1', jobTitle: 'Job', companyName: 'Co',
      applicantId: 'seeker_1', employerId: 'emp_1',
      cvReference: 'cvs/seeker_1/abebe_cv.pdf', cvFileName: 'abebe_cv.pdf',
      coverLetter: 'Hi', appliedAt: '2026-12-20T00:00:00.000Z', status: 'pending',
    });
    mockFiles.set('cvs/seeker_1/abebe_cv.pdf', Buffer.from('%PDF-1.4 sample'));

    const ok = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('emp-1'));
    assert.equal(ok.status, 200);
    assert.equal(ok.headers['content-type'], 'application/pdf');
    assert.equal(ok.headers['x-content-type-options'], 'nosniff');
    assert.equal(ok.headers['cache-control'], 'private, no-store');
    assert.match(ok.headers['content-disposition'], /attachment; filename="abebe_cv\.pdf"/);
    assert.equal(Buffer.from(ok.body).toString(), '%PDF-1.4 sample');

    const otherEmployer = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('emp-2'));
    assert.equal(otherEmployer.status, 403);

    const seeker = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('seeker-1'));
    assert.equal(seeker.status, 403);

    mockFiles.delete('cvs/seeker_1/abebe_cv.pdf');
    const missingFile = await request(cvApp).get('/applications/job_1_seeker_1/cv')
      .set('Authorization', bearer('emp-1'));
    assert.equal(missingFile.status, 404);
    assert.equal(missingFile.body.error.code, 'CV_NOT_FOUND');
  });
});

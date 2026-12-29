const { describe, it, beforeEach, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');

const { admin, auth, firestore: db } = require('../src/config/firebase');
const app = require('../src/app');

class InMemoryFirestore {
  constructor() {
    this.collections = new Map();
    this.autoIdCounter = 0;
  }

  seed(collectionName, docId, data) {
    if (!this.collections.has(collectionName)) {
      this.collections.set(collectionName, new Map());
    }
    this.collections.get(collectionName).set(docId, { ...data });
  }

  getDocData(collectionName, docId) {
    return this.collections.get(collectionName)?.get(docId) ?? null;
  }

  collection(collectionName) {
    if (!this.collections.has(collectionName)) {
      this.collections.set(collectionName, new Map());
    }
    const store = this.collections.get(collectionName);
    const self = this;

    const makeDocRef = (id) => ({
      id,
      _collection: collectionName,
      async get() {
        const data = store.get(id);
        return {
          id,
          exists: data !== undefined,
          ref: makeDocRef(id),
          data: () => (data !== undefined ? { ...data } : undefined),
        };
      },
      async set(data, options = {}) {
        const resolved = self._resolveSentinels(data);
        if (options.merge && store.has(id)) {
          store.set(id, { ...store.get(id), ...resolved });
        } else {
          store.set(id, resolved);
        }
      },
      async update(data) {
        if (!store.has(id)) {
          throw new Error(`Document ${collectionName}/${id} does not exist`);
        }
        const resolved = self._resolveSentinels(data);
        store.set(id, { ...store.get(id), ...resolved });
      },
      async delete() {
        store.delete(id);
      },
    });

    const buildQuery = (filters = [], orderByField = null, orderDir = 'asc') => ({
      where(field, op, value) {
        return buildQuery([...filters, { field, op, value }], orderByField, orderDir);
      },
      orderBy(field, dir = 'asc') {
        return buildQuery(filters, field, dir);
      },
      async get() {
        let entries = Array.from(store.entries()).map(([id, data]) => ({
          id,
          data,
        }));

        for (const { field, op, value } of filters) {
          if (op === '==') {
            entries = entries.filter((e) => e.data[field] === value);
          }
        }

        if (orderByField) {
          entries.sort((a, b) => {
            const av = a.data[orderByField] ?? '';
            const bv = b.data[orderByField] ?? '';
            const cmp = String(av).localeCompare(String(bv));
            return orderDir === 'desc' ? -cmp : cmp;
          });
        }

        const docs = entries.map((e) => ({
          id: e.id,
          exists: true,
          ref: makeDocRef(e.id),
          data: () => ({ ...e.data }),
        }));

        return {
          empty: docs.length === 0,
          size: docs.length,
          docs,
        };
      },
    });

    return {
      doc(id) {
        const docId = id || `auto_${++self.autoIdCounter}`;
        return makeDocRef(docId);
      },
      where(field, op, value) {
        return buildQuery([{ field, op, value }]);
      },
      orderBy(field, dir = 'asc') {
        return buildQuery([], field, dir);
      },
    };
  }

  batch() {
    const ops = [];
    return {
      update(ref, data) {
        ops.push(() => ref.update(data));
      },
      async commit() {
        for (const op of ops) {
          await op();
        }
      },
    };
  }

  _resolveSentinels(obj) {
    const out = {};
    for (const [key, value] of Object.entries(obj)) {
      if (value && value._isServerTimestamp) {
        out[key] = new Date().toISOString();
      } else {
        out[key] = value;
      }
    }
    return out;
  }
}

describe('Employer Backend API (/employer)', () => {
  let mockDb;
  let origCollection;
  let origBatch;
  let origVerifyIdToken;
  let origServerTimestamp;
  let origFromDate;

  beforeEach(() => {
    mockDb = new InMemoryFirestore();

    mockDb.seed('users', 'emp_1', {
      id: 'emp_1',
      email: 'emp1@example.com',
      role: 'employer',
    });
    mockDb.seed('users', 'emp_2', {
      id: 'emp_2',
      email: 'emp2@example.com',
      role: 'employer',
    });
    mockDb.seed('users', 'seeker_1', {
      id: 'seeker_1',
      email: 'seeker@example.com',
      role: 'jobSeeker',
    });

    origCollection = db.collection.bind(db);
    origBatch = db.batch.bind(db);
    origVerifyIdToken = auth.verifyIdToken.bind(auth);
    origServerTimestamp = admin.firestore.FieldValue.serverTimestamp;
    origFromDate = admin.firestore.Timestamp.fromDate;

    db.collection = (name) => mockDb.collection(name);
    db.batch = () => mockDb.batch();
    admin.firestore.FieldValue.serverTimestamp = () => ({ _isServerTimestamp: true });
    admin.firestore.Timestamp.fromDate = (date) => date.toISOString();

    auth.verifyIdToken = async (token) => {
      const tokens = {
        'token-emp-1': { uid: 'emp_1', email: 'emp1@example.com' },
        'token-emp-2': { uid: 'emp_2', email: 'emp2@example.com' },
        'token-seeker-1': { uid: 'seeker_1', email: 'seeker@example.com' },
        'token-new-user': { uid: 'new_user', email: 'new@example.com' },
      };
      if (!tokens[token]) {
        throw new Error('Invalid token');
      }
      return tokens[token];
    };
  });

  afterEach(() => {
    db.collection = origCollection;
    db.batch = origBatch;
    auth.verifyIdToken = origVerifyIdToken;
    admin.firestore.FieldValue.serverTimestamp = origServerTimestamp;
    admin.firestore.Timestamp.fromDate = origFromDate;
  });

  describe('Auth & Role Guards', () => {
    it('returns 401 when Authorization header is missing or token is invalid', async () => {
      const missingRes = await request(app).get('/employer/profile');
      assert.equal(missingRes.status, 401);
      assert.equal(missingRes.body.success, false);
      assert.equal(missingRes.body.error.code, 'UNAUTHORIZED');

      const invalidRes = await request(app)
        .get('/employer/vacancies')
        .set('Authorization', 'Bearer bad-token');
      assert.equal(invalidRes.status, 401);
      assert.equal(invalidRes.body.error.code, 'UNAUTHORIZED');
    });

    it('returns 403 for jobSeeker or unregistered user (role: null)', async () => {
      const seekerRes = await request(app)
        .get('/employer/profile')
        .set('Authorization', 'Bearer token-seeker-1');
      assert.equal(seekerRes.status, 403);
      assert.equal(seekerRes.body.error.code, 'FORBIDDEN');

      const newUserRes = await request(app)
        .get('/employer/vacancies')
        .set('Authorization', 'Bearer token-new-user');
      assert.equal(newUserRes.status, 403);
      assert.equal(newUserRes.body.error.code, 'FORBIDDEN');
    });
  });

  describe('GET /employer/profile & PUT /employer/profile', () => {
    it('returns 404 when employer profile does not exist', async () => {
      const res = await request(app)
        .get('/employer/profile')
        .set('Authorization', 'Bearer token-emp-1');

      assert.equal(res.status, 404);
      assert.equal(res.body.success, false);
      assert.equal(res.body.error.code, 'NOT_FOUND');
    });

    it('returns 422 on invalid profile payload', async () => {
      const res = await request(app)
        .put('/employer/profile')
        .set('Authorization', 'Bearer token-emp-1')
        .send({ companyName: '', industry: 'Tech' });

      assert.equal(res.status, 422);
      assert.equal(res.body.success, false);
      assert.equal(res.body.error.code, 'VALIDATION_ERROR');
    });

    it('creates/updates employerProfiles/{uid}, returns 200, and batch-syncs jobs', async () => {
      mockDb.seed('jobs', 'job_1', {
        id: 'job_1',
        title: 'Backend Engineer',
        companyName: 'Old Name',
        companyLogo: null,
        employerId: 'emp_1',
        postedAt: '2026-12-01T00:00:00.000Z',
      });
      mockDb.seed('jobs', 'job_other', {
        id: 'job_other',
        title: 'Other Employer Job',
        companyName: 'Other Co',
        companyLogo: null,
        employerId: 'emp_2',
        postedAt: '2026-12-01T00:00:00.000Z',
      });

      const putRes = await request(app)
        .put('/employer/profile')
        .set('Authorization', 'Bearer token-emp-1')
        .send({
          companyName: 'Addis Tech Ltd',
          industry: 'Software',
          description: 'Building mobile and cloud products.',
          location: 'Addis Ababa',
          website: 'https://addistech.example.com',
          phone: '+251911000000',
          logoUrl: 'https://addistech.example.com/logo.png',
        });

      assert.equal(putRes.status, 200);
      assert.equal(putRes.body.success, true);
      assert.equal(putRes.body.data.employerId, 'emp_1');
      assert.equal(putRes.body.data.companyName, 'Addis Tech Ltd');
      assert.ok(putRes.body.data.updatedAt);

      // Verify batch-sync updated emp_1's job and did NOT touch emp_2's job
      const syncedJob = mockDb.getDocData('jobs', 'job_1');
      assert.equal(syncedJob.companyName, 'Addis Tech Ltd');
      assert.equal(syncedJob.companyLogo, 'https://addistech.example.com/logo.png');

      const untouchedJob = mockDb.getDocData('jobs', 'job_other');
      assert.equal(untouchedJob.companyName, 'Other Co');

      // Verify GET /employer/profile returns the saved profile
      const getRes = await request(app)
        .get('/employer/profile')
        .set('Authorization', 'Bearer token-emp-1');
      assert.equal(getRes.status, 200);
      assert.equal(getRes.body.data.companyName, 'Addis Tech Ltd');
    });
  });

  describe('Vacancies CRUD (/employer/vacancies)', () => {
    it('POST /employer/vacancies writes to jobs collection using employerProfiles/{uid} and sets status=open', async () => {
      mockDb.seed('employerProfiles', 'emp_1', {
        employerId: 'emp_1',
        companyName: 'Canonical Co',
        industry: 'Fintech',
        description: 'Fintech leader',
        logoUrl: 'https://canonical.example.com/logo.png',
      });

      const res = await request(app)
        .post('/employer/vacancies')
        .set('Authorization', 'Bearer token-emp-1')
        .send({
          title: 'Flutter Developer',
          companyName: 'Ignored Body Name',
          location: 'Addis Ababa',
          description: 'Build Flutter apps.',
          requirements: ['3+ years Flutter', 'Riverpod'],
          employmentType: 'Full-time',
          salary: '45,000 ETB',
          experienceLevel: 'Entry-level',
          workMode: 'Remote',
          skills: ['Testing'],
          deadline: new Date(Date.now() + 86400000).toISOString(),
        });

      assert.equal(res.status, 201);
      assert.equal(res.body.success, true);
      assert.equal(res.body.data.employerId, 'emp_1');
      assert.equal(res.body.data.companyName, 'Canonical Co');
      assert.equal(res.body.data.companyLogo, 'https://canonical.example.com/logo.png');
      assert.equal(res.body.data.status, 'open');
      assert.ok(res.body.data.id);
      assert.ok(res.body.data.postedAt);
      assert.ok(res.body.data.updatedAt);

      // Must be in `jobs` collection, never `vacancies`
      assert.ok(mockDb.getDocData('jobs', res.body.data.id));
      assert.equal(mockDb.collections.has('vacancies'), false);
    });

    it('POST /employer/vacancies falls back to body companyName when no profile exists and validates input', async () => {
      const invalidRes = await request(app)
        .post('/employer/vacancies')
        .set('Authorization', 'Bearer token-emp-1')
        .send({
          title: '',
          location: 'Addis Ababa',
          requirements: [],
          employmentType: 'InvalidType',
        });
      assert.equal(invalidRes.status, 422);
      assert.equal(invalidRes.body.error.code, 'VALIDATION_ERROR');

      const res = await request(app)
        .post('/employer/vacancies')
        .set('Authorization', 'Bearer token-emp-1')
        .send({
          title: 'QA Engineer',
          companyName: 'Fallback Co',
          location: 'Remote',
          description: 'Test mobile and API.',
          requirements: ['Automated testing'],
          employmentType: 'Remote',
          experienceLevel: 'Entry-level',
          workMode: 'Remote',
          skills: ['Testing'],
          deadline: new Date(Date.now() + 86400000).toISOString(),
        });

      assert.equal(res.status, 201);
      assert.equal(res.body.data.companyName, 'Fallback Co');
      assert.equal(res.body.data.status, 'open');
    });

    it('GET /employer/vacancies returns only caller vacancies ordered by postedAt DESC', async () => {
      mockDb.seed('jobs', 'j1', {
        id: 'j1',
        title: 'Older Job',
        companyName: 'Co',
        location: 'Addis',
        description: 'Desc',
        requirements: ['A'],
        employmentType: 'Full-time',
        employerId: 'emp_1',
        postedAt: '2026-12-01T10:00:00.000Z',
        status: 'open',
      });
      mockDb.seed('jobs', 'j2', {
        id: 'j2',
        title: 'Newer Job',
        companyName: 'Co',
        location: 'Addis',
        description: 'Desc',
        requirements: ['B'],
        employmentType: 'Contract',
        employerId: 'emp_1',
        postedAt: '2026-12-10T10:00:00.000Z',
        status: 'open',
      });
      mockDb.seed('jobs', 'j3', {
        id: 'j3',
        title: 'Other Employer Job',
        companyName: 'Other',
        location: 'Addis',
        description: 'Desc',
        requirements: ['C'],
        employmentType: 'Full-time',
        employerId: 'emp_2',
        postedAt: '2026-12-15T10:00:00.000Z',
        status: 'open',
      });

      const res = await request(app)
        .get('/employer/vacancies')
        .set('Authorization', 'Bearer token-emp-1');

      assert.equal(res.status, 200);
      assert.equal(res.body.data.length, 2);
      assert.equal(res.body.data[0].id, 'j2');
      assert.equal(res.body.data[1].id, 'j1');
    });

    it('GET/PUT/DELETE /employer/vacancies/:jobId enforce ownership (403) and existence (404)', async () => {
      mockDb.seed('jobs', 'j_emp2', {
        id: 'j_emp2',
        title: 'Emp 2 Job',
        companyName: 'Co2',
        location: 'Addis',
        description: 'Desc',
        requirements: ['Skill'],
        employmentType: 'Full-time',
        employerId: 'emp_2',
        postedAt: '2026-12-10T10:00:00.000Z',
        status: 'open',
      });

      // 404 for missing job
      const notFoundRes = await request(app)
        .get('/employer/vacancies/missing_id')
        .set('Authorization', 'Bearer token-emp-1');
      assert.equal(notFoundRes.status, 404);

      // 403 for non-owner on GET, PUT, DELETE
      const getForbidden = await request(app)
        .get('/employer/vacancies/j_emp2')
        .set('Authorization', 'Bearer token-emp-1');
      assert.equal(getForbidden.status, 403);

      const putForbidden = await request(app)
        .put('/employer/vacancies/j_emp2')
        .set('Authorization', 'Bearer token-emp-1')
        .send({ status: 'closed' });
      assert.equal(putForbidden.status, 403);

      const delForbidden = await request(app)
        .delete('/employer/vacancies/j_emp2')
        .set('Authorization', 'Bearer token-emp-1');
      assert.equal(delForbidden.status, 403);
    });

    it('PUT and DELETE /employer/vacancies/:jobId succeed for owner', async () => {
      mockDb.seed('jobs', 'j_emp1', {
        id: 'j_emp1',
        title: 'Original Title',
        companyName: 'Co1',
        location: 'Addis',
        description: 'Desc',
        requirements: ['Skill'],
        employmentType: 'Full-time',
        employerId: 'emp_1',
        postedAt: '2026-12-10T10:00:00.000Z',
        status: 'open',
      });

      const badPut = await request(app)
        .put('/employer/vacancies/j_emp1')
        .set('Authorization', 'Bearer token-emp-1')
        .send({ status: 'archived' });
      assert.equal(badPut.status, 422);

      const putRes = await request(app)
        .put('/employer/vacancies/j_emp1')
        .set('Authorization', 'Bearer token-emp-1')
        .send({ title: 'Updated Title', status: 'closed' });
      assert.equal(putRes.status, 200);
      assert.equal(putRes.body.data.title, 'Updated Title');
      assert.equal(putRes.body.data.status, 'closed');
      assert.ok(putRes.body.data.updatedAt);

      const delRes = await request(app)
        .delete('/employer/vacancies/j_emp1')
        .set('Authorization', 'Bearer token-emp-1');
      assert.equal(delRes.status, 200);
      assert.deepEqual(delRes.body.data, { deleted: true, id: 'j_emp1' });
      assert.equal(mockDb.getDocData('jobs', 'j_emp1'), null);
    });
  });
});

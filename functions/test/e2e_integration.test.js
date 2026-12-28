const { describe, it, beforeEach, afterEach } = require("node:test");
const assert = require("node:assert/strict");
const request = require("supertest");

const { auth, firestore } = require("../src/config/firebase");
const app = require("../src/app");

describe("Cross-feature GET /profile/seeker/:userId integration", () => {
  let origCollection;
  let origVerifyIdToken;
  let collections;

  beforeEach(() => {
    collections = new Map([
      [
        "users",
        new Map([
          [
            "seeker_1",
            {
              id: "seeker_1",
              fullName: "Abebe Kebede",
              email: "abebe@example.com",
              role: "jobSeeker",
            },
          ],
          [
            "seeker_2",
            {
              id: "seeker_2",
              fullName: "Sara Tesfaye",
              email: "sara@example.com",
              role: "jobSeeker",
            },
          ],
          [
            "emp_1",
            {
              id: "emp_1",
              fullName: "Addis Tech HR",
              email: "hr@addistech.et",
              role: "employer",
            },
          ],
          [
            "emp_2",
            {
              id: "emp_2",
              fullName: "Other Co HR",
              email: "hr@other.et",
              role: "employer",
            },
          ],
        ]),
      ],
      [
        "jobSeekerProfiles",
        new Map([
          [
            "seeker_1",
            {
              userId: "seeker_1",
              phone: "+251911223344",
              bio: "Flutter developer",
              skills: ["Dart", "Flutter"],
              education: ["BSc CS"],
              experience: ["2 years mobile"],
              cvUrl: "https://example.com/cv.pdf",
            },
          ],
        ]),
      ],
      [
        "applications",
        new Map([
          [
            "job_1_seeker_1",
            {
              id: "job_1_seeker_1",
              jobId: "job_1",
              applicantId: "seeker_1",
              employerId: "emp_1",
              status: "pending",
            },
          ],
        ]),
      ],
    ]);

    origCollection = firestore.collection.bind(firestore);
    origVerifyIdToken = auth.verifyIdToken.bind(auth);

    firestore.collection = (name) => {
      if (!collections.has(name)) {
        collections.set(name, new Map());
      }
      const store = collections.get(name);

      const buildQuery = (filters = []) => ({
        where(field, op, value) {
          return buildQuery([...filters, { field, op, value }]);
        },
        async get() {
          let entries = Array.from(store.entries()).map(([id, data]) => ({
            id,
            data,
          }));
          for (const { field, op, value } of filters) {
            if (op === "==") {
              entries = entries.filter((e) => e.data[field] === value);
            }
          }
          const docs = entries.map((e) => ({
            id: e.id,
            exists: true,
            data: () => ({ ...e.data }),
          }));
          return { empty: docs.length === 0, size: docs.length, docs };
        },
      });

      return {
        doc(id) {
          return {
            async get() {
              const data = store.get(id);
              return {
                id,
                exists: data !== undefined,
                data: () => (data !== undefined ? { ...data } : undefined),
              };
            },
          };
        },
        where(field, op, value) {
          return buildQuery([{ field, op, value }]);
        },
      };
    };

    auth.verifyIdToken = async (token) => {
      const map = {
        "tok-seeker-1": { uid: "seeker_1", email: "abebe@example.com" },
        "tok-seeker-2": { uid: "seeker_2", email: "sara@example.com" },
        "tok-emp-1": { uid: "emp_1", email: "hr@addistech.et" },
        "tok-emp-2": { uid: "emp_2", email: "hr@other.et" },
      };
      if (!map[token]) throw new Error("Invalid token");
      return map[token];
    };
  });

  afterEach(() => {
    firestore.collection = origCollection;
    auth.verifyIdToken = origVerifyIdToken;
  });

  it("allows jobSeeker to fetch their own profile via /profile/seeker/:userId", async () => {
    const res = await request(app)
      .get("/profile/seeker/seeker_1")
      .set("Authorization", "Bearer tok-seeker-1");

    assert.equal(res.status, 200);
    assert.equal(res.body.success, true);
    assert.equal(res.body.data.user.fullName, "Abebe Kebede");
    assert.equal(res.body.data.profile.userId, "seeker_1");
  });

  it("denies jobSeeker viewing another jobSeeker profile (403)", async () => {
    const res = await request(app)
      .get("/profile/seeker/seeker_1")
      .set("Authorization", "Bearer tok-seeker-2");

    assert.equal(res.status, 403);
    assert.equal(res.body.error.code, "FORBIDDEN");
  });

  it("allows employer with an application from :userId to view { user, profile }", async () => {
    const res = await request(app)
      .get("/profile/seeker/seeker_1")
      .set("Authorization", "Bearer tok-emp-1");

    assert.equal(res.status, 200);
    assert.equal(res.body.success, true);
    assert.equal(res.body.data.user.fullName, "Abebe Kebede");
    assert.deepEqual(res.body.data.profile.skills, ["Dart", "Flutter"]);
  });

  it("denies employer without an application from :userId (403)", async () => {
    const res = await request(app)
      .get("/profile/seeker/seeker_1")
      .set("Authorization", "Bearer tok-emp-2");

    assert.equal(res.status, 403);
    assert.equal(res.body.error.code, "FORBIDDEN");
  });
});

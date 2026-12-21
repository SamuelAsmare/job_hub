const assert = require("node:assert/strict");
const { describe, it } = require("node:test");
const request = require("supertest");

const app = require("../src/app");
const { firestore } = require("../src/config/firebase");

const sampleJobs = [
  {
    id: "job-1",
    title: "Backend Developer",
    companyName: "Tech Company",
    companyLogo: null,
    location: "Addis Ababa",
    description: "Build REST APIs using Node.js.",
    requirements: ["JavaScript", "Node.js"],
    employmentType: "Full-time",
    salary: "30000",
    postedAt: "2026-12-20T10:00:00.000Z",
    deadline: null,
    employerId: "employer-1",
    latitude: 9.03,
    longitude: 38.74,
    status: "open",
  },
  {
    id: "job-2",
    title: "Flutter Developer",
    companyName: "Mobile Solutions",
    companyLogo: null,
    location: "Bole, Addis Ababa",
    description: "Develop mobile applications.",
    requirements: ["Flutter", "Dart"],
    employmentType: "Full-time",
    salary: "25000",
    postedAt: "2026-12-19T10:00:00.000Z",
    deadline: null,
    employerId: "employer-2",
    latitude: 9.04,
    longitude: 38.75,
    status: "open",
  },
  {
    id: "job-3",
    title: "Data Analyst",
    companyName: "Analytics Ltd",
    companyLogo: null,
    location: "Adama",
    description: "Analyze business data.",
    requirements: ["Python", "SQL"],
    employmentType: "Part-time",
    salary: "15000",
    postedAt: "2026-12-18T10:00:00.000Z",
    deadline: null,
    employerId: "employer-3",
    latitude: 8.54,
    longitude: 39.27,
    status: "open",
  },
  {
    id: "job-4",
    title: "Closed Developer Position",
    companyName: "Old Company",
    companyLogo: null,
    location: "Addis Ababa",
    description: "This position is closed.",
    requirements: [],
    employmentType: "Full-time",
    salary: null,
    postedAt: "2026-12-17T10:00:00.000Z",
    deadline: null,
    employerId: "employer-4",
    latitude: 9.03,
    longitude: 38.74,
    status: "closed",
  },
];

function createCollectionMock(jobs) {
  return (collectionName) => {
    assert.equal(collectionName, "jobs");

    return {
      where(field, operator, value) {
        assert.equal(operator, "==");
        this.filters = this.filters || [];
        this.filters.push({ field, value });
        return this;
      },

      orderBy(field, direction) {
        assert.equal(field, "postedAt");
        assert.equal(direction, "desc");
        this.order = { field, direction };
        return this;
      },

      async get() {
        const filters = this.filters || [];

        const matchingJobs = jobs.filter((job) =>
          filters.every(({ field, value }) => job[field] === value),
        );
        matchingJobs.sort((first, second) =>
          second[this.order.field].localeCompare(first[this.order.field]),
        );

        return {
          docs: matchingJobs.map((job) => ({
            id: job.id,
            data: () => {
              const { id, ...data } = job;
              return data;
            },
          })),
        };
      },

      doc(jobId) {
        const job = jobs.find((item) => item.id === jobId);

        return {
          async get() {
            return {
              id: jobId,
              exists: Boolean(job),
              data: () => {
                if (!job) return undefined;
                const { id, ...data } = job;
                return data;
              },
            };
          },
        };
      },
    };
  };
}

function mockFirestore(t, jobs = sampleJobs) {
  t.mock.method(firestore, "collection", createCollectionMock(jobs));
}

describe("Jobs API", () => {
  it("returns only open jobs", async (t) => {
    mockFirestore(t);

    const response = await request(app).get("/jobs");

    assert.equal(response.status, 200);
    assert.equal(response.body.success, true);
    assert.equal(response.body.data.length, 3);
    assert.deepEqual(
      response.body.data.map((job) => job.id),
      ["job-1", "job-2", "job-3"],
    );
  });

  it("filters jobs by search term case-insensitively", async (t) => {
    mockFirestore(t);

    const response = await request(app).get("/jobs?q=BACKEND");

    assert.equal(response.status, 200);
    assert.equal(response.body.data.length, 1);
    assert.equal(response.body.data[0].id, "job-1");
  });

  it("filters jobs by location", async (t) => {
    mockFirestore(t);

    const response = await request(app).get("/jobs?location=addis");

    assert.equal(response.status, 200);
    assert.equal(response.body.data.length, 2);
    assert.deepEqual(response.body.data.map((job) => job.id).sort(), [
      "job-1",
      "job-2",
    ]);
  });

  it("filters jobs by employment type", async (t) => {
    mockFirestore(t);

    const response = await request(app).get("/jobs?employmentType=Part-time");

    assert.equal(response.status, 200);
    assert.equal(response.body.data.length, 1);
    assert.deepEqual(response.body.data.map((job) => job.id).sort(), ["job-3"]);
  });

  it("combines filtering and newest-first ordering", async (t) => {
    mockFirestore(t);

    const response = await request(app).get(
      "/jobs?employmentType=Full-time&location=addis&q=developer",
    );

    assert.equal(response.status, 200);
    assert.deepEqual(
      response.body.data.map((job) => job.id),
      ["job-1", "job-2"],
    );
  });

  it("filters nearby jobs using geographic coordinates and radius", async (t) => {
    mockFirestore(t);

    const response = await request(app).get(
      "/jobs?lat=9.03&lng=38.74&radiusKm=5",
    );

    assert.equal(response.status, 200);
    assert.equal(response.body.data.length, 2);
    assert.deepEqual(response.body.data.map((job) => job.id).sort(), [
      "job-1",
      "job-2",
    ]);
  });

  it("applies pagination and returns total matching jobs", async (t) => {
    mockFirestore(t);

    const response = await request(app).get("/jobs?page=2&limit=1");

    assert.equal(response.status, 200);
    assert.equal(response.body.data.length, 1);
    assert.equal(response.body.meta.page, 2);
    assert.equal(response.body.meta.limit, 1);
    assert.equal(response.body.meta.total, 3);
  });

  it("returns a job by ID", async (t) => {
    mockFirestore(t);

    const response = await request(app).get("/jobs/job-1");

    assert.equal(response.status, 200);
    assert.equal(response.body.success, true);
    assert.equal(response.body.data.id, "job-1");
    assert.equal(response.body.data.title, "Backend Developer");
  });

  it("returns 404 for a missing or closed job", async (t) => {
    mockFirestore(t);

    for (const jobId of ["missing-job", "job-4"]) {
      const response = await request(app).get(`/jobs/${jobId}`);

      assert.equal(response.status, 404);
      assert.equal(response.body.error.code, "NOT_FOUND");
    }
  });

  it("rejects invalid query parameters", async (t) => {
    mockFirestore(t);

    const invalidQueries = [
      "/jobs?lat=100",
      "/jobs?lng=200",
      "/jobs?page=0",
      "/jobs?limit=101",
      "/jobs?lat=9.03",
      "/jobs?radiusKm=5",
      "/jobs?q=backend&q=flutter",
      "/jobs?location=addis&location=adama",
    ];

    for (const query of invalidQueries) {
      const response = await request(app).get(query);

      assert.equal(response.status, 400, query);
      assert.equal(response.body.error.code, "INVALID_QUERY");
    }
  });
});

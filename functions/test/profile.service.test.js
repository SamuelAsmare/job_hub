const test = require("node:test");
const assert = require("node:assert/strict");

const { createProfileService } = require("../src/services/profile.service");

function createFakeFirestore(initialData = null) {
  let storedData = initialData;

  const firestore = {
    collection(name) {
      assert.equal(name, "jobSeekerProfiles");

      return {
        doc(uid) {
          assert.equal(uid, "user-123");

          return {
            async get() {
              return {
                exists: storedData !== null,
                data: () => storedData,
              };
            },

            async set(data, options) {
              storedData = options?.merge ? { ...storedData, ...data } : data;
            },
          };
        },
      };
    },
  };

  return {
    firestore,
    get storedData() {
      return storedData;
    },
  };
}

test("returns an empty profile for a new job seeker", async () => {
  const fake = createFakeFirestore();
  const service = createProfileService({ firestore: fake.firestore });

  const profile = await service.getSeekerProfile("user-123");

  assert.equal(profile.userId, "user-123");
  assert.deepEqual(profile.skills, []);
  assert.deepEqual(profile.education, []);
  assert.deepEqual(profile.experience, []);
  assert.equal(profile.phone, null);
});

test("updates and persists seeker profile fields", async () => {
  const fake = createFakeFirestore();
  const timestamp = new Date("2026-12-21T10:00:00Z");

  const service = createProfileService({
    firestore: fake.firestore,
    timestamp: () => timestamp,
  });

  const profile = await service.updateSeekerProfile("user-123", {
    bio: "Computer Science student",
    skills: ["Flutter", "JavaScript"],
  });

  assert.equal(profile.userId, "user-123");
  assert.equal(profile.bio, "Computer Science student");
  assert.deepEqual(profile.skills, ["Flutter", "JavaScript"]);
  assert.equal(profile.updatedAt, timestamp);
  assert.deepEqual(fake.storedData, profile);
});

test("preserves existing fields during partial updates", async () => {
  const fake = createFakeFirestore({
    userId: "user-123",
    bio: "Existing bio",
    skills: ["Flutter"],
  });

  const service = createProfileService({ firestore: fake.firestore });

  const profile = await service.updateSeekerProfile("user-123", {
    phone: "0912345678",
  });

  assert.equal(profile.bio, "Existing bio");
  assert.deepEqual(profile.skills, ["Flutter"]);
  assert.equal(profile.phone, "0912345678");
});

test("does not persist fields outside the profile schema", async () => {
  const fake = createFakeFirestore();
  const service = createProfileService({ firestore: fake.firestore });

  const profile = await service.updateSeekerProfile("user-123", {
    bio: "Developer",
    role: "employer",
    userId: "another-user",
  });

  assert.equal(profile.userId, "user-123");
  assert.equal(profile.role, undefined);
  assert.equal(fake.storedData.role, undefined);
});

const test = require("node:test");
const assert = require("node:assert/strict");

const { createAuthService } = require("../src/services/auth.service");

function createFakeFirestore({ existingUser = false } = {}) {
  const stored = {};
  let transactionCreated = null;

  const userRef = { id: "firebase-uid-123" };

  const firestore = {
    collection(name) {
      assert.equal(name, "users");

      return {
        doc(uid) {
          assert.equal(uid, "firebase-uid-123");
          return userRef;
        },
      };
    },

    async runTransaction(callback) {
      const transaction = {
        async get() {
          return { exists: existingUser };
        },

        create(ref, data) {
          transactionCreated = { ref, data };
          stored[ref.id] = data;
        },
      };

      return callback(transaction);
    },
  };

  return {
    firestore,
    stored,
    get transactionCreated() {
      return transactionCreated;
    },
  };
}

test("registers a new user with the expected fields", async () => {
  const fake = createFakeFirestore();
  const timestamp = new Date("2026-12-21T10:00:00Z");

  const service = createAuthService({
    firestore: fake.firestore,
    timestamp: () => timestamp,
  });

  const user = await service.registerUser({
    uid: "firebase-uid-123",
    email: "user@example.com",
    fullName: "Example User",
    role: "jobSeeker",
  });

  assert.deepEqual(user, {
    id: "firebase-uid-123",
    fullName: "Example User",
    email: "user@example.com",
    role: "jobSeeker",
    profileImage: null,
    createdAt: timestamp,
    updatedAt: timestamp,
  });

  assert.deepEqual(fake.transactionCreated.data, user);
});

test("rejects registration when the user already exists", async () => {
  const fake = createFakeFirestore({ existingUser: true });
  const service = createAuthService({ firestore: fake.firestore });

  await assert.rejects(
    service.registerUser({
      uid: "firebase-uid-123",
      email: "user@example.com",
      fullName: "Example User",
      role: "employer",
    }),
    (error) => {
      assert.equal(error.status, 409);
      assert.equal(error.code, "CONFLICT");
      return true;
    },
  );

  assert.equal(fake.transactionCreated, null);
});

test("rejects registration without authenticated identity", async () => {
  const fake = createFakeFirestore();
  const service = createAuthService({ firestore: fake.firestore });

  await assert.rejects(
    service.registerUser({
      fullName: "Example User",
      role: "jobSeeker",
    }),
    (error) => error.status === 401,
  );
});

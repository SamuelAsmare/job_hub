const { HttpError } = require("../middleware/error.middleware");

function createAuthService({ firestore, timestamp = () => new Date() }) {
  if (!firestore || typeof firestore.collection !== "function") {
    throw new TypeError("firestore.collection must be a function.");
  }

  async function registerUser({ uid, email, fullName, role }) {
    if (!uid || !email) {
      throw new HttpError(
        401,
        "UNAUTHORIZED",
        "Authenticated user information is missing.",
      );
    }

    const userRef = firestore.collection("users").doc(uid);

    return firestore.runTransaction(async (transaction) => {
      const snapshot = await transaction.get(userRef);

      if (snapshot.exists) {
        throw new HttpError(
          409,
          "CONFLICT",
          "This account has already been registered.",
        );
      }

      const now = timestamp();

      const user = {
        id: uid,
        fullName: fullName.trim(),
        email,
        role,
        profileImage: null,
        createdAt: now,
        updatedAt: now,
      };

      transaction.create(userRef, user);
      return user;
    });
  }

  async function getUser(uid) {
    const snapshot = await firestore.collection("users").doc(uid).get();

    if (!snapshot.exists) {
      return null;
    }

    return snapshot.data();
  }

  return { registerUser, getUser };
}

module.exports = { createAuthService };

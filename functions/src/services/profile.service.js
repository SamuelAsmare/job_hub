const { HttpError } = require("../middleware/error.middleware");

const DEFAULT_PROFILE = {
  phone: null,
  bio: null,
  skills: [],
  education: [],
  experience: [],
  cvUrl: null,
};

function createProfileService({ firestore, timestamp = () => new Date() }) {
  if (!firestore || typeof firestore.collection !== "function") {
    throw new TypeError("firestore.collection must be a function.");
  }

  async function getSeekerProfile(uid) {
    const snapshot = await firestore
      .collection("jobSeekerProfiles")
      .doc(uid)
      .get();

    if (!snapshot.exists) {
      return { userId: uid, ...DEFAULT_PROFILE };
    }

    return snapshot.data();
  }

  async function updateSeekerProfile(uid, updates) {
    const profileRef = firestore.collection("jobSeekerProfiles").doc(uid);

    const allowedFields = [
      "phone",
      "bio",
      "skills",
      "education",
      "experience",
      "cvUrl",
    ];

    const profileUpdates = {};

    for (const field of allowedFields) {
      if (updates[field] !== undefined) {
        profileUpdates[field] = updates[field];
      }
    }

    const snapshot = await profileRef.get();

    const profile = {
      ...(snapshot.exists
        ? snapshot.data()
        : { userId: uid, ...DEFAULT_PROFILE }),
      ...profileUpdates,
      userId: uid,
      updatedAt: timestamp(),
    };

    await profileRef.set(profile, { merge: true });

    return profile;
  }

  async function getSeekerProfileByUserId(requester, targetUserId) {
    if (requester.role === "jobSeeker") {
      if (requester.uid !== targetUserId) {
        throw new HttpError(
          403,
          "FORBIDDEN",
          "You do not have permission to view this profile.",
        );
      }
    } else if (requester.role === "employer") {
      const appSnapshot = await firestore
        .collection("applications")
        .where("applicantId", "==", targetUserId)
        .where("employerId", "==", requester.uid)
        .get();

      if (appSnapshot.empty) {
        throw new HttpError(
          403,
          "FORBIDDEN",
          "You can only view profiles of applicants who applied to your jobs.",
        );
      }
    } else {
      throw new HttpError(
        403,
        "FORBIDDEN",
        "You do not have permission to view this profile.",
      );
    }

    const userSnapshot = await firestore
      .collection("users")
      .doc(targetUserId)
      .get();

    if (!userSnapshot.exists) {
      throw new HttpError(404, "NOT_FOUND", "Job seeker user not found.");
    }

    const profile = await getSeekerProfile(targetUserId);

    return {
      user: userSnapshot.data(),
      profile,
    };
  }

  return { getSeekerProfile, getSeekerProfileByUserId, updateSeekerProfile };
}

module.exports = { createProfileService };

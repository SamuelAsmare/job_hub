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

  async function getSeekerProfileForViewer(viewer, userId) {
    if (viewer.role === "jobSeeker" && viewer.uid === userId) {
      return getSeekerProfileForResponse(userId);
    }

    if (viewer.role !== "employer") {
      throw new HttpError(
        403,
        "FORBIDDEN",
        "You do not have permission to view this profile.",
      );
    }

    const applications = await firestore
      .collection("applications")
      .where("applicantId", "==", userId)
      .get();

    const hasApplication = applications.docs.some((application) => {
      const data = application.data();
      return data.employerId === viewer.uid;
    });

    if (!hasApplication) {
      throw new HttpError(
        403,
        "FORBIDDEN",
        "You do not have an application from this seeker.",
      );
    }

    return getSeekerProfileForResponse(userId);
  }

  async function getSeekerProfileForResponse(userId) {
    const userSnapshot = await firestore.collection("users").doc(userId).get();
    if (!userSnapshot.exists) {
      throw new HttpError(404, "NOT_FOUND", "User not found.");
    }

    const userData = userSnapshot.data();
    const profileSnapshot = await firestore
      .collection("jobSeekerProfiles")
      .doc(userId)
      .get();
    const profile = profileSnapshot.exists
      ? profileSnapshot.data()
      : { userId, ...DEFAULT_PROFILE };

    return {
      user: {
        id: userData.id || userId,
        fullName: userData.fullName,
        email: userData.email,
        role: userData.role,
        profileImage: userData.profileImage ?? null,
      },
      profile,
    };
  }

  return { getSeekerProfile, updateSeekerProfile, getSeekerProfileForViewer };
}

module.exports = { createProfileService };

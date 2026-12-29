const { firestore } = require("../config/firebase");
const { HttpError } = require("../middleware/error.middleware");

const JOBS_COLLECTION = "jobs";

function normalizeJob(document) {
  const data = document.data();

  return {
    id: document.id,
    title: data.title,
    companyName: data.companyName,
    companyLogo: data.companyLogo ?? null,
    location: data.location,
    description: data.description,
    requirements: Array.isArray(data.requirements) ? data.requirements : [],
    experienceLevel: data.experienceLevel || 'Entry-level',
    workMode: data.workMode || 'On-site',
    skills: Array.isArray(data.skills) ? data.skills : [],
    employmentType: data.employmentType,
    salary: data.salary ?? null,
    postedAt: data.postedAt?.toDate
      ? data.postedAt.toDate().toISOString()
      : data.postedAt,
    deadline: data.deadline?.toDate
      ? data.deadline.toDate().toISOString()
      : (data.deadline ?? null),
    employerId: data.employerId,
    latitude: data.latitude ?? null,
    longitude: data.longitude ?? null,
  };
}

function calculateDistanceKm(lat1, lon1, lat2, lon2) {
  const toRadians = (degrees) => (degrees * Math.PI) / 180;
  const earthRadiusKm = 6371;

  const latitudeDifference = toRadians(lat2 - lat1);
  const longitudeDifference = toRadians(lon2 - lon1);

  const rawA =
    Math.sin(latitudeDifference / 2) ** 2 +
    Math.cos(toRadians(lat1)) *
      Math.cos(toRadians(lat2)) *
      Math.sin(longitudeDifference / 2) ** 2;
  const a = Math.min(1, Math.max(0, rawA));

  return 2 * earthRadiusKm * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

async function getJobs(filters = {}) {
  let query = firestore
    .collection(JOBS_COLLECTION)
    .where("status", "==", "open")
    .orderBy("postedAt", "desc");

  if (filters.employmentType) {
    query = query.where("employmentType", "==", filters.employmentType);
  }

  const snapshot = await query.get();

  let jobs = snapshot.docs.map(normalizeJob);

  if (filters.q) {
    const searchTerm = filters.q.toLowerCase();

    jobs = jobs.filter((job) =>
      [job.title, job.companyName, job.description].some((value) =>
        value?.toLowerCase().includes(searchTerm),
      ),
    );
  }

  if (filters.location) {
    const location = filters.location.toLowerCase();

    jobs = jobs.filter((job) => job.location?.toLowerCase().includes(location));
  }

  if (filters.lat !== undefined && filters.lng !== undefined) {
    jobs = jobs.filter((job) => {
      if (
        typeof job.latitude !== "number" ||
        typeof job.longitude !== "number"
      ) {
        return false;
      }

      if (filters.radiusKm === undefined) {
        return true;
      }

      const distance = calculateDistanceKm(
        filters.lat,
        filters.lng,
        job.latitude,
        job.longitude,
      );

      return distance <= filters.radiusKm;
    });
  }

  const total = jobs.length;
  const page = filters.page ?? 1;
  const limit = filters.limit ?? 20;
  const startIndex = (page - 1) * limit;

  return {
    jobs: jobs.slice(startIndex, startIndex + limit),
    meta: {
      page,
      limit,
      total,
    },
  };
}

async function getJobById(jobId) {
  const document = await firestore.collection(JOBS_COLLECTION).doc(jobId).get();

  if (!document.exists || document.data().status !== "open") {
    throw new HttpError(404, "NOT_FOUND", "The requested job was not found.");
  }

  return normalizeJob(document);
}

module.exports = {
  getJobs,
  getJobById,
  calculateDistanceKm,
  normalizeJob,
};

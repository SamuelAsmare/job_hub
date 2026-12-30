const { auth, firestore } = require('../config/firebase');
const { sendError } = require('../utils/response');

function unauthorized(res) {
  return sendError(res, 401, 'UNAUTHORIZED', 'Authentication is required.');
}

function createAuthMiddleware({ tokenVerifier, userStore }) {
  if (!tokenVerifier || typeof tokenVerifier.verifyIdToken !== 'function') {
    throw new TypeError('tokenVerifier.verifyIdToken must be a function.');
  }
  if (!userStore || typeof userStore.collection !== 'function') {
    throw new TypeError('userStore.collection must be a function.');
  }

  return async function authenticate(req, res, next) {
    const authorization = req.get('authorization');
    const match =
      typeof authorization === 'string' &&
      authorization.match(/^Bearer\s+([^\s]+)$/i);

    if (!match) {
      if (process.env.NODE_ENV !== 'production') {
        console.warn(`[auth] Missing bearer token for ${req.method} ${req.path}`);
      }
      return unauthorized(res);
    }

    let decodedToken;
    try {
      decodedToken = await tokenVerifier.verifyIdToken(match[1]);
    } catch (error) {
      if (process.env.NODE_ENV !== 'production') {
        console.warn(
          `[auth] Firebase token verification failed (${error?.code || error?.name || 'unknown'}): ${error?.message || 'unknown error'}; auth emulator=${process.env.FIREBASE_AUTH_EMULATOR_HOST || 'unset'}; token segments=${match[1].split('.').length}`,
        );
      }
      return unauthorized(res);
    }

    if (!decodedToken || typeof decodedToken.uid !== 'string' || !decodedToken.uid) {
      return unauthorized(res);
    }

    try {
      const userSnapshot = await userStore
        .collection('users')
        .doc(decodedToken.uid)
        .get();
      const userData = userSnapshot.exists ? userSnapshot.data() : null;

      req.user = {
        uid: decodedToken.uid,
        email: decodedToken.email ?? null,
        role: userData?.role ?? null,
      };
      return next();
    } catch (error) {
      return next(error);
    }
  };
}

function requireRole(...allowedRoles) {
  return function checkRole(req, res, next) {
    if (!req.user || req.user.role == null || !allowedRoles.includes(req.user.role)) {
      return sendError(
        res,
        403,
        'FORBIDDEN',
        'You do not have permission to access this resource.',
      );
    }

    return next();
  };
}

const authMiddleware = createAuthMiddleware({
  tokenVerifier: auth,
  userStore: firestore,
});

module.exports = {
  authMiddleware,
  createAuthMiddleware,
  requireRole,
};

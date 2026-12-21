const { auth, db } = require('../config/firebase');
const { AppError } = require('./error.middleware');

async function authenticate(req, res, next) {
  try {
    const authHeader = req.headers.authorization || '';
    if (!authHeader.startsWith('Bearer ')) {
      return next(
        new AppError(401, 'UNAUTHORIZED', 'Missing or invalid Authorization header.'),
      );
    }

    const token = authHeader.slice('Bearer '.length).trim();
    if (!token) {
      return next(new AppError(401, 'UNAUTHORIZED', 'Missing Bearer token.'));
    }

    let decoded;
    try {
      decoded = await auth.verifyIdToken(token);
    } catch (_err) {
      return next(
        new AppError(401, 'UNAUTHORIZED', 'Invalid or expired Firebase ID token.'),
      );
    }

    const userDoc = await db.collection('users').doc(decoded.uid).get();
    const role = userDoc.exists ? (userDoc.data().role ?? null) : null;

    req.user = {
      uid: decoded.uid,
      email: decoded.email || null,
      role,
    };

    return next();
  } catch (err) {
    return next(err);
  }
}

function requireRole(...allowedRoles) {
  return (req, res, next) => {
    if (!req.user) {
      return next(new AppError(401, 'UNAUTHORIZED', 'Authentication required.'));
    }
    if (!req.user.role || !allowedRoles.includes(req.user.role)) {
      return next(
        new AppError(
          403,
          'FORBIDDEN',
          `Access denied. Required role: ${allowedRoles.join(' or ')}.`,
        ),
      );
    }
    return next();
  };
}

module.exports = {
  authenticate,
  requireRole,
};

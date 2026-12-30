const { HttpError } = require('../middleware/error.middleware');

function createSupabaseStorageService({
  fetchImpl = fetch,
  supabaseUrl = process.env.SUPABASE_URL,
  secretKey = process.env.SUPABASE_SECRET_KEY,
  bucket = process.env.SUPABASE_CV_BUCKET || 'cvs',
} = {}) {
  function requireConfig() {
    if (!supabaseUrl || !secretKey) {
      throw new HttpError(
        503,
        'STORAGE_NOT_CONFIGURED',
        'CV storage is temporarily unavailable. Please try again later.',
      );
    }
    return {
      baseUrl: supabaseUrl.replace(/\/+$/, ''),
      key: secretKey,
    };
  }

  function encodeObjectPath(objectPath) {
    return objectPath
      .split('/')
      .map((segment) => encodeURIComponent(segment))
      .join('/');
  }

  async function uploadObject({ objectPath, bytes, contentType }) {
    const { baseUrl, key } = requireConfig();
    const encodedPath = encodeObjectPath(objectPath);

    let response;
    try {
      response = await fetchImpl(
        `${baseUrl}/storage/v1/object/${encodeURIComponent(bucket)}/${encodedPath}`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${key}`,
            apikey: key,
            'Content-Type': contentType,
            'x-upsert': 'false',
          },
          body: bytes,
        },
      );
    } catch {
      throw new HttpError(
        502,
        'CV_UPLOAD_FAILED',
        'Could not upload CV right now. Please try again.',
      );
    }

    if (!response.ok) {
      throw new HttpError(
        502,
        'CV_UPLOAD_FAILED',
        'Could not upload CV right now. Please try again.',
      );
    }

    return { objectPath };
  }

  async function createSignedUrl({ objectPath, expiresIn = 60 }) {
    const { baseUrl, key } = requireConfig();
    const encodedPath = encodeObjectPath(objectPath);

    let response;
    try {
      response = await fetchImpl(
        `${baseUrl}/storage/v1/object/sign/${encodeURIComponent(bucket)}/${encodedPath}`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${key}`,
            apikey: key,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({ expiresIn }),
        },
      );
    } catch {
      throw new HttpError(
        502,
        'CV_DOWNLOAD_FAILED',
        'Could not load CV right now. Please try again.',
      );
    }

    if (response.status === 404) {
      throw new HttpError(
        404,
        'CV_UNAVAILABLE',
        'CV unavailable, please upload again',
      );
    }

    let body = null;
    try {
      body = await response.json();
    } catch {
      body = null;
    }

    if (!response.ok) {
      const msg = String(body?.message || body?.error || '').toLowerCase();
      if (response.status === 400 && msg.includes('not found')) {
        throw new HttpError(
          404,
          'CV_UNAVAILABLE',
          'CV unavailable, please upload again',
        );
      }
      throw new HttpError(
        502,
        'CV_DOWNLOAD_FAILED',
        'Could not load CV right now. Please try again.',
      );
    }

    const rawSigned = body?.signedURL || body?.signedUrl;
    if (typeof rawSigned !== 'string' || !rawSigned) {
      throw new HttpError(
        502,
        'CV_DOWNLOAD_FAILED',
        'Could not load CV right now. Please try again.',
      );
    }

    let signedUrl;
    if (rawSigned.startsWith('http://') || rawSigned.startsWith('https://')) {
      signedUrl = rawSigned;
    } else if (rawSigned.startsWith('/storage/v1/')) {
      signedUrl = `${baseUrl}${rawSigned}`;
    } else if (rawSigned.startsWith('/')) {
      signedUrl = `${baseUrl}/storage/v1${rawSigned}`;
    } else {
      signedUrl = `${baseUrl}/storage/v1/${rawSigned}`;
    }

    return { signedUrl, expiresIn };
  }

  return {
    uploadObject,
    createSignedUrl,
  };
}

module.exports = { createSupabaseStorageService };

const PROFILE_PATH = '/api/profile';
const MAX_BODY_BYTES = 4096;
const MAX_REVISION = Number.MAX_SAFE_INTEGER;
const TOO_LARGE = Symbol('request body too large');
const APP_IDS = new Set(['classroom', 'deck-tutor', 'omfs', 'clinical', 'ortho', 'residency']);
const PROFILE_FIELDS = new Set(['email', 'name', 'apps', 'revision']);

// The Sites dispatch layer supplies these headers. Do not run this identity
// implementation on a direct public Worker URL or in the portable build.
function identity(headers) {
  const id = headers.get('oai-authenticated-user-id');
  const email = headers.get('oai-authenticated-user-email');
  if (!id || !email) return null;

  const encodedName = headers.get('oai-authenticated-user-full-name');
  let name = email;
  if (encodedName && headers.get('oai-authenticated-user-full-name-encoding') === 'percent-encoded-utf-8') {
    try {
      name = decodeURIComponent(encodedName) || email;
    } catch {
      // A malformed optional field does not affect authentication.
    }
  }
  return {id, user: {email, name}};
}

function json(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'private, no-store',
      'Cross-Origin-Resource-Policy': 'same-origin',
      'X-Content-Type-Options': 'nosniff',
      ...extraHeaders,
    },
  });
}

async function readJson(request) {
  if (Number(request.headers.get('Content-Length')) > MAX_BODY_BYTES) throw TOO_LARGE;
  let count = 0;
  const limited = request.body?.pipeThrough(new TransformStream({
    transform(chunk, controller) {
      count += chunk.byteLength;
      if (count > MAX_BODY_BYTES) throw TOO_LARGE;
      controller.enqueue(chunk);
    },
  }));
  return new Response(limited).json();
}

function parseProfile(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) return null;
  if (Object.keys(input).some(key => !PROFILE_FIELDS.has(key))) return null;
  const {name: supplied = '', apps, revision} = input;
  if (typeof supplied !== 'string') return null;
  const name = supplied.trim().normalize('NFC');
  if ([...name].length > 60 || /[\p{Cc}\p{Cs}]/u.test(name)) return null;
  if (!Array.isArray(apps) || apps.length > APP_IDS.size || !apps.every(app => APP_IDS.has(app))) return null;
  if (new Set(apps).size !== apps.length) return null;
  if (!Number.isSafeInteger(revision) || revision < 0 || revision >= MAX_REVISION) return null;
  return {name, apps, revision};
}

function profile(row) {
  if (!row) return {name: '', apps: [], revision: 0};
  return {name: row.name, apps: JSON.parse(row.apps_json), revision: row.revision};
}

function load(db, id) {
  return db.prepare(
    'SELECT name, apps_json, revision FROM account_profiles WHERE user_id = ?',
  ).bind(id).first();
}

function save(db, id, values) {
  const apps = JSON.stringify(values.apps);
  if (values.revision === 0) {
    return db.prepare(
      `INSERT INTO account_profiles (user_id, name, apps_json, revision) VALUES (?, ?, ?, 1)
       ON CONFLICT (user_id) DO NOTHING
       RETURNING name, apps_json, revision`,
    ).bind(id, values.name, apps).first();
  }
  // The revision comparison and increment are part of the same statement.
  return db.prepare(
    `UPDATE account_profiles SET name = ?, apps_json = ?, revision = revision + 1
     WHERE user_id = ? AND revision = ?
     RETURNING name, apps_json, revision`,
  ).bind(values.name, apps, id, values.revision).first();
}

async function accountApi(request, env, origin) {
  if (request.method !== 'GET' && request.method !== 'PUT') {
    return json({error: 'method_not_allowed'}, 405, {Allow: 'GET, PUT'});
  }

  const account = identity(request.headers);
  if (!account) {
    return request.method === 'GET' ? json({user: null}) : json({error: 'sign_in_required'}, 401);
  }
  const {id, user} = account;
  if (request.method === 'GET') {
    return json({user, profile: profile(await load(env.DB, id))});
  }

  if (request.headers.get('Origin') !== origin) return json({error: 'origin_not_allowed'}, 403);
  const type = request.headers.get('Content-Type')?.split(';', 1)[0].trim().toLowerCase();
  if (type !== 'application/json') return json({error: 'unsupported_media_type'}, 415);

  let input;
  try {
    input = await readJson(request);
  } catch (error) {
    return error === TOO_LARGE ? json({error: 'payload_too_large'}, 413) : json({error: 'invalid_json'}, 400);
  }
  // The body email ties the draft to the browser session that loaded it.
  // Ownership and every database lookup still use the injected immutable ID.
  if (input?.email !== user.email) return json({error: 'account_changed'}, 403);
  const values = parseProfile(input);
  if (!values) return json({error: 'invalid_profile'}, 400);

  const saved = await save(env.DB, id, values);
  if (!saved) {
    return json({error: 'revision_conflict', user, profile: profile(await load(env.DB, id))}, 409);
  }
  return json({user, profile: profile(saved)});
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === PROFILE_PATH) {
      try {
        return await accountApi(request, env, url.origin);
      } catch {
        // Binding/database failures must not expose account fields or SQL.
        return json({error: 'profile_unavailable'}, 503);
      }
    }
    if (url.pathname === '/api' || url.pathname.startsWith('/api/')) {
      return json({error: 'not_found'}, 404);
    }
    return env.ASSETS.fetch(request);
  },
};

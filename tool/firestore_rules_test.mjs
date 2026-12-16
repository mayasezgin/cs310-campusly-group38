// Checks firestore.rules on the local Firestore emulator.
//
// Run from the repository root (needs the Firebase CLI, Node.js 18 or newer
// and Java):
//
//   firebase emulators:exec --only firestore --project demo-campusly \
//     "node tool/firestore_rules_test.mjs"
//
// The "demo-" project only exists in the emulator, so nothing reaches the
// real Firebase project. The script uses unsigned ID tokens, which only the
// emulator accepts, and the same write shapes as the app's
// FirestoreEventRepository. It exits with code 1 if any check fails.
const PROJECT = 'demo-campusly';
const HOST = process.env.FIRESTORE_EMULATOR_HOST;
if (!HOST) {
  console.error(
    'FIRESTORE_EMULATOR_HOST is not set. Start this script with:\n' +
      '  firebase emulators:exec --only firestore --project demo-campusly ' +
      '"node tool/firestore_rules_test.mjs"',
  );
  process.exit(1);
}
const ROOT = `projects/${PROJECT}/databases/(default)/documents`;
const BASE = `http://${HOST}/v1/${ROOT}`;
const CREATED = { timestampValue: '2026-12-01T10:00:00Z' };

const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
function token(uid, { verified, provider = 'password' } = {}) {
  const now = Math.floor(Date.now() / 1000);
  const payload = {
    iss: `https://securetoken.google.com/${PROJECT}`, aud: PROJECT,
    iat: now, exp: now + 3600, auth_time: now, sub: uid, user_id: uid,
    email: `${uid}@university.edu`,
    firebase: { sign_in_provider: provider, identities: {} },
  };
  if (verified !== undefined) payload.email_verified = verified;
  return `${b64({ alg: 'none', typ: 'JWT' })}.${b64(payload)}.`;
}

const users = {
  verifiedA: token('club-a', { verified: true }),
  unverifiedB: token('club-b', { verified: false }),
  verifiedC: token('club-c', { verified: true }),
  noClaimD: token('club-d'),
  anonymous: token('anon-1', { verified: true, provider: 'anonymous' }),
  guest: null,
};

function eventFields(ownerId, extra = {}) {
  return {
    title: { stringValue: 'Chess Night' },
    description: { stringValue: 'Open games for every level.' },
    startAt: { timestampValue: '2030-03-10T16:00:00Z' },
    endAt: { timestampValue: '2030-03-10T18:00:00Z' },
    location: { stringValue: 'FENS G032' },
    category: { stringValue: 'clubs' },
    organizerName: { stringValue: 'Chess Club' },
    ownerId: { stringValue: ownerId },
    imagePathOrUrl: { nullValue: null },
    ...extra,
  };
}

// Like doc.set({... createdAt/updatedAt: serverTimestamp()}).
const createWrite = (id, fields) => ({
  update: { name: `${ROOT}/events/${id}`, fields },
  updateTransforms: [
    { fieldPath: 'createdAt', setToServerValue: 'REQUEST_TIME' },
    { fieldPath: 'updatedAt', setToServerValue: 'REQUEST_TIME' },
  ],
});
// Like doc.update(data) without ownerId and createdAt.
const updateWrite = (id, fields) => {
  const { ownerId, ...rest } = fields;
  return {
    update: { name: `${ROOT}/events/${id}`, fields: rest },
    updateMask: { fieldPaths: Object.keys(rest) },
    currentDocument: { exists: true },
    updateTransforms: [{ fieldPath: 'updatedAt', setToServerValue: 'REQUEST_TIME' }],
  };
};
const deleteWrite = (path) => ({ delete: `${ROOT}/${path}` });

async function request(method, url, auth, body) {
  const res = await fetch(url, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(auth ? { Authorization: `Bearer ${auth}` } : {}),
    },
    body: body && JSON.stringify(body),
  });
  return res.status;
}
const commit = (auth, writes) => request('POST', `${BASE}:commit`, auth, { writes });
const read = (auth, path) => request('GET', `${BASE}/${path}`, auth);

async function reset() {
  await request('DELETE', `http://${HOST}/emulator/v1/${ROOT}`);
  // "owner" bypasses the rules, like the Firebase Console.
  const seed = (name, fields) => ({ update: { name: `${ROOT}/${name}`, fields } });
  const status = await commit('owner', [
    seed('events/a-event', { ...eventFields('club-a'), createdAt: CREATED, updatedAt: CREATED }),
    seed('events/b-event', { ...eventFields('club-b'), createdAt: CREATED, updatedAt: CREATED }),
    seed('menus/2026-12-16', { lunch: { arrayValue: {} } }),
  ]);
  if (status !== 200) throw new Error(`Seeding failed: ${status}`);
}

const ALLOW = 200, DENY = 403;
const cases = [
  ['Guest reads an event', ALLOW, () => read(users.guest, 'events/a-event')],
  ['Guest lists events', ALLOW, () => read(users.guest, 'events')],
  ['Guest reads a menu', ALLOW, () => read(users.guest, 'menus/2026-12-16')],
  ['Unverified club reads events', ALLOW, () => read(users.unverifiedB, 'events')],

  ['Verified club creates its own event', ALLOW,
    () => commit(users.verifiedA, [createWrite('new-a', eventFields('club-a'))])],
  ['Verified club edits its own event', ALLOW,
    () => commit(users.verifiedA, [updateWrite('a-event', eventFields('club-a', { title: { stringValue: 'Chess Finals' } }))])],
  ['Verified club deletes its own event', ALLOW,
    () => commit(users.verifiedA, [deleteWrite('events/a-event')])],

  ['Unverified club creates an event', DENY,
    () => commit(users.unverifiedB, [createWrite('new-b', eventFields('club-b'))])],
  ['Unverified club edits its own event', DENY,
    () => commit(users.unverifiedB, [updateWrite('b-event', eventFields('club-b', { title: { stringValue: 'Edited' } }))])],
  ['Unverified club deletes its own event', DENY,
    () => commit(users.unverifiedB, [deleteWrite('events/b-event')])],
  ['Club without an email_verified claim creates an event', DENY,
    () => commit(users.noClaimD, [createWrite('new-d', eventFields('club-d'))])],

  ["Verified club edits another club's event", DENY,
    () => commit(users.verifiedC, [updateWrite('a-event', eventFields('club-a', { title: { stringValue: 'Hijacked' } }))])],
  ["Verified club deletes another club's event", DENY,
    () => commit(users.verifiedC, [deleteWrite('events/a-event')])],
  ['Verified club creates an event owned by another club', DENY,
    () => commit(users.verifiedC, [createWrite('new-c', eventFields('club-a'))])],
  ['Verified club transfers its event to another club', DENY,
    () => commit(users.verifiedA, [{
      update: { name: `${ROOT}/events/a-event`, fields: { ownerId: { stringValue: 'club-c' } } },
      updateMask: { fieldPaths: ['ownerId'] },
      updateTransforms: [{ fieldPath: 'updatedAt', setToServerValue: 'REQUEST_TIME' }],
    }])],

  ['Verified club creates an event with an unknown category', DENY,
    () => commit(users.verifiedA, [createWrite('bad-1', eventFields('club-a', { category: { stringValue: 'party' } }))])],
  ['Verified club creates an event without a description', DENY,
    () => { const { description, ...f } = eventFields('club-a'); return commit(users.verifiedA, [createWrite('bad-2', f)]); }],
  ['Verified club creates an event that ends before it starts', DENY,
    () => commit(users.verifiedA, [createWrite('bad-3', eventFields('club-a', { endAt: { timestampValue: '2030-03-10T15:00:00Z' } }))])],
  ['Verified club sets its own createdAt instead of the server', DENY,
    () => commit(users.verifiedA, [{
      update: { name: `${ROOT}/events/bad-4`, fields: { ...eventFields('club-a'), createdAt: CREATED, updatedAt: CREATED } },
    }])],

  ['Anonymous user with a verified claim creates an event', DENY,
    () => commit(users.anonymous, [createWrite('anon', eventFields('anon-1'))])],
  ['Guest creates an event', DENY,
    () => commit(users.guest, [createWrite('guest', eventFields('club-a'))])],
  ['Verified club writes a menu', DENY,
    () => commit(users.verifiedA, [{ update: { name: `${ROOT}/menus/2026-12-17`, fields: { lunch: { arrayValue: {} } } } }])],
  ['Verified club deletes a menu', DENY,
    () => commit(users.verifiedA, [deleteWrite('menus/2026-12-16')])],
  ['Verified club writes another collection', DENY,
    () => commit(users.verifiedA, [{ update: { name: `${ROOT}/clubs/club-a`, fields: { name: { stringValue: 'A' } } } }])],
];

let failures = 0;
for (const [name, expected, run] of cases) {
  await reset();
  const status = await run();
  const ok = status === expected;
  if (!ok) failures++;
  const outcome = status === 200 ? 'allowed' : status === 403 ? 'denied' : `HTTP ${status}`;
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}: ${outcome} (expected ${expected === ALLOW ? 'allowed' : 'denied'})`);
}
console.log(`\n${cases.length - failures}/${cases.length} rules checks passed`);
process.exit(failures ? 1 : 0);

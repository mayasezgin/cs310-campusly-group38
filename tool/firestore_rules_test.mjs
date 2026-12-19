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
// emulator accepts, and the same write shapes as the app's Firestore
// repositories (lib/repositories/firestore_*_repository.dart). It exits with
// code 1 if any check fails.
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

// club-a to club-e have a club profile in users/{uid}.
const users = {
  verifiedA: token('club-a', { verified: true }),
  unverifiedB: token('club-b', { verified: false }),
  verifiedC: token('club-c', { verified: true }),
  noClaimD: token('club-d'),
  anonymous: token('anon-1', { verified: true, provider: 'anonymous' }),
  guest: null,
  // Accounts with a profile in users/{uid}.
  clubE: token('club-e', { verified: true }),
  studentA: token('student-a', { verified: true }),
  studentB: token('student-b', { verified: true }),
  studentC: token('student-c', { verified: true }),
  studentD: token('student-d', { verified: true }),
  unverifiedStudent: token('student-u', { verified: false }),
  // Signed up a moment ago: no profile yet, email not verified.
  newUser: token('new-user', { verified: false }),
  // A verified club that signed up before profiles existed: no profile.
  legacyClub: token('legacy-l', { verified: true }),
};

const str = (value) => ({ stringValue: value });
const int = (value) => ({ integerValue: String(value) });
const list = (...values) => ({ arrayValue: values.length ? { values } : {} });
const NULL = { nullValue: null };
const POSTER = 'https://images.example.com/posters/chess-night.png?w=1200';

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

// lib/models/user_profile.dart
const profileFields = (uid, name, role, extra = {}) =>
  ({ uid: str(uid), name: str(name), role: str(role), ...extra });

const NAMES = {
  'club-a': 'Chess Club',
  'club-b': 'Photo Club',
  'club-c': 'Drama Club',
  'club-d': 'Music Club',
  'club-e': 'Robotics Club',
  'student-a': 'Ada Yilmaz',
  'student-b': 'Berk Demir',
  'student-c': 'Cem Kaya',
  'student-d': 'Deniz Acar',
  'student-u': 'Umut Arslan',
};

// lib/models/showcase.dart
function showcaseFields(authorId, extra = {}) {
  return {
    title: str('Campus Navigation App'),
    description: str('A Flutter app that finds the shortest route between buildings.'),
    tags: list(str('Flutter'), str('Maps')),
    projectUrl: str('https://github.com/example/campus-nav'),
    imageUrl: NULL,
    authorId: str(authorId),
    authorName: str(NAMES[authorId] ?? 'Someone'),
    ...extra,
  };
}

// lib/models/collaboration.dart
function collaborationFields(ownerId, extra = {}) {
  return {
    title: str('Study Buddy Matcher'),
    description: str('Looking for teammates to build a study partner app.'),
    skills: list(str('Flutter'), str('UI design')),
    maxCollaborators: int(2),
    collaboratorIds: list(),
    status: str('open'),
    ownerId: str(ownerId),
    ownerName: str(NAMES[ownerId] ?? 'Someone'),
    ...extra,
  };
}

// lib/models/collaboration_request.dart
function requestFields(collaborationId, requesterId, extra = {}) {
  return {
    collaborationId: str(collaborationId),
    collaborationTitle: str('Study Buddy Matcher'),
    ownerId: str('student-a'),
    requesterId: str(requesterId),
    requesterName: str(NAMES[requesterId] ?? 'Someone'),
    message: str('I have built two Flutter apps before.'),
    status: str('pending'),
    ...extra,
  };
}

const SERVER_TIME = (fieldPath) => ({ fieldPath, setToServerValue: 'REQUEST_TIME' });

// Like doc.set({... createdAt/updatedAt: serverTimestamp()}).
const createAt = (path, fields) => ({
  update: { name: `${ROOT}/${path}`, fields },
  updateTransforms: [SERVER_TIME('createdAt'), SERVER_TIME('updatedAt')],
});
const createWrite = (id, fields) => createAt(`events/${id}`, fields);
// Like doc.update(data) with updatedAt: serverTimestamp().
const updateAt = (path, fields, extraTransforms = []) => ({
  update: { name: `${ROOT}/${path}`, fields },
  updateMask: { fieldPaths: Object.keys(fields) },
  currentDocument: { exists: true },
  updateTransforms: [...extraTransforms, SERVER_TIME('updatedAt')],
});
// Like doc.update(data) without ownerId and createdAt.
const updateWrite = (id, fields) => {
  const { ownerId, ...rest } = fields;
  return updateAt(`events/${id}`, rest);
};
// Like FirestoreShowcaseRepository.updateShowcase (no author or createdAt).
const updateShowcaseWrite = (id, fields) => {
  const { authorId, authorName, ...rest } = fields;
  return updateAt(`showcases/${id}`, rest);
};
// Like FirestoreCollaborationRepository.updateCollaboration.
const updateCollaborationWrite = (id, fields) => {
  const { ownerId, ownerName, collaboratorIds, ...rest } = fields;
  return updateAt(`collaborations/${id}`, rest);
};
// Like transaction.set(ref, profile.toMap()) in createProfile.
const setWrite = (path, fields) => ({ update: { name: `${ROOT}/${path}`, fields } });
const deleteWrite = (path) => ({ delete: `${ROOT}/${path}` });

// Like FirestoreCollaborationRepository.acceptRequest: the request becomes
// accepted and the requester joins, in one transaction.
const answerWrite = (requestId, status) =>
  updateAt(`collaborationRequests/${requestId}`, { status: str(status) });
const addCollaboratorWrite = (collaborationId, uid) =>
  updateAt(`collaborations/${collaborationId}`, {}, [
    { fieldPath: 'collaboratorIds', appendMissingElements: { values: [str(uid)] } },
  ]);
const acceptWrites = (collaborationId, requesterId) => [
  answerWrite(`${collaborationId}_${requesterId}`, 'accepted'),
  addCollaboratorWrite(collaborationId, requesterId),
];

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
// A collection query with equality filters, newest first like the app.
const query = (auth, collectionId, filters, orderBy = 'createdAt') => {
  const fieldFilters = Object.entries(filters).map(([fieldPath, value]) => ({
    fieldFilter: { field: { fieldPath }, op: 'EQUAL', value: str(value) },
  }));
  const where = fieldFilters.length === 0 ? undefined
    : fieldFilters.length === 1 ? fieldFilters[0]
    : { compositeFilter: { op: 'AND', filters: fieldFilters } };
  return request('POST', `${BASE}:runQuery`, auth, {
    structuredQuery: {
      from: [{ collectionId }],
      ...(where ? { where } : {}),
      orderBy: [{ field: { fieldPath: orderBy }, direction: 'DESCENDING' }],
    },
  });
};

async function reset() {
  await request('DELETE', `http://${HOST}/emulator/v1/${ROOT}`);
  // "owner" bypasses the rules, like the Firebase Console.
  const seed = (name, fields) => ({ update: { name: `${ROOT}/${name}`, fields } });
  const stamped = (fields) => ({ ...fields, createdAt: CREATED, updatedAt: CREATED });
  const status = await commit('owner', [
    seed('events/a-event', stamped(eventFields('club-a'))),
    seed('events/b-event', stamped(eventFields('club-b'))),
    seed('events/e-event', stamped(eventFields('club-e'))),
    seed('events/l-event', stamped(eventFields('legacy-l'))),
    // An event with a poster.
    seed('events/poster-event', stamped(eventFields('club-a', { imageUrl: str(POSTER) }))),
    // Owned by a student: a legacy club that later picked the student role.
    seed('events/s-event', stamped(eventFields('student-a'))),
    seed('menus/2026-12-16', { lunch: { arrayValue: {} } }),

    ...['club-a', 'club-b', 'club-c', 'club-d', 'club-e'].map(
      (uid) => seed(`users/${uid}`, profileFields(uid, NAMES[uid], 'club')),
    ),
    seed('users/student-a', profileFields('student-a', NAMES['student-a'], 'student')),
    seed('users/student-b', profileFields('student-b', NAMES['student-b'], 'student')),
    seed('users/student-c', profileFields('student-c', NAMES['student-c'], 'student')),
    seed('users/student-d', profileFields('student-d', NAMES['student-d'], 'student')),
    seed('users/student-u', profileFields('student-u', NAMES['student-u'], 'student')),

    seed('showcases/a-show', stamped(showcaseFields('student-a'))),

    // Open, 2 spots, none taken.
    seed('collaborations/a-collab', stamped(collaborationFields('student-a'))),
    // Open but full: its only spot is taken by student-c.
    seed('collaborations/a-full', stamped(collaborationFields('student-a', {
      maxCollaborators: int(1), collaboratorIds: list(str('student-c')),
    }))),
    seed('collaborations/a-closed', stamped(collaborationFields('student-a', { status: str('closed') }))),

    seed('collaborationRequests/a-collab_student-b', stamped(requestFields('a-collab', 'student-b'))),
    seed('collaborationRequests/a-collab_student-c', stamped(requestFields('a-collab', 'student-c', { status: str('declined') }))),
    seed('collaborationRequests/a-full_student-b', stamped(requestFields('a-full', 'student-b'))),
  ]);
  if (status !== 200) throw new Error(`Seeding failed: ${status}`);
}

// A read of a missing document that the rules allow returns 404.
const ALLOW = 200, DENY = 403, MISSING = 404;
const cases = [
  // Events and menus ---------------------------------------------------------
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

  // Event posters (imageUrl) ------------------------------------------------
  // eventFields() has no imageUrl, like every event written before posters.
  ['Verified club creates an event without an imageUrl field', ALLOW,
    () => commit(users.verifiedA, [createWrite('img-1', eventFields('club-a'))])],
  ['Verified club creates an event with a null imageUrl', ALLOW,
    () => commit(users.verifiedA, [createWrite('img-2', eventFields('club-a', { imageUrl: NULL }))])],
  ['Verified club creates an event with an https poster', ALLOW,
    () => commit(users.verifiedA, [createWrite('img-3', eventFields('club-a', { imageUrl: str(POSTER) }))])],
  ['Verified club adds a poster to an event that had none', ALLOW,
    () => commit(users.verifiedA, [updateWrite('a-event', eventFields('club-a', { imageUrl: str(POSTER) }))])],
  ['Verified club replaces the poster of its event', ALLOW,
    () => commit(users.verifiedA, [updateWrite('poster-event', eventFields('club-a', { imageUrl: str('https://cdn.example.org/new.jpg') }))])],
  ['Verified club removes the poster of its event', ALLOW,
    () => commit(users.verifiedA, [updateWrite('poster-event', eventFields('club-a', { imageUrl: NULL }))])],
  ['Verified club edits an event with a poster and keeps it', ALLOW,
    () => commit(users.verifiedA, [updateWrite('poster-event', eventFields('club-a', { title: str('Chess Finals') }))])],
  ['Verified club creates an event with an http poster', DENY,
    () => commit(users.verifiedA, [createWrite('img-4', eventFields('club-a', { imageUrl: str('http://images.example.com/a.png') }))])],
  ['Verified club creates an event with a non-web poster address', DENY,
    () => commit(users.verifiedA, [createWrite('img-5', eventFields('club-a', { imageUrl: str('javascript:alert(1)') }))])],
  ['Verified club creates an event with a poster address without a host', DENY,
    () => commit(users.verifiedA, [createWrite('img-6', eventFields('club-a', { imageUrl: str('https://') }))])],
  ['Verified club creates an event with a poster address with spaces', DENY,
    () => commit(users.verifiedA, [createWrite('img-7', eventFields('club-a', { imageUrl: str('https://example.com/my poster.png') }))])],
  ['Verified club creates an event with an empty poster address', DENY,
    () => commit(users.verifiedA, [createWrite('img-8', eventFields('club-a', { imageUrl: str('') }))])],
  ['Verified club creates an event with a poster address over 2048 characters', DENY,
    () => commit(users.verifiedA, [createWrite('img-9', eventFields('club-a', { imageUrl: str(`https://example.com/${'a'.repeat(2029)}`) }))])],
  ['Verified club creates an event with a 2048-character poster address', ALLOW,
    () => commit(users.verifiedA, [createWrite('img-10', eventFields('club-a', { imageUrl: str(`https://example.com/${'a'.repeat(2028)}`) }))])],
  ['Verified club creates an event with a number as poster', DENY,
    () => commit(users.verifiedA, [createWrite('img-11', eventFields('club-a', { imageUrl: int(7) }))])],
  ['Verified club sets an invalid poster on its event', DENY,
    () => commit(users.verifiedA, [updateWrite('poster-event', eventFields('club-a', { imageUrl: str('ftp://example.com/a.png') }))])],
  ["Verified club changes another club's poster", DENY,
    () => commit(users.verifiedC, [updateWrite('poster-event', eventFields('club-a', { imageUrl: NULL }))])],
  ['Unverified club creates an event with a valid poster', DENY,
    () => commit(users.unverifiedB, [createWrite('img-12', eventFields('club-b', { imageUrl: str(POSTER) }))])],
  ['Verified student creates an event with a valid poster', DENY,
    () => commit(users.studentA, [createWrite('img-13', eventFields('student-a', { imageUrl: str(POSTER) }))])],

  // Roles and events ----------------------------------------------------------
  ['Club with a club profile creates its own event', ALLOW,
    () => commit(users.clubE, [createWrite('new-e', eventFields('club-e'))])],
  ['Club with a club profile edits its own event', ALLOW,
    () => commit(users.clubE, [updateWrite('e-event', eventFields('club-e', { title: { stringValue: 'Robot Wars' } }))])],
  ['Verified student creates an event', DENY,
    () => commit(users.studentA, [createWrite('new-s', eventFields('student-a'))])],
  ['Student edits an event it owns', DENY,
    () => commit(users.studentA, [updateWrite('s-event', eventFields('student-a', { title: { stringValue: 'Edited' } }))])],
  ['Student deletes an event it owns', DENY,
    () => commit(users.studentA, [deleteWrite('events/s-event')])],
  ['Verified account without a profile creates an event', DENY,
    () => commit(users.legacyClub, [createWrite('new-l', eventFields('legacy-l'))])],
  ['Verified account without a profile edits its own event', DENY,
    () => commit(users.legacyClub, [updateWrite('l-event', eventFields('legacy-l', { title: { stringValue: 'Edited' } }))])],
  ['Verified account without a profile deletes its own event', DENY,
    () => commit(users.legacyClub, [deleteWrite('events/l-event')])],
  ['New account without a profile creates an event', DENY,
    () => commit(users.newUser, [createWrite('new-n', eventFields('new-user'))])],

  // Migrating a club account that has no profile ------------------------------
  ['Legacy club creates its club profile, then edits its event', ALLOW,
    async () => {
      const profile = await commit(users.legacyClub, [setWrite('users/legacy-l', profileFields('legacy-l', 'Chess Club', 'club'))]);
      if (profile !== 200) return profile;
      return commit(users.legacyClub, [updateWrite('l-event', eventFields('legacy-l', { title: { stringValue: 'Chess Finals' } }))]);
    }],
  ['Legacy club publishes after an admin adds its club profile', ALLOW,
    async () => {
      // "owner" bypasses the rules, like the Firebase Console or Admin SDK.
      await commit('owner', [setWrite('users/legacy-l', profileFields('legacy-l', 'Chess Club', 'club'))]);
      return commit(users.legacyClub, [createWrite('new-l', eventFields('legacy-l'))]);
    }],
  ['Legacy club creates its profile and an event in one write', DENY,
    () => commit(users.legacyClub, [
      setWrite('users/legacy-l', profileFields('legacy-l', 'Chess Club', 'club')),
      createWrite('new-l', eventFields('legacy-l')),
    ])],
  ['Legacy club that picked the student role edits its event', DENY,
    async () => {
      await commit(users.legacyClub, [setWrite('users/legacy-l', profileFields('legacy-l', 'Chess Club', 'student'))]);
      return commit(users.legacyClub, [updateWrite('l-event', eventFields('legacy-l', { title: { stringValue: 'Edited' } }))]);
    }],
  ['Club with a profile creates it again', DENY,
    () => commit(users.verifiedA, [setWrite('users/club-a', profileFields('club-a', 'Chess Club', 'club'))])],

  // Profiles (users) ------------------------------------------------------------
  ['Student reads own profile', ALLOW, () => read(users.studentA, 'users/student-a')],
  ['New user checks for a profile that does not exist yet', MISSING,
    () => read(users.newUser, 'users/new-user')],
  ["Student reads another student's profile", DENY, () => read(users.studentA, 'users/student-b')],
  ['Guest reads a profile', DENY, () => read(users.guest, 'users/student-a')],
  ['Student lists all profiles', DENY, () => read(users.studentA, 'users')],
  ['New unverified user creates own student profile', ALLOW,
    () => commit(users.newUser, [setWrite('users/new-user', profileFields('new-user', 'Nil Ozturk', 'student'))])],
  ['New unverified user creates own club profile', ALLOW,
    () => commit(users.newUser, [setWrite('users/new-user', profileFields('new-user', 'Chess Club', 'club'))])],
  ['Legacy club creates its club profile at first login', ALLOW,
    () => commit(users.legacyClub, [setWrite('users/legacy-l', profileFields('legacy-l', 'Chess Club', 'club'))])],
  ['User creates a profile for another UID', DENY,
    () => commit(users.newUser, [setWrite('users/legacy-l', profileFields('legacy-l', 'Chess Club', 'club'))])],
  ['User creates a profile with an unknown role', DENY,
    () => commit(users.newUser, [setWrite('users/new-user', profileFields('new-user', 'Nil', 'admin'))])],
  ['User creates a profile with a mismatched uid field', DENY,
    () => commit(users.newUser, [setWrite('users/new-user', profileFields('legacy-l', 'Nil', 'student'))])],
  ['User creates a profile with an extra field', DENY,
    () => commit(users.newUser, [setWrite('users/new-user', profileFields('new-user', 'Nil', 'student', { email: str('x@y.edu') }))])],
  ['User creates a profile with an empty name', DENY,
    () => commit(users.newUser, [setWrite('users/new-user', profileFields('new-user', '', 'student'))])],
  ['Anonymous user creates a profile', DENY,
    () => commit(users.anonymous, [setWrite('users/anon-1', profileFields('anon-1', 'Anon', 'student'))])],
  ['Student switches own role to club', DENY,
    () => commit(users.studentA, [{
      update: { name: `${ROOT}/users/student-a`, fields: { role: str('club') } },
      updateMask: { fieldPaths: ['role'] },
    }])],
  ['Student overwrites own profile', DENY,
    () => commit(users.studentA, [setWrite('users/student-a', profileFields('student-a', 'New Name', 'student'))])],
  ['Student deletes own profile', DENY,
    () => commit(users.studentA, [deleteWrite('users/student-a')])],

  // Showcases -------------------------------------------------------------------
  ['Guest reads a showcase', ALLOW, () => read(users.guest, 'showcases/a-show')],
  ['Guest lists showcases newest first', ALLOW, () => query(users.guest, 'showcases', {})],
  ['Verified student posts a showcase', ALLOW,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b'))])],
  ['Verified student posts a showcase without links or tags', ALLOW,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b', { tags: list(), projectUrl: NULL }))])],
  ['Unverified student posts a showcase', DENY,
    () => commit(users.unverifiedStudent, [createAt('showcases/new', showcaseFields('student-u'))])],
  ['Club with a club profile posts a showcase', DENY,
    () => commit(users.clubE, [createAt('showcases/new', showcaseFields('club-e'))])],
  ['Legacy club without a profile posts a showcase', DENY,
    () => commit(users.legacyClub, [createAt('showcases/new', showcaseFields('legacy-l'))])],
  ['Guest posts a showcase', DENY,
    () => commit(users.guest, [createAt('showcases/new', showcaseFields('student-b'))])],
  ['Student posts a showcase as another student', DENY,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-a'))])],
  ['Student posts a showcase under a fake name', DENY,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b', { authorName: str('Ada Yilmaz') }))])],
  ['Student posts a showcase with a title over 80 characters', DENY,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b', { title: str('x'.repeat(81)) }))])],
  ['Student posts a showcase with 6 tags', DENY,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b', {
      tags: list(...['a', 'b', 'c', 'd', 'e', 'f'].map(str)),
    }))])],
  ['Student posts a showcase with an empty tag', DENY,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b', { tags: list(str('Flutter'), str('')) }))])],
  ['Student posts a showcase with a non-web link', DENY,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b', { projectUrl: str('javascript:alert(1)') }))])],
  ['Student posts a showcase with an unknown field', DENY,
    () => commit(users.studentB, [createAt('showcases/new', showcaseFields('student-b', { likes: int(100) }))])],
  ['Student sets the showcase createdAt instead of the server', DENY,
    () => commit(users.studentB, [setWrite('showcases/new', { ...showcaseFields('student-b'), createdAt: CREATED, updatedAt: CREATED })])],
  ['Author edits own showcase', ALLOW,
    () => commit(users.studentA, [updateShowcaseWrite('a-show', showcaseFields('student-a', { title: str('Campus Nav 2.0'), projectUrl: NULL }))])],
  ["Student edits another student's showcase", DENY,
    () => commit(users.studentB, [updateShowcaseWrite('a-show', showcaseFields('student-a', { title: str('Hijacked') }))])],
  ['Author transfers own showcase to another student', DENY,
    () => commit(users.studentA, [updateAt('showcases/a-show', { authorId: str('student-b') })])],
  ['Author renames themselves on a showcase', DENY,
    () => commit(users.studentA, [updateAt('showcases/a-show', { authorName: str('Someone Else') })])],
  ['Author deletes own showcase', ALLOW,
    () => commit(users.studentA, [deleteWrite('showcases/a-show')])],
  ["Student deletes another student's showcase", DENY,
    () => commit(users.studentB, [deleteWrite('showcases/a-show')])],
  ["Club deletes a student's showcase", DENY,
    () => commit(users.clubE, [deleteWrite('showcases/a-show')])],

  // Collaborations --------------------------------------------------------------
  ['Guest reads a collaboration', ALLOW, () => read(users.guest, 'collaborations/a-collab')],
  ['Guest lists collaborations newest first', ALLOW, () => query(users.guest, 'collaborations', {})],
  ['Verified student posts a collaboration', ALLOW,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b'))])],
  ['Unverified student posts a collaboration', DENY,
    () => commit(users.unverifiedStudent, [createAt('collaborations/new', collaborationFields('student-u'))])],
  ['Club posts a collaboration', DENY,
    () => commit(users.clubE, [createAt('collaborations/new', collaborationFields('club-e'))])],
  ['Student posts a collaboration as another student', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-a'))])],
  ['Student posts a collaboration under a fake name', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b', { ownerName: str('Ada Yilmaz') }))])],
  ['Student posts a collaboration with collaborators already in it', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b', { collaboratorIds: list(str('student-c')) }))])],
  ['Student posts a closed collaboration', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b', { status: str('closed') }))])],
  ['Student posts a collaboration for 0 collaborators', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b', { maxCollaborators: int(0) }))])],
  ['Student posts a collaboration for 11 collaborators', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b', { maxCollaborators: int(11) }))])],
  ['Student posts a collaboration with 11 skills', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b', {
      skills: list(...Array.from({ length: 11 }, (_, i) => str(`Skill ${i}`))),
    }))])],
  ['Student posts a collaboration with an unknown status', DENY,
    () => commit(users.studentB, [createAt('collaborations/new', collaborationFields('student-b', { status: str('archived') }))])],
  ['Owner edits and closes own collaboration', ALLOW,
    () => commit(users.studentA, [updateCollaborationWrite('a-collab', collaborationFields('student-a', {
      title: str('Study Buddy v2'), status: str('closed'), maxCollaborators: int(3),
    }))])],
  ['Owner lowers the limit below current collaborators', DENY,
    () => commit(users.studentA, [updateAt('collaborations/a-full', { maxCollaborators: int(0) })])],
  ["Student edits another student's collaboration", DENY,
    () => commit(users.studentB, [updateCollaborationWrite('a-collab', collaborationFields('student-a', { title: str('Hijacked') }))])],
  ['Owner adds a collaborator without an accepted request', DENY,
    () => commit(users.studentA, [addCollaboratorWrite('a-collab', 'student-c')])],
  ['Student adds themselves as a collaborator', DENY,
    () => commit(users.studentB, [addCollaboratorWrite('a-collab', 'student-b')])],
  ['Owner removes a collaborator', DENY,
    () => commit(users.studentA, [updateAt('collaborations/a-full', { collaboratorIds: list() })])],
  ['Owner transfers own collaboration', DENY,
    () => commit(users.studentA, [updateAt('collaborations/a-collab', { ownerId: str('student-b') })])],
  ['Owner deletes own collaboration and its requests', ALLOW,
    () => commit(users.studentA, [
      deleteWrite('collaborations/a-collab'),
      deleteWrite('collaborationRequests/a-collab_student-b'),
      deleteWrite('collaborationRequests/a-collab_student-c'),
    ])],
  ["Student deletes another student's collaboration", DENY,
    () => commit(users.studentB, [deleteWrite('collaborations/a-collab')])],

  // Collaboration requests ------------------------------------------------------
  ['Student sends a request to an open collaboration', ALLOW,
    () => commit(users.studentD, [createAt('collaborationRequests/a-collab_student-d', requestFields('a-collab', 'student-d'))])],
  ['Student sends a request with an empty message', ALLOW,
    () => commit(users.studentD, [createAt('collaborationRequests/a-collab_student-d', requestFields('a-collab', 'student-d', { message: str('') }))])],
  ['Student sends a second request to the same collaboration', DENY,
    () => commit(users.studentB, [createAt('collaborationRequests/a-collab_student-b', requestFields('a-collab', 'student-b'))])],
  ['Declined student sends a new request', DENY,
    () => commit(users.studentC, [createAt('collaborationRequests/a-collab_student-c', requestFields('a-collab', 'student-c'))])],
  ['Student sends a request under a document ID for another student', DENY,
    () => commit(users.studentB, [createAt('collaborationRequests/a-collab_student-z', requestFields('a-collab', 'student-b'))])],
  ['Student sends a request as another student', DENY,
    () => commit(users.studentB, [createAt('collaborationRequests/a-closed_student-b', requestFields('a-closed', 'student-c'))])],
  ['Student sends a request under a fake name', DENY,
    () => commit(users.studentB, [createAt('collaborationRequests/a-closed_student-b', requestFields('a-closed', 'student-b', { requesterName: str('Ada Yilmaz') }))])],
  ['Student sends an already accepted request', DENY,
    async () => {
      await commit('owner', [deleteWrite('collaborationRequests/a-collab_student-b')]);
      return commit(users.studentB, [createAt('collaborationRequests/a-collab_student-b', requestFields('a-collab', 'student-b', { status: str('accepted') }))]);
    }],
  ['Student sends a request to a closed collaboration', DENY,
    () => commit(users.studentB, [createAt('collaborationRequests/a-closed_student-b', requestFields('a-closed', 'student-b'))])],
  ['Student sends a request to a full collaboration', DENY,
    async () => {
      await commit('owner', [deleteWrite('collaborationRequests/a-full_student-b')]);
      return commit(users.studentB, [createAt('collaborationRequests/a-full_student-b', requestFields('a-full', 'student-b'))]);
    }],
  ['Owner sends a request to own collaboration', DENY,
    () => commit(users.studentA, [createAt('collaborationRequests/a-collab_student-a', requestFields('a-collab', 'student-a'))])],
  ['Student sends a request naming the wrong owner', DENY,
    async () => {
      await commit('owner', [deleteWrite('collaborationRequests/a-collab_student-b')]);
      return commit(users.studentB, [createAt('collaborationRequests/a-collab_student-b', requestFields('a-collab', 'student-b', { ownerId: str('student-c') }))]);
    }],
  ['Student sends a request with the wrong collaboration title', DENY,
    async () => {
      await commit('owner', [deleteWrite('collaborationRequests/a-collab_student-b')]);
      return commit(users.studentB, [createAt('collaborationRequests/a-collab_student-b', requestFields('a-collab', 'student-b', { collaborationTitle: str('Something else') }))]);
    }],
  ['Student sends a request to a missing collaboration', DENY,
    () => commit(users.studentB, [createAt('collaborationRequests/nope_student-b', requestFields('nope', 'student-b'))])],
  ['Student sends a request with a message over 500 characters', DENY,
    async () => {
      await commit('owner', [deleteWrite('collaborationRequests/a-collab_student-b')]);
      return commit(users.studentB, [createAt('collaborationRequests/a-collab_student-b', requestFields('a-collab', 'student-b', { message: str('x'.repeat(501)) }))]);
    }],
  ['Unverified student sends a request', DENY,
    () => commit(users.unverifiedStudent, [createAt('collaborationRequests/a-collab_student-u', requestFields('a-collab', 'student-u'))])],
  ['Club sends a request', DENY,
    () => commit(users.clubE, [createAt('collaborationRequests/a-collab_club-e', requestFields('a-collab', 'club-e'))])],

  ['Requester reads own request', ALLOW, () => read(users.studentB, 'collaborationRequests/a-collab_student-b')],
  ['Owner reads a request to own collaboration', ALLOW, () => read(users.studentA, 'collaborationRequests/a-collab_student-b')],
  ["Student reads someone else's request", DENY, () => read(users.studentC, 'collaborationRequests/a-collab_student-b')],
  ['Guest reads a request', DENY, () => read(users.guest, 'collaborationRequests/a-collab_student-b')],
  ['Student checks for a request that does not exist', MISSING,
    () => read(users.studentB, 'collaborationRequests/a-closed_student-b')],
  ['Requester lists own sent requests', ALLOW,
    () => query(users.studentB, 'collaborationRequests', { requesterId: 'student-b' })],
  ['Owner lists incoming requests', ALLOW,
    () => query(users.studentA, 'collaborationRequests', { ownerId: 'student-a' })],
  ['Owner lists the requests of one collaboration', ALLOW,
    () => query(users.studentA, 'collaborationRequests', { collaborationId: 'a-collab', ownerId: 'student-a' })],
  ['Student lists all requests', DENY, () => query(users.studentB, 'collaborationRequests', {})],
  ["Student lists another owner's incoming requests", DENY,
    () => query(users.studentB, 'collaborationRequests', { ownerId: 'student-a' })],
  ['Student lists the requests of a collaboration they do not own', DENY,
    () => query(users.studentB, 'collaborationRequests', { collaborationId: 'a-collab' })],

  ['Owner accepts a request and adds the requester', ALLOW,
    () => commit(users.studentA, acceptWrites('a-collab', 'student-b'))],
  ['Owner accepts a request without adding the requester', DENY,
    () => commit(users.studentA, [answerWrite('a-collab_student-b', 'accepted')])],
  ['Owner declines a request but adds the requester', DENY,
    () => commit(users.studentA, [answerWrite('a-collab_student-b', 'declined'), addCollaboratorWrite('a-collab', 'student-b')])],
  ['Owner accepts a request to a full collaboration', DENY,
    () => commit(users.studentA, acceptWrites('a-full', 'student-b'))],
  ['Owner accepts a request and edits the post in the same write', DENY,
    () => commit(users.studentA, [
      answerWrite('a-collab_student-b', 'accepted'),
      updateAt('collaborations/a-collab', { title: str('Renamed') }, [
        { fieldPath: 'collaboratorIds', appendMissingElements: { values: [str('student-b')] } },
      ]),
    ])],
  ['Owner declines a request', ALLOW,
    () => commit(users.studentA, [answerWrite('a-collab_student-b', 'declined')])],
  ['Owner accepts a request that was declined', DENY,
    () => commit(users.studentA, acceptWrites('a-collab', 'student-c'))],
  ['Owner changes the message while declining', DENY,
    () => commit(users.studentA, [updateAt('collaborationRequests/a-collab_student-b', { status: str('declined'), message: str('Edited') })])],
  ['Owner sets a request back to pending', DENY,
    () => commit(users.studentA, [answerWrite('a-collab_student-c', 'pending')])],
  ['Requester accepts own request', DENY,
    () => commit(users.studentB, acceptWrites('a-collab', 'student-b'))],
  ['Another student declines a request', DENY,
    () => commit(users.studentC, [answerWrite('a-collab_student-b', 'declined')])],
  ['Requester withdraws a pending request', ALLOW,
    () => commit(users.studentB, [deleteWrite('collaborationRequests/a-collab_student-b')])],
  ['Requester deletes a declined request', DENY,
    () => commit(users.studentC, [deleteWrite('collaborationRequests/a-collab_student-c')])],
  ['Owner deletes a request while the collaboration exists', DENY,
    () => commit(users.studentA, [deleteWrite('collaborationRequests/a-collab_student-b')])],
  ["Another student deletes someone's request", DENY,
    () => commit(users.studentC, [deleteWrite('collaborationRequests/a-collab_student-b')])],
];

let failures = 0;
const describe = (status) =>
  status === 200 ? 'allowed' : status === 403 ? 'denied' : status === 404 ? 'allowed (not found)' : `HTTP ${status}`;
for (const [name, expected, run] of cases) {
  await reset();
  const status = await run();
  const ok = status === expected;
  if (!ok) failures++;
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}: ${describe(status)} (expected ${describe(expected)})`);
}
console.log(`\n${cases.length - failures}/${cases.length} rules checks passed`);
process.exit(failures ? 1 : 0);

# Community API: Student Showcase and Project Collaboration

This is the data layer for the Community features. Screens read three
providers and never talk to Firebase directly, like the Events screens do
with `EventProvider`.

| Provider | Use it for |
|---|---|
| `ShowcaseProvider` | Student Showcase feed, posting, editing, deleting |
| `CollaborationProvider` | Project Collaboration feed, posting, editing, closing, deleting |
| `CollaborationRequestProvider` | Requests to join a collaboration: send, withdraw, accept, decline |

All three are registered in `main.dart` through `communityProviders()`
(`lib/state/community_providers.dart`). They follow the signed-in account
from `ClubAuthProvider` automatically, so a screen only reads them:

```dart
final showcases = context.watch<ShowcaseProvider>();
final collaborations = context.watch<CollaborationProvider>();
final requests = context.watch<CollaborationRequestProvider>();
```

## Who can do what

| Action | Signed out | Club | Student (email not verified) | Student (verified) |
|---|---|---|---|---|
| Browse showcases and collaborations | yes | yes | yes | yes |
| Post a showcase or collaboration | no | no | no | yes |
| Edit or delete a post | no | no | no | own posts only |
| Send a request to join | no | no | no | yes, not to own projects |
| Accept or decline a request | no | no | no | requests to own projects |

Every provider has the same access helpers (from `CommunityAccountAware`):

| Member | Meaning |
|---|---|
| `bool canPost` | The signed-in account is a verified student. Use it to show or hide "New post" buttons. |
| `String? postBlockedReason` | Why `canPost` is false, ready to show, for example `Only student accounts can use this feature.` |
| `ClubAccount? account` | The signed-in account, or null. |
| `String? currentUserId` | The signed-in UID, or null. |

`ClubAuthProvider.canPostCommunity` gives the same answer as `canPost`.
A student who isn't signed in can log in or sign up through the existing
`ClubAuthGate` / `ClubSignUpScreen` (the sign-up form has a Student/Club
switch).

## Loading state (all three providers)

Same pattern as `EventProvider`, so `StudentDataStateView`
(`lib/widgets/student_data_state.dart`) works as it is:

| Member | Meaning |
|---|---|
| `bool isLoading` | True until the first data (or error) arrives, and after `retry()`. |
| `String? errorMessage` / `bool hasError` | A readable error, for example `Cannot reach the server. Check your connection and try again.` |
| `bool isEmpty` | Loaded, no error, and nothing to show (`ShowcaseProvider`, `CollaborationProvider`). |
| `void retry()` | Starts listening again after an error. |

Lists are real-time: after any create, edit, delete, accept or decline the
lists update by themselves. Don't refresh by hand.

## Errors

Every write throws a `DataException` (`lib/repositories/data_exception.dart`)
with a `message` you can show as it is, for example in a `SnackBar` or the
`FormErrorBanner`, and a `code`:

| `code` | When |
|---|---|
| `unauthenticated` | Nobody is signed in. |
| `permission-denied` | Not a verified student, or not the owner of the post or request. |
| `invalid-argument` | Input breaks a limit (see [Limits](#limits-for-form-validators)). Nothing was sent. |
| `already-exists` | The student already sent a request to this collaboration. |
| `failed-precondition` | The collaboration is closed or full, it's the student's own project, or the request was already answered. |
| `not-found` | The post or request was deleted meanwhile. |
| `unavailable` | No connection. |

```dart
try {
  await context.read<ShowcaseProvider>().createShowcase(
    title: _title.text,
    description: _description.text,
  );
  if (context.mounted) Navigator.pop(context);
} on DataException catch (e) {
  setState(() => _error = e.message);
}
```

## ShowcaseProvider

`lib/state/showcase_provider.dart`, model `Showcase` in
`lib/models/showcase.dart`.

### Reading

| Member | Returns |
|---|---|
| `List<Showcase> showcases` | Every showcase, newest first. |
| `List<Showcase> myShowcases` | The signed-in student's showcases (empty when signed out). |
| `List<Showcase> showcasesBy(String authorId)` | One student's showcases. |
| `List<Showcase> showcasesTagged(String tag)` | Showcases with a tag, ignoring case. |
| `Showcase? showcaseById(String id)` | One showcase, for a details screen. |
| `bool canEdit(Showcase showcase)` | Whether to show Edit/Delete for this showcase. |

### Writing

| Method | Notes |
|---|---|
| `Future<String> createShowcase({required String title, required String description, List<String> tags = const [], String? projectUrl, String? imageUrl})` | Returns the new ID. The author's UID and name come from the signed-in account. Text is trimmed; empty tags and links are dropped. |
| `Future<void> updateShowcase(Showcase showcase)` | Pass `showcaseById(id)!.copyWith(...)`. Pass `projectUrl: ''` or `imageUrl: ''` to remove a link. |
| `Future<void> deleteShowcase(Showcase showcase)` | Author only. |

### `Showcase` fields

`id`, `title`, `description`, `tags` (`List<String>`), `projectUrl`
(`String?`, for example a GitHub or demo link), `imageUrl` (`String?`, a web
address; there is no Firebase Storage upload), `authorId`, `authorName`,
`createdAt` and `updatedAt` (`DateTime?`, null for a moment right after
posting on this device). Helper: `isOwnedBy(uid)`.

### Example: feed

```dart
final showcases = context.watch<ShowcaseProvider>();
if (showcases.isLoading) return const StudentDataStateView.loading();
if (showcases.hasError) {
  return StudentDataStateView.error(
    message: showcases.errorMessage!,
    onRetry: showcases.retry,
  );
}
if (showcases.isEmpty) {
  return const StudentDataStateView.empty(message: 'No showcases yet.');
}
return ListView(
  children: [
    for (final s in showcases.showcases)
      ListTile(
        title: Text(s.title),
        subtitle: Text('${s.authorName} · ${s.tags.join(', ')}'),
        trailing: showcases.canEdit(s) ? const Icon(Icons.edit) : null,
      ),
  ],
);
```

## CollaborationProvider

`lib/state/collaboration_provider.dart`, model `Collaboration` in
`lib/models/collaboration.dart`.

### Reading

| Member | Returns |
|---|---|
| `List<Collaboration> collaborations` | Every collaboration, open and closed, newest first. |
| `List<Collaboration> openCollaborations` | Open and not full: the ones a student can request to join. |
| `List<Collaboration> myCollaborations` | Owned by the signed-in student. |
| `List<Collaboration> joinedCollaborations` | The signed-in student is an accepted collaborator. |
| `List<Collaboration> collaborationsBy(String ownerId)` | One student's collaborations. |
| `Collaboration? collaborationById(String id)` | One collaboration, for a details screen. |
| `bool canEdit(Collaboration c)` | Whether to show Edit/Close/Delete. |

### Writing

| Method | Notes |
|---|---|
| `Future<String> createCollaboration({required String title, required String description, List<String> skills = const [], int maxCollaborators = 1})` | Returns the new ID. Starts open with no collaborators. `maxCollaborators` is how many teammates are wanted (1 to 10), not counting the owner. |
| `Future<void> updateCollaboration(Collaboration c)` | Changes title, description, skills, `maxCollaborators` and `status`. Collaborators can't be changed here; the limit can't drop below the current collaborators. |
| `Future<void> setStatus(Collaboration c, CollaborationStatus status)` | Close (`CollaborationStatus.closed`) or reopen (`.open`). A closed post stays visible but takes no new requests. |
| `Future<void> deleteCollaboration(Collaboration c)` | Also deletes every request sent to it. |

### `Collaboration` fields

`id`, `title`, `description`, `skills` (`List<String>`), `maxCollaborators`,
`collaboratorIds` (UIDs of accepted students), `status`
(`CollaborationStatus.open` / `.closed`), `ownerId`, `ownerName`,
`createdAt`, `updatedAt`.

Helpers: `isOpen`, `isFull`, `spotsLeft`, `isOwnedBy(uid)`,
`hasCollaborator(uid)`, `joinBlockFor(uid)`.

## CollaborationRequestProvider

`lib/state/collaboration_request_provider.dart`, model
`CollaborationRequest` in `lib/models/collaboration_request.dart`.

It only loads data while a verified student is signed in; otherwise its
lists are empty and `isLoading` is false.

### Reading

| Member | Returns |
|---|---|
| `List<CollaborationRequest> incomingRequests` | Requests to the signed-in student's collaborations, newest first. |
| `List<CollaborationRequest> pendingIncomingRequests` | Incoming requests that still need an answer. |
| `int pendingIncomingCount` | For a badge. |
| `List<CollaborationRequest> sentRequests` | Requests the signed-in student sent, newest first. |
| `List<CollaborationRequest> requestsFor(String collaborationId)` | Incoming requests for one of the student's collaborations. |
| `CollaborationRequest? sentRequestFor(String collaborationId)` | The student's own request for a collaboration, or null. Use it to show "Pending", "Accepted" or "Declined" on a card. |
| `bool canRequest(Collaboration c)` | Whether to enable the "Request to join" button. |
| `String? requestBlockedReason(Collaboration c)` | Why not, for example `This project has no open spots left.` or `You have already sent a request for this project.` |
| `bool isSendingTo(String collaborationId)` | A request is being sent (disable the button). |
| `bool isProcessing(String requestId)` | Accept/decline/withdraw is running for this request (disable its buttons). |

### Writing

| Method | Notes |
|---|---|
| `Future<String> sendRequest(Collaboration c, {String message = ''})` | Optional message to the owner (up to 500 characters). One request per student per collaboration. |
| `Future<void> withdrawRequest(CollaborationRequest r)` | Requester only, while pending. The student can send a new request afterwards. |
| `Future<void> acceptRequest(CollaborationRequest r)` | Owner only, while pending. The requester is added to `collaboratorIds` in the same transaction. Fails when the collaboration is full. |
| `Future<void> declineRequest(CollaborationRequest r)` | Owner only, while pending. A declined student can't request the same collaboration again. |

### `CollaborationRequest` fields

`id` (`<collaborationId>_<requesterId>`), `collaborationId`,
`collaborationTitle` (copied when sent), `ownerId`, `requesterId`,
`requesterName`, `message`, `status` (`CollaborationRequestStatus.pending`,
`.accepted`, `.declined`), `createdAt`, `updatedAt` (when it was answered).
Helpers: `isPending`, `isAccepted`, `isDeclined`.

### Example: "Request to join" button

```dart
final requests = context.watch<CollaborationRequestProvider>();
final mine = requests.sentRequestFor(project.id);
final reason = requests.requestBlockedReason(project);

if (mine != null) return Chip(label: Text(mine.status.name)); // pending/accepted/declined
return Tooltip(
  message: reason ?? '',
  child: FilledButton(
    onPressed: reason != null || requests.isSendingTo(project.id)
        ? null
        : () async {
            try {
              await requests.sendRequest(project, message: _message.text);
            } on DataException catch (e) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(e.message)));
            }
          },
    child: const Text('Request to join'),
  ),
);
```

### Example: owner answers requests

```dart
final requests = context.watch<CollaborationRequestProvider>();
for (final r in requests.requestsFor(project.id).where((r) => r.isPending))
  ListTile(
    title: Text(r.requesterName),
    subtitle: Text(r.message),
    trailing: Wrap(children: [
      IconButton(
        icon: const Icon(Icons.close),
        onPressed: requests.isProcessing(r.id) ? null : () => requests.declineRequest(r),
      ),
      IconButton(
        icon: const Icon(Icons.check),
        onPressed: requests.isProcessing(r.id) ? null : () => requests.acceptRequest(r),
      ),
    ]),
  );
```

(Wrap the calls in `try`/`on DataException` as above.)

## Limits for form validators

The same limits are enforced by `firestore.rules`, so use the constants in
your `TextFormField` validators (for example with `Validators.length`):

| Constant | Value |
|---|---|
| `Showcase.titleMaxLength` | 80 |
| `Showcase.descriptionMaxLength` | 1000 |
| `Showcase.maxTags` / `Showcase.tagMaxLength` | 5 tags, 24 characters each |
| `Showcase.urlMaxLength` | 2048, and links must start with `http://` or `https://` |
| `Collaboration.titleMaxLength` | 80 |
| `Collaboration.descriptionMaxLength` | 1000 |
| `Collaboration.maxSkills` / `Collaboration.skillMaxLength` | 10 skills, 30 characters each |
| `Collaboration.collaboratorLimit` | `maxCollaborators` is 1 to 10 |
| `CollaborationRequest.messageMaxLength` | 500 (may be empty) |

`Showcase.validate()` and `Collaboration.validate()` return the first problem
as a readable message (or null), if you want to check a whole draft at once.

## Testing screens

Use the in-memory fakes in `test/fakes/` with the real providers:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => ClubAuthProvider(FakeAuthService(signedIn: studentAda))),
    ...communityProviders(
      showcases: FakeShowcaseRepository([showcase('s1')]),
      collaborations: FakeCollaborationRepository(collaborations: [collaboration('c1')]),
    ),
  ],
  child: const MaterialApp(home: YourScreen()),
)
```

`test/fakes/community_fixtures.dart` has ready-made accounts (`studentAda`,
`studentBerk`, `roboticsClub`, `unverifiedStudent`, `legacyClub`) and
builders (`showcase()`, `collaboration()`, `collaborationRequest()`).
`test/community_providers_test.dart` shows a complete example.

## Repositories (for reference)

Screens should use the providers. The repositories behind them are
`ShowcaseRepository` (`FirestoreShowcaseRepository`) and
`CollaborationRepository` (`FirestoreCollaborationRepository`), documented in
`lib/repositories/`. Collaborations and requests share one repository
because accepting a request writes both in one transaction.

## Firestore layout

| Collection | Document ID | Read | Write |
|---|---|---|---|
| `users/{uid}` | Firebase UID | owner only | created once by the owner (`uid`, `name`, `role`); never changed |
| `showcases/{id}` | generated | everyone | verified students; author edits/deletes |
| `collaborations/{id}` | generated | everyone | verified students; owner edits/closes/deletes; `collaboratorIds` grows only by accepting a request |
| `collaborationRequests/{collaborationId}_{requesterUid}` | fixed | requester and owner | requester creates and withdraws; owner accepts/declines once |

Posts and requests copy the author's profile name (`authorName`,
`ownerName`, `requesterName`), and the rules check that it matches the
profile. Profile names can't change, so the copies stay correct.

Composite indexes for the request lists are in `firestore.indexes.json`
(`ownerId` + `createdAt`, `requesterId` + `createdAt`). They must be deployed
with the rules.

Events can only be written by a verified club with a club profile, and only
its own. Club accounts that signed up before profiles existed have no `users`
document, so they can't write events until they get one; at their next login
the app asks them to pick a role (`AccountProfileScreen`, Club by default).
See [club_account_migration.md](club_account_migration.md).

## Not included

- Removing a collaborator or leaving a collaboration.
- Editing a profile name.
- Image upload (images are web links).
- Paging: each feed loads every post, like the events list.

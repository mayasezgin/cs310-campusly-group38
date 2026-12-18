# Migrating existing club accounts to profiles

The new `firestore.rules` only let a club create, edit or delete events when
all three of these are true:

1. the account's email is verified,
2. it has a profile in `users/{uid}` with `role: "club"`,
3. it owns the event (`ownerId` is its UID).

Club accounts that signed up before profiles existed have no `users`
document. Once the new rules are deployed, these clubs **can't write events
until they have a club profile**. Their events stay visible to everyone, and
nothing is deleted.

There are two ways to give them a profile. Use **A** for every club you know
about, before deploying, so no club is ever blocked. **B** catches any club
you missed.

## Before you start

- Merge the branch and make sure everyone runs the new app build. Older
  builds don't have the profile screen, so a club on an old build can't
  migrate itself (path B).
- The deployed rules today have no rule for `users`, so the app can't create
  profiles in production until the new rules are deployed. Path A works
  before deploying because the Firebase Console bypasses the rules.

## A. Add club profiles in the Firebase Console (recommended, before deploying)

1. **Find the club accounts.** Open the
   [Firebase Console](https://console.firebase.google.com/) → project
   `campusly-501a1` → **Authentication → Users**. Every account created
   before this branch was merged is a club (students didn't exist yet). To
   double-check, the `ownerId` of each document in **Firestore → events** is
   a club's UID.
2. **Skip accounts that already have a profile:** open **Firestore → users**
   and note which UIDs are there.
3. **Create the profile** for each remaining club: in **Firestore → users**,
   choose **Add document** and fill in:

   | Field | Type | Value |
   |---|---|---|
   | *Document ID* | | the club's **User UID** from Authentication |
   | `uid` | string | the same User UID |
   | `name` | string | the club name, 1 to 60 characters (for example the `organizerName` on its events) |
   | `role` | string | `club` |

   Use **exactly these three fields**. The app checks the profile when the
   club logs in. If `uid` doesn't match the document ID, `role` isn't
   exactly `student` or `club` (lowercase), or `name` is empty, the login
   screen shows "Your account profile could not be read. Please contact the
   Campusly team." and the club can't log in until the document is fixed.
4. If an account was created after this branch was merged and has no
   profile, it may be a **student** whose sign-up was interrupted. Don't add
   a club profile for it; let the owner choose in the app (path B).

## B. The club picks its role in the app (after deploying)

When a club without a profile logs in with the new app, it sees
**Complete Profile** before the dashboard:

1. Keep **Club** selected (the default) and check the club name.
2. Tap **Continue**. The app creates `users/{uid}` with `role: "club"` and
   opens the Club Dashboard with the club's existing events.

If the club still has to verify its email, it sees the verification screen
after this step, as before.

**Warning:** profiles can't be changed from the app, so the role is final.
A club that picks **Student** by mistake can't open the dashboard or change
its events. To fix it, edit `users/{uid}` in the Console, set `role` to
`club`, and ask the club to log out and log in again.

## Deploying

Only after path A is done and the new app is out. Deploy the rules and
indexes together, because the request lists need the new indexes:

```sh
firebase deploy --only firestore:rules,firestore:indexes --project campusly-501a1
```

The indexes take a few minutes to build. Until then, the incoming and sent
collaboration request lists show a loading error. Nothing else is affected.

## Checking

Run the rules tests locally before deploying. They include the migration
cases (an account without a profile is denied; the same account can write
after it gets a club profile, whether it creates the profile itself or an
admin adds it):

```sh
firebase emulators:exec --only firestore --project demo-campusly "node tool/firestore_rules_test.mjs"
```

```sh
flutter test test/club_migration_test.dart
```

After deploying, for each migrated club:

- logging in opens the Club Dashboard, not **Complete Profile**,
- editing one of its events saves.

And for a student account: the club pages show the student screen, not the
dashboard.

## Rolling back

To let accounts without a profile manage events again while you finish the
migration, change one function in `firestore.rules` and deploy the rules
again:

```
function isVerifiedClub() {
  return isVerifiedAccount() && !hasProfileRole('student');
}
```

This is the exception that was removed: any verified account except students.
Don't roll back to the rules on `main`; they have no `users` rule, so
sign-up can't create profiles.

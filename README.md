# Campusly: Campus Cafeteria & Events App

Campusly is a Flutter app for university students. It shows the daily cafeteria menu and campus events in one place, lets clubs publish their own events, and lets students share projects and find teammates.

Web version: https://campusly-501a1.web.app

## Features

- Cafeteria menu by day and week
- Campus events with search, category filter and details
- Saved events, kept on the device separately for each account
- Student and club accounts with email verification
- Club Dashboard: add, edit and delete your own events
- Community: share projects, look for teammates and answer join requests

Everything can be browsed without an account. Publishing events needs a verified club account, and posting in Community needs a verified student account.

## Group Details

- **Course:** CS310 Mobile Application Development
- **Group number:** 38

| Name | Student ID | GitHub username |
|------|------------|-----------------|
| Maya Sezgin | 31989 | mayasezgin |
| Aziz Çiftçi | 32059 | azizciftci |
| Khadija Guliyeva | 32706 | KhadijaGuliyeva |

## Tech Stack

- Flutter (Dart) with Provider for state management
- Cloud Firestore for events, menus, profiles and Community posts
- Firebase Authentication (email and password)
- Shared Preferences for saved events and the last event category

## Requirements

- Flutter 3.41.2 or newer (stable channel, Dart 3.11.0). Also tested with
  Flutter 3.47.5. Check with `flutter --version`.
- For Android builds: a JDK from 17 to 25 (developed and tested with JDK 21). The
  Android build uses Gradle 9.1.0, Android Gradle Plugin 8.11.1 and Kotlin 2.2.20.
- If `flutter doctor` reports Android licenses that are not accepted, run
  `flutter doctor --android-licenses`.

Flutter picks the JDK for Android builds in this order: the JDK set with
`flutter config --jdk-dir`, the JDK bundled with Android Studio, `JAVA_HOME`,
then `java` on the PATH. To see which one it uses, run the command below and
read the "Java version" line under "Android toolchain":

```sh
flutter doctor -v
```

If the Android build fails with a Java or Gradle version error, point Flutter
at a JDK 21 and try again:

```sh
flutter config --jdk-dir="<path to JDK 21>"
flutter clean
flutter run
```

On macOS the path is printed by `/usr/libexec/java_home -v 21`.
To undo this later, run `flutter config --jdk-dir=""`.

## Getting Started

With an Android or iOS device, emulator, or simulator available, run these
commands from the repository root:

```sh
flutter pub get
flutter run
```

To run it in a browser instead, use `flutter run -d chrome`.

## Data Source Setup

No setup is needed to run the app. The Firebase configuration files are in the
repository and connect it to our Firebase project, which already has demo
events, menus and Community posts.

To use your own Firebase project:

1. Create a project, turn on Email/Password sign-in in Authentication, and
   create a Cloud Firestore database.
2. Run `flutterfire configure` from the repository root.
3. Deploy the rules and indexes with
   `firebase deploy --only firestore:rules,firestore:indexes`.
4. Add cafeteria menus in the Firebase Console, in the `menus` collection. The
   app only reads them. Each document ID is a date such as `2026-12-28`,
   and the fields are described in `lib/models/menu.dart`.

## Running the Tests

```sh
flutter analyze
flutter test
```

The tests are in `test/` and use the in-memory fakes in `test/fakes/`, so they
need no emulator, Firebase account or internet connection. To run one file:

```sh
flutter test test/saved_events_account_test.dart
```

## Testing Firestore Security Rules

`tool/firestore_rules_test.mjs` checks `firestore.rules` on the local
Firestore emulator, using the demo project `demo-campusly`, so nothing reaches
the real Firebase project. It needs the Firebase CLI, Node.js 18 or newer and
Java. Run it from the repository root:

```sh
firebase emulators:exec --only firestore --project demo-campusly "node tool/firestore_rules_test.mjs"
```

It prints one line per check and exits with code 1 if any check fails. The
checks cover events, menus, user profiles and roles, Student Showcase posts,
Project Collaboration posts and collaboration requests.

## Community Data Layer

The providers, repositories and models behind the Student Showcase and
Project Collaboration screens are documented in
[docs/community_api.md](docs/community_api.md).

Club accounts need a club profile in `users/{uid}` to manage events. Steps
for club accounts created before profiles existed are in
[docs/club_account_migration.md](docs/club_account_migration.md).

## Known Issues

- "Set reminder" on the event details page only shows a preview. It doesn't
  schedule a notification yet.
- Events saved while logged in with a version before 1.0 stay in the guest
  list of that device, because the old version didn't store whose they were.
- Cafeteria menus can only be added in the Firebase Console, not in the app.

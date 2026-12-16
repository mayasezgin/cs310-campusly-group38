# Campusly: Campus Cafeteria & Events App

A Flutter mobile app that shows the daily cafeteria menu and upcoming campus events in one place, with reminders for events students want to attend. Clubs can log in and post their own events.

## Description

Students currently check several websites, posters, and social media accounts to find out what is on the cafeteria menu or which club events are coming up. Campusly brings this information together and sends reminders.

**Core features**
- Daily and weekly cafeteria menu
- Campus events list with details
- Filter events by category
- Favorite / "I'm going" events
- Reminder notification before a saved event
- Club login (Firebase Authentication)
- Add event form with input validation (for logged-in clubs)

## Group Details

- **Course:** CS310 Mobile Application Development
- **Group number:** 38

| Name | Student ID | GitHub username |
|------|------------|-----------------|
| Maya Sezgin | 31989 | mayasezgin |
| Aziz Çiftçi | 32059 | azizciftci |
| Khadija Guliyeva | 32706 | KhadijaGuliyeva |

## Tech Stack

- Flutter (Dart)
- Firebase Firestore (menu and event data)
- Firebase Authentication (club accounts)
- Local storage for favorites and reminders

## Getting Started

This project was set up with Flutter 3.41.2 (stable).

With an Android or iOS device, emulator, or simulator available, run these
commands from the repository root:

```sh
flutter pub get
flutter run
```

## Testing Firestore Security Rules

`tool/firestore_rules_test.mjs` checks `firestore.rules` on the local
Firestore emulator, using the demo project `demo-campusly`, so nothing reaches
the real Firebase project. It needs the Firebase CLI, Node.js 18 or newer and
Java. Run it from the repository root:

```sh
firebase emulators:exec --only firestore --project demo-campusly "node tool/firestore_rules_test.mjs"
```

It prints one line per check and exits with code 1 if any check fails.

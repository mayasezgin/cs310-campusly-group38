import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/club/add_event_screen.dart';
import 'package:campusly/screens/club/club_dashboard_screen.dart';
import 'package:campusly/screens/club/club_login_screen.dart';
import 'package:campusly/screens/club/club_signup_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_auth_service.dart';

const chessClub = ClubAccount(
  uid: 'uid-chess',
  email: 'chess@university.edu',
  clubName: 'Chess Club',
);

/// Wraps [app] with the club login state, like main.dart does.
Widget withAuth(FakeAuthService auth, Widget app) =>
    ChangeNotifierProvider(create: (_) => ClubAuthProvider(auth), child: app);

/// Starts on a blank home page and pushes [route] on top of it.
Future<void> pumpRoute(
  WidgetTester tester,
  String route, {
  FakeAuthService? auth,
}) async {
  await tester.pumpWidget(
    withAuth(
      auth ?? FakeAuthService(),
      MaterialApp(
        routes: clubRoutes,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pushNamed(route),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

void main() {
  group('Club Login', () {
    testWidgets('shows inline errors for empty and invalid input', (
      tester,
    ) async {
      await pumpRoute(tester, ClubLoginScreen.routeName);

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);

      await tester.enterText(field('Email'), 'not-an-email');
      await tester.enterText(field('Password'), '123');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.textContaining('Password must be at least'), findsNothing);
      expect(find.byType(ClubDashboardScreen), findsNothing);
    });

    testWidgets('does not check the password length, Firebase does', (
      tester,
    ) async {
      final auth = FakeAuthService()..addAccount(chessClub, 'secret123');
      await pumpRoute(tester, ClubLoginScreen.routeName, auth: auth);

      await tester.enterText(field('Email'), chessClub.email);
      await tester.enterText(field('Password'), '123');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Password must be at least'), findsNothing);
      expect(find.text('Incorrect email or password.'), findsOneWidget);
      expect(find.byType(ClubDashboardScreen), findsNothing);
    });

    testWidgets('toggles password visibility', (tester) async {
      await pumpRoute(tester, ClubLoginScreen.routeName);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('shows an error for a wrong password', (tester) async {
      final auth = FakeAuthService()..addAccount(chessClub, 'secret123');
      await pumpRoute(tester, ClubLoginScreen.routeName, auth: auth);

      await tester.enterText(field('Email'), chessClub.email);
      await tester.enterText(field('Password'), 'wrong-pass');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Incorrect email or password.'), findsOneWidget);
      expect(find.byType(ClubDashboardScreen), findsNothing);
    });

    testWidgets('logging in opens the dashboard and logout returns to login', (
      tester,
    ) async {
      final auth = FakeAuthService()..addAccount(chessClub, 'secret123');
      await pumpRoute(tester, ClubLoginScreen.routeName, auth: auth);
      await tester.enterText(field('Email'), chessClub.email);
      await tester.enterText(field('Password'), 'secret123');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      expect(find.text('Chess Club'), findsOneWidget);
      expect(find.text('3 events'), findsOneWidget);

      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(find.byType(ClubLoginScreen), findsOneWidget);
      expect(find.text('You have been logged out.'), findsOneWidget);

      // Going back leaves the club side; the dashboard is not reachable.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      expect(find.byType(ClubDashboardScreen), findsNothing);
    });

    testWidgets('a signed-in club goes straight to the dashboard', (
      tester,
    ) async {
      await pumpRoute(
        tester,
        ClubLoginScreen.routeName,
        auth: FakeAuthService(signedIn: chessClub),
      );
      expect(find.byType(ClubLoginScreen), findsNothing);
      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      expect(find.text('Chess Club'), findsOneWidget);
    });

    testWidgets('protected routes show login when signed out', (tester) async {
      await pumpRoute(tester, AddEventScreen.routeName);
      expect(find.byType(AddEventScreen), findsNothing);
      expect(find.byType(ClubLoginScreen), findsOneWidget);
    });
  });

  group('Club Sign-Up', () {
    Future<void> openSignUp(WidgetTester tester, FakeAuthService auth) async {
      await pumpRoute(tester, ClubLoginScreen.routeName, auth: auth);
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(find.byType(ClubSignUpScreen), findsOneWidget);
    }

    Future<void> submit(WidgetTester tester) async {
      final button = find.widgetWithText(FilledButton, 'Sign Up');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('validates fields and creates an account', (tester) async {
      await openSignUp(tester, FakeAuthService());

      await tester.enterText(field('Club Name'), 'Robotics Club');
      await tester.enterText(field('Email'), 'robotics@university.edu');
      await tester.enterText(field('Password'), 'password1');
      await tester.enterText(field('Confirm Password'), 'password2');
      await submit(tester);
      expect(find.text('Passwords do not match.'), findsOneWidget);

      await tester.enterText(field('Confirm Password'), 'password1');
      await submit(tester);
      expect(find.text('Account Created'), findsOneWidget);

      await tester.tap(find.text('Go to Dashboard'));
      await tester.pumpAndSettle();
      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      expect(find.text('Robotics Club'), findsOneWidget);
    });

    testWidgets('shows an error when the email is already used', (
      tester,
    ) async {
      final auth = FakeAuthService()..addAccount(chessClub, 'secret123');
      await openSignUp(tester, auth);

      await tester.enterText(field('Club Name'), 'Another Chess Club');
      await tester.enterText(field('Email'), chessClub.email);
      await tester.enterText(field('Password'), 'password1');
      await tester.enterText(field('Confirm Password'), 'password1');
      await submit(tester);

      expect(
        find.text('An account already exists for this email.'),
        findsOneWidget,
      );
      expect(find.text('Account Created'), findsNothing);
    });
  });

  group('Club Dashboard', () {
    testWidgets('shows empty state without events', (tester) async {
      await tester.pumpWidget(
        withAuth(
          FakeAuthService(signedIn: chessClub),
          const MaterialApp(home: ClubDashboardScreen(initialEvents: [])),
        ),
      );
      expect(find.text('No events yet'), findsOneWidget);
      expect(find.text('Create Your First Event'), findsOneWidget);
    });

    testWidgets('Add Event button opens the form', (tester) async {
      await pumpRoute(
        tester,
        ClubDashboardScreen.routeName,
        auth: FakeAuthService(signedIn: chessClub),
      );
      await tester.tap(find.text('Add Event'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AddEventScreen), findsOneWidget);
    });
  });

  group('Add Event', () {
    // 9:00 today, so a 16:00 start (the picker default) is in the future.
    final now = DateTime(2026, 11, 12, 9);

    Future<void> openForm(WidgetTester tester, ValueChanged<Event?> onDone) =>
        tester.pumpWidget(
          withAuth(
            FakeAuthService(signedIn: chessClub),
            MaterialApp(
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    onDone(
                      await Navigator.of(context).push<Event>(
                        MaterialPageRoute(
                          builder: (_) => AddEventScreen(now: () => now),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

    Future<void> tapPublish(WidgetTester tester) async {
      await tester.tap(find.text('Publish Event'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows required errors on empty submit', (tester) async {
      await openForm(tester, (_) {});
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tapPublish(tester);

      expect(find.text('Event title is required.'), findsOneWidget);
      expect(find.text('Date is required.'), findsOneWidget);
      expect(find.text('Start time is required.'), findsOneWidget);
      expect(find.text('End time is required.'), findsOneWidget);
      expect(find.text('Event Created'), findsNothing);
    });

    testWidgets('valid form shows confirmation and returns the event', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      Event? created;
      await openForm(tester, (event) => created = event);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(field('Event Title'), 'Tree Planting Day');

      // Date picker opens on today; confirm it.
      await tester.tap(field('Date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Time pickers default to 4:00 PM and 6:00 PM.
      await tester.tap(field('Start Time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(field('End Time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(field('Location'), 'North Lawn');
      final dropdown = find.byType(DropdownButtonFormField<EventCategory>);
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Social').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        field('Description'),
        'Help us plant trees around campus.',
      );

      await tapPublish(tester);
      expect(find.text('Event Created'), findsOneWidget);
      await tester.tap(find.text('Back to Dashboard'));
      await tester.pumpAndSettle();

      expect(created, isNotNull);
      expect(created!.title, 'Tree Planting Day');
      expect(created!.category, EventCategory.social);
      expect(created!.organizerName, 'Chess Club');
      expect(created!.startAt, DateTime(2026, 11, 12, 16));
      expect(created!.endAt, DateTime(2026, 11, 12, 18));
    });
  });

  testWidgets('club screens do not overflow on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 568 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    for (final signedIn in [null, chessClub]) {
      for (final route in clubRoutes.keys) {
        await tester.pumpWidget(const SizedBox()); // reset navigator
        await pumpRoute(
          tester,
          route,
          auth: FakeAuthService(signedIn: signedIn),
        );
        expect(tester.takeException(), isNull, reason: '$route $signedIn');
      }
    }
    await tester.pumpWidget(
      withAuth(
        FakeAuthService(signedIn: chessClub),
        const MaterialApp(home: ClubDashboardScreen(initialEvents: [])),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

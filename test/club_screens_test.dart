import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/club/add_event_screen.dart';
import 'package:campusly/screens/club/club_dashboard_screen.dart';
import 'package:campusly/screens/club/club_login_screen.dart';
import 'package:campusly/screens/club/club_signup_screen.dart';
import 'package:campusly/screens/club/verify_email_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/widgets/club_event_card.dart';
import 'package:campusly/widgets/event_poster.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_auth_service.dart';
import 'fakes/fake_event_repository.dart';
import 'package:campusly/widgets/skeleton.dart';

const chessClub = ClubAccount(
  uid: 'uid-chess',
  email: 'chess@university.edu',
  clubName: 'Chess Club',
  emailVerified: true,
);

Event clubEvent({
  String id = 'chess-1',
  String title = 'Chess Tournament',
  String ownerId = 'uid-chess',
  String organizerName = 'Chess Club',
}) => Event(
  id: id,
  title: title,
  description: 'Weekly rapid chess games for all levels.',
  startAt: DateTime(2030, 3, 10, 16),
  endAt: DateTime(2030, 3, 10, 18),
  location: 'FENS G032',
  category: EventCategory.clubs,
  organizerName: organizerName,
  ownerId: ownerId,
);

/// Wraps [app] with the club login state and the events, like main.dart
/// does, but with fakes instead of Firebase.
Widget withAuth(
  FakeAuthService auth,
  Widget app, {
  FakeEventRepository? events,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => ClubAuthProvider(auth)),
    ChangeNotifierProvider(
      create: (_) => EventProvider(events ?? FakeEventRepository()),
    ),
  ],
  child: app,
);

/// Starts on a blank home page and pushes [route] on top of it.
Future<void> pumpRoute(
  WidgetTester tester,
  String route, {
  FakeAuthService? auth,
  FakeEventRepository? events,
}) async {
  await tester.pumpWidget(
    withAuth(
      auth ?? FakeAuthService(),
      events: events,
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
      await pumpRoute(
        tester,
        ClubLoginScreen.routeName,
        auth: auth,
        events: FakeEventRepository([clubEvent()]),
      );
      await tester.enterText(field('Email'), chessClub.email);
      await tester.enterText(field('Password'), 'secret123');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      expect(find.text('Chess Club'), findsOneWidget);
      expect(find.text('Chess Tournament'), findsOneWidget);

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

      // The new account must verify its email before the dashboard opens.
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(find.byType(ClubDashboardScreen), findsNothing);
      expect(find.text('robotics@university.edu'), findsOneWidget);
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
    Future<void> openDashboard(
      WidgetTester tester,
      FakeEventRepository events,
    ) => pumpRoute(
      tester,
      ClubDashboardScreen.routeName,
      auth: FakeAuthService(signedIn: chessClub),
      events: events,
    );

    testWidgets('shows only the club\'s own events', (tester) async {
      await openDashboard(
        tester,
        FakeEventRepository([
          clubEvent(),
          clubEvent(
            id: 'robotics-1',
            title: 'Robot Building Night',
            ownerId: 'uid-robotics',
            organizerName: 'Robotics Club',
          ),
        ]),
      );

      expect(find.text('Chess Tournament'), findsOneWidget);
      expect(find.text('Robot Building Night'), findsNothing);
      expect(find.text('1 event'), findsOneWidget);
    });

    testWidgets('shows a loading indicator before events arrive', (
      tester,
    ) async {
      await tester.pumpWidget(
        withAuth(
          FakeAuthService(signedIn: chessClub),
          events: FakeEventRepository([clubEvent()]),
          const MaterialApp(home: ClubDashboardScreen()),
        ),
      );
      // Placeholder cards shaped like the events, instead of a spinner.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(ClubEventCardSkeleton), findsNWidgets(3));
      expect(find.bySemanticsLabel('Loading your events'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(ClubEventCardSkeleton), findsNothing);
      expect(find.byType(SkeletonPulse), findsNothing);
      expect(find.text('Chess Tournament'), findsOneWidget);
    });

    testWidgets('shows empty state without events', (tester) async {
      await openDashboard(tester, FakeEventRepository());
      expect(find.text('No events yet'), findsOneWidget);
      expect(find.text('Create Your First Event'), findsOneWidget);
    });

    testWidgets('shows an error and loads again after Try Again', (
      tester,
    ) async {
      final events = FakeEventRepository([clubEvent()])
        ..failWith(const DataException('No internet connection.'));
      await openDashboard(tester, events);

      expect(find.text('Could not load your events'), findsOneWidget);
      expect(find.text('No internet connection.'), findsOneWidget);

      events.recover();
      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();
      expect(find.text('Chess Tournament'), findsOneWidget);
    });

    testWidgets('event cards and the event sheet show the poster', (
      tester,
    ) async {
      const poster = 'https://images.example.com/posters/chess.png';
      await openDashboard(
        tester,
        FakeEventRepository([clubEvent().copyWith(imageUrl: poster)]),
      );

      final card = find.byType(ClubEventCard);
      final thumbnail = find.descendant(
        of: card,
        matching: find.byType(EventPoster),
      );
      expect(thumbnail, findsOneWidget);
      expect(tester.widget<EventPoster>(thumbnail).event.imageUrl, poster);

      await tester.tap(find.text('Chess Tournament'));
      await tester.pumpAndSettle();
      expect(find.byType(EventPoster), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Add Event button opens the form', (tester) async {
      await openDashboard(tester, FakeEventRepository([clubEvent()]));
      await tester.tap(find.text('Add Event'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AddEventScreen), findsOneWidget);
    });

    testWidgets('editing an event saves it and updates the list', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final events = FakeEventRepository([clubEvent()]);
      await openDashboard(tester, events);

      await tester.tap(find.text('Chess Tournament'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Event'), findsOneWidget);
      await tester.enterText(field('Event Title'), 'Chess Finals');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Event updated.'), findsOneWidget);
      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      expect(find.text('Chess Finals'), findsOneWidget);
      expect((await events.getEvent('chess-1'))!.title, 'Chess Finals');
    });

    testWidgets('deleting asks first, then removes the event', (tester) async {
      final events = FakeEventRepository([clubEvent()]);
      await openDashboard(tester, events);

      await tester.tap(find.text('Chess Tournament'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete event?'), findsOneWidget);

      // Cancel keeps the event.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await events.getEvent('chess-1'), isNotNull);

      await tester.tap(find.text('Chess Tournament'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('Event deleted.'), findsOneWidget);
      expect(await events.getEvent('chess-1'), isNull);
      expect(find.text('No events yet'), findsOneWidget);
    });
  });

  group('Add Event', () {
    // 9:00 today, so a 16:00 start (the picker default) is in the future.
    final now = DateTime(2026, 11, 12, 9);

    Future<void> openForm(
      WidgetTester tester,
      FakeEventRepository events,
    ) async {
      await tester.pumpWidget(
        withAuth(
          FakeAuthService(signedIn: chessClub),
          events: events,
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => AddEventScreen(now: () => now),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    Future<void> fillValidForm(WidgetTester tester) async {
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
    }

    Future<void> tapPublish(WidgetTester tester) async {
      await tester.tap(find.text('Publish Event'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows required errors on empty submit', (tester) async {
      final events = FakeEventRepository();
      await openForm(tester, events);
      await tapPublish(tester);

      expect(find.text('Event title is required.'), findsOneWidget);
      expect(find.text('Date is required.'), findsOneWidget);
      expect(find.text('Start time is required.'), findsOneWidget);
      expect(find.text('End time is required.'), findsOneWidget);
      expect(find.text('Event Created'), findsNothing);
      expect(await events.watchEvents().first, isEmpty);
    });

    testWidgets('valid form saves the event under the club\'s UID', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final events = FakeEventRepository();
      await openForm(tester, events);
      await fillValidForm(tester);
      await tapPublish(tester);

      expect(find.text('Event Created'), findsOneWidget);
      await tester.tap(find.text('Back to Dashboard'));
      await tester.pumpAndSettle();
      expect(find.byType(AddEventScreen), findsNothing);

      final saved = await events.watchEvents().first;
      expect(saved, hasLength(1));
      final created = saved.single;
      expect(created.title, 'Tree Planting Day');
      expect(created.category, EventCategory.social);
      expect(created.organizerName, 'Chess Club');
      expect(created.ownerId, chessClub.uid);
      expect(created.startAt, DateTime(2026, 11, 12, 16));
      expect(created.endAt, DateTime(2026, 11, 12, 18));
    });

    testWidgets('shows the error when saving fails', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      await openForm(tester, _FailingEventRepository());
      await fillValidForm(tester);
      await tapPublish(tester);

      expect(find.text('No internet connection.'), findsOneWidget);
      expect(find.text('Event Created'), findsNothing);
      expect(find.byType(AddEventScreen), findsOneWidget);
    });
  });

  group('Event poster image URL', () {
    const poster = 'https://images.example.com/posters/chess.png';
    const posterField = 'Poster Image URL (optional)';
    final preview = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics && widget.properties.label == 'Poster preview',
    );
    final now = DateTime(2026, 11, 12, 9);

    Future<void> openForm(
      WidgetTester tester,
      FakeEventRepository events, {
      Event? event,
    }) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        withAuth(
          FakeAuthService(signedIn: chessClub),
          events: events,
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        AddEventScreen(event: event, now: () => now),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    Future<void> enterPoster(WidgetTester tester, String url) async {
      await tester.ensureVisible(field(posterField));
      await tester.enterText(field(posterField), url);
      // The preview follows the field after a short pause.
      await tester.pump(AddEventScreen.previewDelay);
      await tester.pumpAndSettle();
    }

    Future<void> submit(WidgetTester tester, String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Event posterEvent() => clubEvent().copyWith(imageUrl: poster);

    testWidgets('the field is optional and says so', (tester) async {
      await openForm(tester, FakeEventRepository());

      expect(find.text(posterField), findsOneWidget);
      expect(
        find.text('All fields are required unless marked optional.'),
        findsOneWidget,
      );
      expect(preview, findsNothing);
    });

    testWidgets('creating an event saves its poster address', (tester) async {
      final events = FakeEventRepository();
      await openForm(tester, events);
      await tester.enterText(field('Event Title'), 'Tree Planting Day');
      await tester.tap(field('Date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      for (final label in ['Start Time', 'End Time']) {
        await tester.tap(field(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }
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
      await enterPoster(tester, '  $poster ');
      await submit(tester, 'Publish Event');

      expect(find.text('Event Created'), findsOneWidget);
      final created = (await events.watchEvents().first).single;
      expect(created.imageUrl, poster);
    });

    testWidgets('rejects an address that is not https', (tester) async {
      final events = FakeEventRepository([clubEvent()]);
      await openForm(tester, events, event: clubEvent());

      for (final bad in [
        'http://images.example.com/a.png',
        'images.example.com/a.png',
        'https://images.example.com/my poster.png',
      ]) {
        await enterPoster(tester, bad);
        expect(preview, findsNothing, reason: bad);
        await submit(tester, 'Save Changes');
        expect(
          find.text('Image URL must be a web address starting with https://.'),
          findsOneWidget,
          reason: bad,
        );
      }
      await enterPoster(tester, 'https://example.com/${'a' * 2029}');
      await submit(tester, 'Save Changes');
      expect(
        find.text('Image URL must be at most 2048 characters.'),
        findsOneWidget,
      );
      expect((await events.getEvent('chess-1'))!.imageUrl, isNull);
    });

    testWidgets('editing shows the poster and can replace it', (tester) async {
      final events = FakeEventRepository([posterEvent()]);
      await openForm(tester, events, event: posterEvent());

      expect(find.widgetWithText(TextFormField, poster), findsOneWidget);
      expect(preview, findsOneWidget);

      const replacement = 'https://cdn.example.org/new-poster.jpg';
      await enterPoster(tester, replacement);
      await submit(tester, 'Save Changes');

      expect((await events.getEvent('chess-1'))!.imageUrl, replacement);
    });

    testWidgets('Remove image clears the poster on save', (tester) async {
      final events = FakeEventRepository([
        posterEvent().copyWith(imagePathOrUrl: 'assets/old.png'),
      ]);
      await openForm(
        tester,
        events,
        event: (await events.getEvent('chess-1'))!,
      );

      await tester.ensureVisible(find.text('Remove image'));
      await tester.tap(find.text('Remove image'));
      await tester.pumpAndSettle();
      expect(preview, findsNothing);
      expect(find.widgetWithText(TextFormField, poster), findsNothing);
      await submit(tester, 'Save Changes');

      final saved = (await events.getEvent('chess-1'))!;
      expect(saved.imageUrl, isNull);
      // The older image field is kept as it was.
      expect(saved.imagePathOrUrl, 'assets/old.png');
    });

    testWidgets('the clear button empties the field', (tester) async {
      final events = FakeEventRepository([posterEvent()]);
      await openForm(tester, events, event: posterEvent());

      await tester.ensureVisible(find.byTooltip('Clear image URL'));
      await tester.tap(find.byTooltip('Clear image URL'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Clear image URL'), findsNothing);
      await submit(tester, 'Save Changes');

      expect((await events.getEvent('chess-1'))!.imageUrl, isNull);
    });

    testWidgets('the preview shows loading, then a broken link message', (
      tester,
    ) async {
      final events = FakeEventRepository([clubEvent()]);
      await openForm(tester, events, event: clubEvent());

      await tester.ensureVisible(field(posterField));
      await tester.enterText(field(posterField), poster);
      await tester.pump();
      // No preview until typing pauses.
      expect(find.text('Loading preview...'), findsNothing);
      await tester.pump(AddEventScreen.previewDelay);
      expect(find.text('Loading preview...'), findsOneWidget);

      // Images cannot load in widget tests, like a broken link.
      await tester.pumpAndSettle();
      expect(find.text('Image did not load'), findsOneWidget);
      // Replace and Remove stay available on a broken link.
      expect(find.text('Replace image'), findsOneWidget);
      expect(find.text('Remove image'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // A broken image does not stop the event from saving.
      await submit(tester, 'Save Changes');
      expect((await events.getEvent('chess-1'))!.imageUrl, poster);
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
          events: FakeEventRepository([clubEvent()]),
        );
        expect(tester.takeException(), isNull, reason: '$route $signedIn');
      }
    }
    await tester.pumpWidget(
      withAuth(
        FakeAuthService(signedIn: chessClub),
        const MaterialApp(home: ClubDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

/// Fails every save, like Firestore without a connection.
class _FailingEventRepository extends FakeEventRepository {
  @override
  Future<String> createEvent(Event event) async =>
      throw const DataException('No internet connection.');
}

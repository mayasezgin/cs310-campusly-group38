import 'package:campusly/models/user_profile.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/club/account_profile_screen.dart';
import 'package:campusly/screens/club/club_login_screen.dart';
import 'package:campusly/screens/club/club_signup_screen.dart';
import 'package:campusly/screens/club/verify_email_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/widgets/auth_page.dart';
import 'package:campusly/widgets/campusly_wordmark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_event_repository.dart';

/// Opens [route] from a blank page on a screen of [size] logical pixels.
/// The account screens are reached through the login route, which shows
/// the right one for [auth]'s account.
Future<void> pumpRoute(
  WidgetTester tester, {
  FakeAuthService? auth,
  String route = ClubLoginScreen.routeName,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ClubAuthProvider(auth ?? FakeAuthService()),
        ),
        ChangeNotifierProvider(
          create: (_) => EventProvider(FakeEventRepository()),
        ),
      ],
      child: MaterialApp(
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

/// The account type card with [label].
Finder roleCard(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;

bool isChosen(WidgetTester tester, String label) => find
    .descendant(of: roleCard(label), matching: find.byIcon(Icons.check_circle))
    .evaluate()
    .isNotEmpty;

Future<void> openSignUp(WidgetTester tester, {Size? size}) async {
  await pumpRoute(tester, size: size ?? const Size(390, 844));
  await tester.ensureVisible(find.text('Sign Up'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign Up'));
  await tester.pumpAndSettle();
  expect(find.byType(ClubSignUpScreen), findsOneWidget);
}

void main() {
  group('Login', () {
    testWidgets('shows the wordmark and a simple form', (tester) async {
      await pumpRoute(tester);

      expect(find.byType(CampuslyWordmark), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
      // The old app bar title and info box are gone.
      expect(find.text('Home'), findsNothing);
      expect(find.text('No account needed to browse'), findsNothing);
      // Email, password and the button fit without scrolling.
      expect(find.text('Log In').hitTestable(), findsOneWidget);
    });

    testWidgets('on a tablet the form is centered at a readable width', (
      tester,
    ) async {
      await pumpRoute(tester, size: const Size(1280, 900));

      final email = tester.getRect(field('Email'));
      expect(email.width, lessThanOrEqualTo(AuthPage.maxWidth));
      expect(email.center.dx, closeTo(640, 1));
    });
  });

  group('Sign Up', () {
    testWidgets('the role cards switch between club and student', (
      tester,
    ) async {
      await openSignUp(tester);

      expect(isChosen(tester, 'Club'), isTrue);
      expect(isChosen(tester, 'Student'), isFalse);
      expect(find.text('Club Name'), findsOneWidget);

      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();
      expect(isChosen(tester, 'Student'), isTrue);
      expect(isChosen(tester, 'Club'), isFalse);
      expect(find.text('Full Name'), findsOneWidget);
      expect(
        find.text('Your name will be shown on your community posts.'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.text('Student')),
        isSemantics(isSelected: true),
      );
    });

    testWidgets('a student signs up and is asked to verify', (tester) async {
      await openSignUp(tester);

      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Full Name'), 'Deniz Acar');
      await tester.enterText(field('Email'), 'deniz@university.edu');
      await tester.enterText(field('Password'), 'password1');
      await tester.enterText(field('Confirm Password'), 'password1');
      final submit = find.widgetWithText(FilledButton, 'Sign Up');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Account Created'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(find.textContaining('Community'), findsOneWidget);
      final account = Provider.of<ClubAuthProvider>(
        tester.element(find.byType(MaterialApp)),
        listen: false,
      ).account!;
      expect(account.role, UserRole.student);
      expect(account.name, 'Deniz Acar');
    });

    testWidgets('a small phone with large text stacks the role cards', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openSignUp(tester, size: const Size(320, 568));
      expect(tester.takeException(), isNull);

      final student = tester.getRect(roleCard('Student'));
      final club = tester.getRect(roleCard('Club'));
      expect(student.left, club.left);
      expect(student.bottom, lessThan(club.top));

      final submit = find.widgetWithText(FilledButton, 'Sign Up');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      expect(submit.hitTestable(), findsOneWidget);
    });

    testWidgets('on a phone the role cards sit side by side', (tester) async {
      await openSignUp(tester);
      final student = tester.getRect(roleCard('Student'));
      final club = tester.getRect(roleCard('Club'));
      expect(student.top, club.top);
      expect(student.height, club.height);
    });
  });

  group('Verify email', () {
    testWidgets('a student sees why to verify, with one resend button', (
      tester,
    ) async {
      await pumpRoute(
        tester,
        auth: FakeAuthService(signedIn: unverifiedStudent),
      );

      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(find.byType(CampuslyWordmark), findsOneWidget);
      expect(find.text(unverifiedStudent.email), findsOneWidget);
      expect(find.textContaining('Community'), findsOneWidget);
      expect(find.textContaining('Club Dashboard'), findsNothing);
      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
    });
  });

  group('Complete profile', () {
    testWidgets('asks for the account type and checks the name', (
      tester,
    ) async {
      await pumpRoute(tester, auth: FakeAuthService(signedIn: legacyClub));

      expect(find.byType(AccountProfileScreen), findsOneWidget);
      expect(find.text('Complete your profile'), findsOneWidget);
      expect(isChosen(tester, 'Club'), isTrue);
      expect(find.widgetWithText(TextFormField, 'Chess Club'), findsOneWidget);

      await tester.enterText(field('Club Name'), 'Ch');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a name between 3 and 60 characters.'),
        findsOneWidget,
      );
    });
  });
}

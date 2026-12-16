import 'dart:async';

import 'package:campusly/models/club_account.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/club/add_event_screen.dart';
import 'package:campusly/screens/club/club_dashboard_screen.dart';
import 'package:campusly/screens/club/club_login_screen.dart';
import 'package:campusly/screens/club/verify_email_screen.dart';
import 'package:campusly/services/auth_service.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_auth_service.dart';
import 'fakes/fake_event_repository.dart';

/// An existing account that has never verified its email.
const photoClub = ClubAccount(
  uid: 'uid-photo',
  email: 'photo@university.edu',
  clubName: 'Photo Club',
  emailVerified: false,
);

const resendLabel = 'Resend Verification Email';
const checkLabel = "I've Verified My Email";

/// The time the auth provider sees; tests move it forward.
late DateTime now;

/// Starts on a blank home page with the club routes, and opens [route].
Future<void> pumpClubRoute(
  WidgetTester tester,
  FakeAuthService auth, {
  String route = ClubLoginScreen.routeName,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ClubAuthProvider(auth, clock: () => now),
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

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

bool isResendEnabled(WidgetTester tester) =>
    tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed !=
    null;

Future<void> signUp(WidgetTester tester, FakeAuthService auth) async {
  await pumpClubRoute(tester, auth);
  await tester.tap(find.text('Sign Up'));
  await tester.pumpAndSettle();
  await tester.enterText(field('Club Name'), 'Robotics Club');
  await tester.enterText(field('Email'), 'robotics@university.edu');
  await tester.enterText(field('Password'), 'password1');
  await tester.enterText(field('Confirm Password'), 'password1');
  final submit = find.widgetWithText(FilledButton, 'Sign Up');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

/// Moves the app to the background and back, like a visit to the email app.
/// With [settle] false it doesn't wait for animations, such as a spinner.
Future<void> returnToApp(WidgetTester tester, {bool settle = true}) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

void main() {
  setUp(() => now = DateTime(2026, 12, 16, 10));

  group('After sign-up', () {
    testWidgets('sends the email and shows the verification screen', (
      tester,
    ) async {
      final auth = FakeAuthService();
      await signUp(tester, auth);

      expect(find.text('Account Created'), findsOneWidget);
      expect(
        find.textContaining(
          'We sent a verification link to robotics@university.edu.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(auth.sentVerificationEmails, ['robotics@university.edu']);
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(find.byType(ClubDashboardScreen), findsNothing);
      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text('robotics@university.edu'), findsOneWidget);
      expect(find.textContaining('check your spam'), findsOneWidget);
      expect(
        find.text('Verification email sent to robotics@university.edu.'),
        findsOneWidget,
      );
      expect(find.text(checkLabel), findsOneWidget);
      expect(find.text('Log Out'), findsOneWidget);
      // The sign-up email starts the cooldown.
      expect(isResendEnabled(tester), isFalse);
      expect(
        find.text('You can request another email in 60 seconds.'),
        findsOneWidget,
      );
    });

    testWidgets('keeps the account and offers a retry when the email fails', (
      tester,
    ) async {
      final auth = FakeAuthService()
        ..sendVerificationError = AuthException(
          authErrorMessage('network-request-failed'),
          code: 'network-request-failed',
        );
      await signUp(tester, auth);

      expect(
        find.textContaining("We couldn't send the verification email."),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(
        find.textContaining(
          "We couldn't send the verification email. No internet connection.",
        ),
        findsOneWidget,
      );
      expect(isResendEnabled(tester), isTrue);

      auth.sendVerificationError = null;
      await tapButton(tester, resendLabel);

      expect(
        find.text(
          'A new verification email was sent to robotics@university.edu.',
        ),
        findsOneWidget,
      );
      expect(auth.sentVerificationEmails, ['robotics@university.edu']);
      expect(auth.signUpCount, 1);
    });
  });

  group('Login', () {
    testWidgets('an unverified account sees the verification screen', (
      tester,
    ) async {
      final auth = FakeAuthService()..addAccount(photoClub, 'secret123');
      await pumpClubRoute(tester, auth);

      await tester.enterText(field('Email'), photoClub.email);
      await tester.enterText(field('Password'), 'secret123');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(find.byType(ClubDashboardScreen), findsNothing);
      expect(find.text(photoClub.email), findsOneWidget);
      // Nothing was sent yet, so it can be requested right away.
      expect(auth.sentVerificationEmails, isEmpty);
      expect(isResendEnabled(tester), isTrue);
    });

    testWidgets('an unverified session reopens on the verification screen, '
        'also for protected routes', (tester) async {
      for (final route in [
        ClubLoginScreen.routeName,
        ClubDashboardScreen.routeName,
        AddEventScreen.routeName,
      ]) {
        await tester.pumpWidget(const SizedBox());
        await pumpClubRoute(
          tester,
          FakeAuthService(signedIn: photoClub),
          route: route,
        );

        expect(find.byType(VerifyEmailScreen), findsOneWidget, reason: route);
        expect(find.byType(ClubDashboardScreen), findsNothing, reason: route);
        expect(find.byType(AddEventScreen), findsNothing, reason: route);
      }
    });
  });

  group('Verification screen', () {
    late FakeAuthService auth;

    Future<void> openVerification(WidgetTester tester) async {
      auth = FakeAuthService(signedIn: photoClub);
      await pumpClubRoute(tester, auth);
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
    }

    testWidgets('resends the email, then waits 60 seconds', (tester) async {
      await openVerification(tester);

      await tapButton(tester, resendLabel);
      expect(
        find.text('A new verification email was sent to photo@university.edu.'),
        findsOneWidget,
      );
      expect(auth.sentVerificationEmails, [photoClub.email]);
      expect(isResendEnabled(tester), isFalse);
      expect(
        find.text('You can request another email in 60 seconds.'),
        findsOneWidget,
      );

      now = now.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text('You can request another email in 30 seconds.'),
        findsOneWidget,
      );

      now = now.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.textContaining('You can request another email'),
        findsNothing,
      );
      expect(isResendEnabled(tester), isTrue);

      await tapButton(tester, resendLabel);
      expect(auth.sentVerificationEmails, hasLength(2));
    });

    testWidgets('explains a rate-limit error', (tester) async {
      await openVerification(tester);
      auth.sendVerificationError = AuthException(
        verificationEmailErrorMessage(AuthException.tooManyRequests),
        code: AuthException.tooManyRequests,
      );

      await tapButton(tester, resendLabel);

      expect(
        find.textContaining('Too many verification emails were requested.'),
        findsOneWidget,
      );
      expect(isResendEnabled(tester), isFalse);
      expect(auth.sentVerificationEmails, isEmpty);
    });

    testWidgets("I've Verified My Email checks the status and opens the "
        'dashboard once verified', (tester) async {
      await openVerification(tester);

      await tapButton(tester, checkLabel);
      expect(find.textContaining("Your email isn't verified yet."), findsOne);
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(auth.tokenRefreshCount, 0);

      auth.verifyEmail(photoClub.email);
      await tapButton(tester, checkLabel);

      expect(find.byType(VerifyEmailScreen), findsNothing);
      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      expect(find.text('Photo Club'), findsOneWidget);
      expect(find.text('Your email has been verified.'), findsOneWidget);
      expect(auth.tokenRefreshCount, 1);
    });

    testWidgets('shows an error when the check fails', (tester) async {
      await openVerification(tester);
      auth.reloadError = AuthException(
        authErrorMessage('network-request-failed'),
      );

      await tapButton(tester, checkLabel);

      expect(find.textContaining('No internet connection.'), findsOneWidget);
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
    });

    testWidgets('checks on open and when returning to the app', (tester) async {
      await openVerification(tester);
      expect(auth.reloadCount, 1);

      auth.verifyEmail(photoClub.email);
      await returnToApp(tester);

      expect(auth.reloadCount, 2);
      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      expect(find.byType(VerifyEmailScreen), findsNothing);
      // A quiet check: no messages.
      expect(find.text('Your email has been verified.'), findsNothing);
    });

    testWidgets('a tap and a return to the app share one request', (
      tester,
    ) async {
      await openVerification(tester);
      auth.verifyEmail(photoClub.email);
      auth.reloadGate = Completer<void>();

      await tester.tap(find.text(checkLabel));
      await tester.pump();
      // The button shows a spinner and ignores more taps.
      expect(find.text(checkLabel), findsNothing);
      await tester.tap(find.byType(FilledButton));
      await returnToApp(tester, settle: false);
      expect(auth.reloadCount, 2);

      auth.reloadGate!.complete();
      await tester.pumpAndSettle();

      expect(auth.reloadCount, 2);
      expect(auth.tokenRefreshCount, 1);
      expect(find.byType(ClubDashboardScreen), findsOneWidget);
    });

    testWidgets('Log Out returns to Club Login', (tester) async {
      await openVerification(tester);

      await tapButton(tester, 'Log Out');

      expect(find.byType(ClubLoginScreen), findsOneWidget);
      expect(find.byType(VerifyEmailScreen), findsNothing);
      expect(find.text('You have been logged out.'), findsOneWidget);
      expect(auth.currentAccount, isNull);
    });

    testWidgets('does not overflow on a small phone', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await openVerification(tester);
      auth.sendVerificationError = AuthException(
        verificationEmailErrorMessage(AuthException.tooManyRequests),
        code: AuthException.tooManyRequests,
      );
      await tapButton(tester, resendLabel);

      expect(tester.takeException(), isNull);
    });
  });
}

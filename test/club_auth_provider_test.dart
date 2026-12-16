import 'dart:async';

import 'package:campusly/models/club_account.dart';
import 'package:campusly/services/auth_service.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_auth_service.dart';

const chessClub = ClubAccount(
  uid: 'uid-chess',
  email: 'chess@university.edu',
  clubName: 'Chess Club',
  emailVerified: true,
);

/// An existing account that has never verified its email.
const photoClub = ClubAccount(
  uid: 'uid-photo',
  email: 'photo@university.edu',
  clubName: 'Photo Club',
  emailVerified: false,
);

void main() {
  group('ClubAuthProvider', () {
    test('starts signed in when an account is saved on the device', () {
      final auth = ClubAuthProvider(FakeAuthService(signedIn: chessClub));
      addTearDown(auth.dispose);
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.account?.clubName, 'Chess Club');
    });

    test('follows sign-up and logout', () async {
      final auth = ClubAuthProvider(FakeAuthService());
      addTearDown(auth.dispose);
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedOut);

      await auth.signUp(
        clubName: 'Robotics Club',
        email: 'robotics@university.edu',
        password: 'password1',
      );
      await pumpEventQueue();
      // Signed in, but locked until the email is verified.
      expect(auth.status, AuthStatus.emailNotVerified);
      expect(auth.account?.clubName, 'Robotics Club');
      expect(auth.isBusy, isFalse);

      await auth.signOut();
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.account, isNull);
    });

    test('passes on readable errors and stays signed out', () async {
      final auth = ClubAuthProvider(FakeAuthService());
      addTearDown(auth.dispose);
      await expectLater(
        auth.signIn(email: 'nobody@university.edu', password: 'whatever'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Incorrect email or password.',
          ),
        ),
      );
      expect(auth.isBusy, isFalse);
      expect(auth.isSignedIn, isFalse);
    });
  });

  group('Email verification', () {
    late FakeAuthService service;
    late ClubAuthProvider auth;
    late DateTime now;

    ClubAuthProvider createAuth([FakeAuthService? fake]) {
      service = fake ?? FakeAuthService();
      now = DateTime(2026, 12, 16, 10);
      auth = ClubAuthProvider(service, clock: () => now);
      addTearDown(auth.dispose);
      return auth;
    }

    Future<void> signUpRobotics() => auth.signUp(
      clubName: 'Robotics Club',
      email: 'robotics@university.edu',
      password: 'password1',
    );

    test(
      'sign-up sends a verification email and locks the dashboard',
      () async {
        createAuth();
        await signUpRobotics();
        await pumpEventQueue();

        expect(service.sentVerificationEmails, ['robotics@university.edu']);
        expect(auth.status, AuthStatus.emailNotVerified);
        expect(auth.needsEmailVerification, isTrue);
        expect(auth.isSignedIn, isFalse);
        expect(auth.verificationEmailSent, isTrue);
        expect(auth.verificationEmailError, isNull);
        expect(auth.resendCooldownRemaining, ClubAuthProvider.resendCooldown);
      },
    );

    test('keeps the new account when the email fails, then resends', () async {
      createAuth();
      service.sendVerificationError = AuthException(
        authErrorMessage('network-request-failed'),
        code: 'network-request-failed',
      );

      // Doesn't throw: the account exists, so the club must not sign up again.
      await signUpRobotics();
      await pumpEventQueue();

      expect(service.signUpCount, 1);
      expect(service.sentVerificationEmails, isEmpty);
      expect(auth.status, AuthStatus.emailNotVerified);
      expect(auth.account?.email, 'robotics@university.edu');
      expect(auth.verificationEmailSent, isFalse);
      expect(auth.verificationEmailError, contains('No internet connection'));
      expect(auth.canResendVerificationEmail, isTrue);

      service.sendVerificationError = null;
      expect(await auth.resendVerificationEmail(), isTrue);
      expect(service.sentVerificationEmails, ['robotics@university.edu']);
      expect(auth.verificationEmailError, isNull);
      expect(service.signUpCount, 1);
    });

    test('an unverified account needs verification after login', () async {
      createAuth(FakeAuthService()..addAccount(photoClub, 'secret123'));
      await auth.signIn(email: photoClub.email, password: 'secret123');
      await pumpEventQueue();

      expect(auth.status, AuthStatus.emailNotVerified);
      expect(auth.account?.uid, 'uid-photo');
      // Nothing is sent by itself, but the club can request an email.
      expect(service.sentVerificationEmails, isEmpty);
      expect(auth.canResendVerificationEmail, isTrue);
    });

    test('a verified account opens the dashboard after login', () async {
      createAuth(FakeAuthService()..addAccount(chessClub, 'secret123'));
      await auth.signIn(email: chessClub.email, password: 'secret123');
      await pumpEventQueue();

      expect(auth.status, AuthStatus.signedIn);
      expect(auth.needsEmailVerification, isFalse);
      expect(auth.canResendVerificationEmail, isFalse);
    });

    test(
      'an email verified while logged out counts at the next login',
      () async {
        createAuth(FakeAuthService()..addAccount(photoClub, 'secret123'));
        service.verifyEmail(photoClub.email);

        await auth.signIn(email: photoClub.email, password: 'secret123');
        await pumpEventQueue();

        expect(auth.status, AuthStatus.signedIn);
      },
    );

    test('resending waits 60 seconds between emails', () async {
      createAuth(FakeAuthService(signedIn: photoClub));

      expect(await auth.resendVerificationEmail(), isTrue);
      expect(auth.resendCooldownRemaining, const Duration(seconds: 60));
      expect(auth.canResendVerificationEmail, isFalse);

      now = now.add(const Duration(seconds: 59));
      expect(auth.resendCooldownRemaining, const Duration(seconds: 1));
      expect(await auth.resendVerificationEmail(), isFalse);
      expect(service.sentVerificationEmails, hasLength(1));

      now = now.add(const Duration(seconds: 1));
      expect(auth.canResendVerificationEmail, isTrue);
      expect(await auth.resendVerificationEmail(), isTrue);
      expect(service.sentVerificationEmails, hasLength(2));
    });

    test('a second tap while sending sends nothing', () async {
      createAuth(FakeAuthService(signedIn: photoClub));

      final first = auth.resendVerificationEmail();
      expect(auth.isSendingVerificationEmail, isTrue);
      expect(await auth.resendVerificationEmail(), isFalse);
      expect(await first, isTrue);

      expect(service.sentVerificationEmails, hasLength(1));
      expect(auth.isSendingVerificationEmail, isFalse);
    });

    test(
      'a rate-limit error explains itself and starts the cooldown',
      () async {
        createAuth(FakeAuthService(signedIn: photoClub));
        service.sendVerificationError = AuthException(
          verificationEmailErrorMessage(AuthException.tooManyRequests),
          code: AuthException.tooManyRequests,
        );

        await expectLater(
          auth.resendVerificationEmail(),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              startsWith('Too many verification emails were requested.'),
            ),
          ),
        );
        expect(auth.isSendingVerificationEmail, isFalse);
        expect(auth.resendCooldownRemaining, ClubAuthProvider.resendCooldown);
        expect(service.sentVerificationEmails, isEmpty);
      },
    );

    test('checking reloads the account, refreshes the token and unlocks the '
        'dashboard', () async {
      createAuth(FakeAuthService(signedIn: photoClub));

      expect(await auth.checkEmailVerified(), isFalse);
      expect(auth.status, AuthStatus.emailNotVerified);
      expect(service.tokenRefreshCount, 0);

      service.verifyEmail(photoClub.email);
      expect(await auth.checkEmailVerified(), isTrue);
      expect(service.reloadCount, 2);
      expect(service.tokenRefreshCount, 1);
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.account?.emailVerified, isTrue);
      expect(auth.account?.uid, 'uid-photo');
      expect(auth.isCheckingEmailVerification, isFalse);

      // An update from before the reload that arrives late changes nothing.
      service.sendLateAccountEvent(photoClub);
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedIn);
    });

    test('checks at the same time share one request', () async {
      createAuth(FakeAuthService(signedIn: photoClub));
      service.verifyEmail(photoClub.email);
      service.reloadGate = Completer<void>();
      var notifications = 0;
      auth.addListener(() => notifications++);

      final tap = auth.checkEmailVerified();
      final appResumed = auth.checkEmailVerified();
      expect(auth.isCheckingEmailVerification, isTrue);

      service.reloadGate!.complete();
      expect(await tap, isTrue);
      expect(await appResumed, isTrue);
      expect(service.reloadCount, 1);
      expect(service.tokenRefreshCount, 1);
      expect(auth.isCheckingEmailVerification, isFalse);
      expect(notifications, greaterThanOrEqualTo(2));
    });

    test('ignores a check that ends after logout', () async {
      createAuth(FakeAuthService(signedIn: photoClub));
      service.verifyEmail(photoClub.email);
      service.reloadGate = Completer<void>();

      final check = auth.checkEmailVerified();
      await auth.signOut();
      await pumpEventQueue();
      service.reloadGate!.complete();

      expect(await check, isFalse);
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.account, isNull);
    });

    test('a failed check throws and keeps the dashboard locked', () async {
      createAuth(FakeAuthService(signedIn: photoClub));
      service.reloadError = AuthException(
        authErrorMessage('network-request-failed'),
      );

      await expectLater(
        auth.checkEmailVerified(),
        throwsA(isA<AuthException>()),
      );
      expect(auth.status, AuthStatus.emailNotVerified);
      expect(auth.isCheckingEmailVerification, isFalse);
    });

    test('a saved session restarts in the right state', () {
      final unverified = ClubAuthProvider(FakeAuthService(signedIn: photoClub));
      addTearDown(unverified.dispose);
      expect(unverified.status, AuthStatus.emailNotVerified);
      expect(unverified.account?.email, photoClub.email);

      final verified = ClubAuthProvider(FakeAuthService(signedIn: chessClub));
      addTearDown(verified.dispose);
      expect(verified.status, AuthStatus.signedIn);
    });

    test('logout clears the verification state', () async {
      createAuth();
      await signUpRobotics();
      await auth.signOut();
      await pumpEventQueue();

      expect(auth.status, AuthStatus.signedOut);
      expect(auth.verificationEmailSent, isFalse);
      expect(auth.resendCooldownRemaining, Duration.zero);
      expect(auth.canResendVerificationEmail, isFalse);
    });
  });

  test('verification email errors have readable messages', () {
    expect(
      verificationEmailErrorMessage('too-many-requests'),
      'Too many verification emails were requested. Please wait a few '
      'minutes and try again.',
    );
    expect(
      verificationEmailErrorMessage('network-request-failed'),
      authErrorMessage('network-request-failed'),
    );
  });

  test('authErrorMessage covers the common Firebase errors', () {
    expect(authErrorMessage('wrong-password'), 'Incorrect email or password.');
    expect(
      authErrorMessage('invalid-credential'),
      'Incorrect email or password.',
    );
    expect(
      authErrorMessage('email-already-in-use'),
      'An account already exists for this email.',
    );
    expect(
      authErrorMessage('weak-password'),
      'This password is too weak. Try a longer one.',
    );
    expect(
      authErrorMessage('network-request-failed'),
      contains('No internet connection'),
    );
    expect(
      authErrorMessage('something-new'),
      'Something went wrong. Please try again.',
    );
  });
}

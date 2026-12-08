import 'package:campusly/models/club_account.dart';
import 'package:campusly/services/auth_service.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_auth_service.dart';

const chessClub = ClubAccount(
  uid: 'uid-chess',
  email: 'chess@university.edu',
  clubName: 'Chess Club',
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
      expect(auth.status, AuthStatus.signedIn);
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

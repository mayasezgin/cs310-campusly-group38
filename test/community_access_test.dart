import 'package:campusly/models/club_account.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_access.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';

void main() {
  group('communityAccessError', () {
    test('allows only verified students', () {
      expect(communityAccessError(studentAda), isNull);

      expect(communityAccessError(null)?.code, 'unauthenticated');
      expect(communityAccessError(roboticsClub)?.code, 'permission-denied');
      expect(communityAccessError(legacyClub)?.code, 'permission-denied');
      expect(
        communityAccessError(unverifiedStudent)?.message,
        'Verify your email address to continue.',
      );
    });
  });

  test('compareNewestFirst puts pending writes first', () {
    final times = <DateTime?>[
      DateTime(2026, 12, 1),
      null,
      DateTime(2026, 12, 3),
      DateTime(2026, 12, 2),
    ]..sort(compareNewestFirst);

    expect(times, [
      null,
      DateTime(2026, 12, 3),
      DateTime(2026, 12, 2),
      DateTime(2026, 12, 1),
    ]);
  });

  group('ClubAuthProvider roles', () {
    ClubAuthProvider signedInAs(ClubAccount account) {
      final auth = ClubAuthProvider(FakeAuthService(signedIn: account));
      addTearDown(auth.dispose);
      return auth;
    }

    test('a verified student posts in the Community but cannot manage '
        'events', () {
      final auth = signedInAs(studentAda);
      expect(auth.canPostCommunity, isTrue);
      expect(auth.canManageEvents, isFalse);
    });

    test('a verified club manages events but cannot post in the '
        'Community', () {
      final auth = signedInAs(roboticsClub);
      expect(auth.canManageEvents, isTrue);
      expect(auth.canPostCommunity, isFalse);
    });

    test('an account without a profile does neither until it picks a '
        'role', () {
      final auth = signedInAs(legacyClub);
      expect(auth.account?.needsProfile, isTrue);
      expect(auth.canManageEvents, isFalse);
      expect(auth.canPostCommunity, isFalse);
    });

    test('an unverified student cannot post yet', () {
      final auth = signedInAs(unverifiedStudent);
      expect(auth.needsEmailVerification, isTrue);
      expect(auth.canPostCommunity, isFalse);
    });

    test('club accounts created without a role stay clubs', () {
      // Code written before roles existed builds ClubAccount without one.
      const account = ClubAccount(
        uid: 'uid-chess',
        email: 'chess@university.edu',
        clubName: 'Chess Club',
        emailVerified: true,
      );
      expect(account.isClub, isTrue);
      expect(signedInAs(account).canManageEvents, isTrue);
    });
  });
}

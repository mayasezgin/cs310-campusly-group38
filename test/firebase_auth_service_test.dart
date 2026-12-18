import 'dart:async';

import 'package:campusly/models/user_profile.dart';
import 'package:campusly/repositories/user_profile_repository.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/club/club_dashboard_screen.dart';
import 'package:campusly/screens/club/club_login_screen.dart';
import 'package:campusly/services/auth_service.dart';
import 'package:campusly/services/firebase_auth_service.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'club_screens_test.dart' show field;
import 'fakes/fake_event_repository.dart';

// FirebaseAuthService with stand-ins for Firebase Authentication and the
// users collection, to check how it reads profiles. Only the members the
// service uses are implemented; anything else throws.

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  String? get email => '$uid@university.edu';

  @override
  String? get displayName => 'Chess Club';

  @override
  bool get emailVerified => true;

  @override
  Future<void> reload() async {}

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'token';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCredential implements UserCredential {
  _FakeCredential(this.user);

  @override
  final User? user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirebaseAuth implements FirebaseAuth {
  final _users = <String, _FakeUser>{};
  final _changes = StreamController<User?>.broadcast();

  @override
  User? currentUser;

  void addUser(String uid) => _users['$uid@university.edu'] = _FakeUser(uid);

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final user = _users[email];
    if (user == null) throw FirebaseAuthException(code: 'invalid-credential');
    currentUser = user;
    _changes.add(user);
    return _FakeCredential(user);
  }

  // Like Firebase, emits the signed-in user on listen, then every change.
  @override
  Stream<User?> userChanges() async* {
    yield currentUser;
    yield* _changes.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// users/{uid} documents, decoded like FirestoreUserProfileRepository does.
class _FakeProfiles implements UserProfileRepository {
  final docs = <String, Map<String, dynamic>>{};

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final data = docs[uid];
    if (data == null) return null;
    final profile = UserProfile.fromMap(data);
    if (profile.uid != uid) throw const FormatException('Invalid profile UID.');
    return profile;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _uid = 'club-legacy';
const _email = '$_uid@university.edu';

/// Profiles an admin might type by hand in the Firebase Console.
final malformedProfiles = <String, Map<String, dynamic>>{
  'a uid that does not match the document ID': {
    'uid': 'someone-else',
    'name': 'Chess Club',
    'role': 'club',
  },
  'a role in the wrong case': {
    'uid': _uid,
    'name': 'Chess Club',
    'role': 'Club',
  },
  'a missing name': {'uid': _uid, 'role': 'club'},
  'an empty name': {'uid': _uid, 'name': ' ', 'role': 'club'},
};

Matcher get throwsInvalidProfile => throwsA(
  isA<AuthException>()
      .having((e) => e.code, 'code', AuthException.invalidProfile)
      .having(
        (e) => e.message,
        'message',
        'Your account profile could not be read. '
            'Please contact the Campusly team.',
      ),
);

void main() {
  late _FakeFirebaseAuth firebaseAuth;
  late _FakeProfiles profiles;
  late FirebaseAuthService service;

  setUp(() {
    firebaseAuth = _FakeFirebaseAuth()..addUser(_uid);
    profiles = _FakeProfiles();
    service = FirebaseAuthService(auth: firebaseAuth, profiles: profiles);
  });

  group('signIn', () {
    test('loads a valid club profile', () async {
      profiles.docs[_uid] = {'uid': _uid, 'name': 'Chess Club', 'role': 'club'};

      await service.signIn(email: _email, password: 'secret123');

      expect(service.currentAccount?.role, UserRole.club);
      expect(service.currentAccount?.name, 'Chess Club');
    });

    test('an account without a profile has to pick a role', () async {
      await service.signIn(email: _email, password: 'secret123');

      expect(service.currentAccount?.needsProfile, isTrue);
      expect(service.currentAccount?.name, 'Chess Club');
    });

    for (final MapEntry(key: problem, value: doc)
        in malformedProfiles.entries) {
      test('a profile with $problem gives a readable error', () async {
        profiles.docs[_uid] = doc;

        await expectLater(
          service.signIn(email: _email, password: 'secret123'),
          throwsInvalidProfile,
        );
        expect(service.currentAccount, isNull);
      });
    }

    test('a wrong password still gives the usual error', () async {
      await expectLater(
        service.signIn(email: 'nobody@university.edu', password: 'x'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Incorrect email or password.',
          ),
        ),
      );
    });
  });

  test('reloadAccount reports a profile that became malformed', () async {
    profiles.docs[_uid] = {'uid': _uid, 'name': 'Chess Club', 'role': 'club'};
    await service.signIn(email: _email, password: 'secret123');

    profiles.docs[_uid] = {'uid': _uid, 'name': 'Chess Club', 'role': 'admin'};

    await expectLater(service.reloadAccount(), throwsInvalidProfile);
  });

  test(
    'accountChanges reports a malformed profile as an AuthException',
    () async {
      profiles.docs[_uid] = malformedProfiles.values.first;
      firebaseAuth.currentUser = _FakeUser(_uid);

      await expectLater(
        service.accountChanges,
        emitsError(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AuthException.invalidProfile,
          ),
        ),
      );
    },
  );

  testWidgets('the login screen shows the message and stays on login', (
    tester,
  ) async {
    profiles.docs[_uid] = malformedProfiles.values.first;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ClubAuthProvider(service)),
          ChangeNotifierProvider(
            create: (_) => EventProvider(FakeEventRepository()),
          ),
        ],
        child: MaterialApp(
          routes: clubRoutes,
          initialRoute: ClubLoginScreen.routeName,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(field('Email'), _email);
    await tester.enterText(field('Password'), 'secret123');
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Your account profile could not be read. '
        'Please contact the Campusly team.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ClubLoginScreen), findsOneWidget);
    expect(find.byType(ClubDashboardScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

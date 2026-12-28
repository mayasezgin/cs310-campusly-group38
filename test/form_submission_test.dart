import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/showcase.dart';
import 'package:campusly/models/user_profile.dart';
import 'package:campusly/screens/club/club_signup_screen.dart';
import 'package:campusly/screens/community/collaboration_form_screen.dart';
import 'package:campusly/screens/community/showcase_form_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/collaboration_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/showcase_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// How long the slow fakes below take, like a request over the network.
const latency = Duration(milliseconds: 200);

class SlowAuthService extends FakeAuthService {
  SlowAuthService({super.signedIn});

  @override
  Future<void> signUp({
    required String clubName,
    required String email,
    required String password,
    UserRole role = UserRole.club,
  }) async {
    await Future<void>.delayed(latency);
    await super.signUp(
      clubName: clubName,
      email: email,
      password: password,
      role: role,
    );
  }
}

class SlowShowcaseRepository extends FakeShowcaseRepository {
  SlowShowcaseRepository() : super([]);

  @override
  Future<String> createShowcase(Showcase showcase) async {
    await Future<void>.delayed(latency);
    return super.createShowcase(showcase);
  }
}

class SlowCollaborationRepository extends FakeCollaborationRepository {
  SlowCollaborationRepository() : super(collaborations: []);

  @override
  Future<String> createCollaboration(Collaboration collaboration) async {
    await Future<void>.delayed(latency);
    return super.createCollaboration(collaboration);
  }
}

late FakeAuthService auth;

/// Pumps [home] on a phone of [size] logical pixels, backed by fakes.
Future<void> pumpForm(
  WidgetTester tester,
  Widget home, {
  ClubAccount? signedIn,
  Size size = const Size(390, 1200),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  auth = SlowAuthService(signedIn: signedIn);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ClubAuthProvider(auth)),
        ...communityProviders(
          showcases: SlowShowcaseRepository(),
          collaborations: SlowCollaborationRepository(),
        ),
      ],
      child: MaterialApp(home: home),
    ),
  );
  read<ShowcaseProvider>(tester);
  read<CollaborationProvider>(tester);
  await tester.pumpAndSettle();
}

T read<T>(WidgetTester tester) =>
    Provider.of<T>(tester.element(find.byType(MaterialApp)), listen: false);

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

/// Taps twice before the next frame, when the button still looks enabled.
Future<void> doubleTap(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.tap(button);
  await tester.pump(latency);
  await tester.pumpAndSettle();
}

Future<void> fillSignUp(
  WidgetTester tester, {
  String nameLabel = 'Club Name',
  String email = 'deniz@university.edu',
  String password = 'password1',
  String? confirm,
}) async {
  await tester.enterText(field(nameLabel), 'Deniz Acar');
  await tester.enterText(field('Email'), email);
  await tester.enterText(field('Password'), password);
  await tester.enterText(field('Confirm Password'), confirm ?? password);
}

void main() {
  group('Sign up', () {
    testWidgets('invalid input shows field errors and creates no account', (
      tester,
    ) async {
      await pumpForm(tester, const ClubSignUpScreen());
      await fillSignUp(
        tester,
        email: 'not-an-email',
        password: 'short',
        confirm: 'different',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(auth.signUpCount, 0);
    });

    testWidgets('says to fix the errors when they are scrolled out of view', (
      tester,
    ) async {
      await pumpForm(
        tester,
        const ClubSignUpScreen(),
        size: const Size(320, 480),
      );
      final button = find.widgetWithText(FilledButton, 'Sign Up');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Club name is required.').hitTestable(), findsNothing);
      expect(find.text('Please fix the errors above.'), findsOneWidget);
    });

    testWidgets('a quick double tap creates one account without an error', (
      tester,
    ) async {
      await pumpForm(tester, const ClubSignUpScreen());
      await fillSignUp(tester);
      await doubleTap(tester, 'Sign Up');

      expect(auth.signUpCount, 1);
      expect(find.text('Account Created'), findsOneWidget);
      expect(
        find.text('An account already exists for this email.'),
        findsNothing,
      );
    });

    testWidgets('a student is not told about the Club Dashboard', (
      tester,
    ) async {
      await pumpForm(tester, const ClubSignUpScreen());
      await tester.tap(find.text('Student'));
      await tester.pumpAndSettle();
      await fillSignUp(tester, nameLabel: 'Full Name');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
      await tester.pumpAndSettle();

      expect(find.text('Account Created'), findsOneWidget);
      expect(find.textContaining('Club Dashboard'), findsNothing);
      expect(find.textContaining('post in Community'), findsOneWidget);
    });
  });

  group('Quick double tap', () {
    testWidgets('shares a project once', (tester) async {
      await pumpForm(tester, const ShowcaseFormScreen(), signedIn: studentAda);
      await tester.enterText(field('Project Title'), 'Campus Map');
      await tester.enterText(
        field('Description'),
        'An indoor map of the campus.',
      );
      await doubleTap(tester, 'Share Project');

      expect(read<ShowcaseProvider>(tester).myShowcases, hasLength(1));
    });

    testWidgets('posts a collaboration once', (tester) async {
      await pumpForm(
        tester,
        const CollaborationFormScreen(),
        signedIn: studentAda,
      );
      await tester.enterText(field('Project Idea'), 'Study Buddy');
      await tester.enterText(
        field('Description'),
        'Matches students in the same course.',
      );
      await tester.enterText(field('Skills Needed'), 'Flutter');
      await doubleTap(tester, 'Post Collaboration');

      expect(
        read<CollaborationProvider>(tester).myCollaborations,
        hasLength(1),
      );
    });
  });
}

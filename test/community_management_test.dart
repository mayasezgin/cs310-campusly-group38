import 'package:campusly/models/club_account.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/community/collaboration_form_screen.dart';
import 'package:campusly/screens/community/collaboration_manage_screen.dart';
import 'package:campusly/screens/community/community_widgets.dart';
import 'package:campusly/screens/community/my_community_screen.dart';
import 'package:campusly/screens/community/showcase_form_screen.dart';
import 'package:campusly/screens/profile/profile_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/collaboration_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/showcase_provider.dart';
import 'package:campusly/theme/club_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_event_repository.dart';
import 'fakes/fake_showcase_repository.dart';

late FakeAuthService auth;
late FakeShowcaseRepository showcases;
late FakeCollaborationRepository collaborations;

/// Pumps [home] with the providers from main.dart, backed by fakes.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget home, {
  ClubAccount? signedIn = studentAda,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  auth = FakeAuthService(signedIn: signedIn);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ClubAuthProvider(auth)),
        ChangeNotifierProvider(create: (_) => SavedEvents()),
        ChangeNotifierProvider(
          create: (_) => EventProvider(FakeEventRepository()),
        ),
        ...communityProviders(
          showcases: showcases,
          collaborations: collaborations,
        ),
      ],
      child: MaterialApp(
        routes: clubRoutes,
        home: ClubTheme(child: home),
      ),
    ),
  );
  // The Community providers are created on first use. Create them now, so
  // the tests can check what was saved even on screens that don't read them.
  read<ShowcaseProvider>(tester);
  read<CollaborationProvider>(tester);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

T read<T>(WidgetTester tester) =>
    Provider.of<T>(tester.element(find.byType(MaterialApp)), listen: false);

void main() {
  late final adaProject = collaboration('ada-project', maxCollaborators: 2);

  setUp(() {
    showcases = FakeShowcaseRepository([
      showcase('ada-1', tags: ['Flutter', 'Firebase']),
      showcase('berk-1', author: studentBerk),
    ]);
    collaborations = FakeCollaborationRepository(
      collaborations: [
        adaProject,
        collaboration('berk-project', owner: studentBerk),
      ],
      requests: [
        collaborationRequest(adaProject, studentBerk),
        collaborationRequest(adaProject, studentCem),
      ],
    );
  });

  group('parseCommaList', () {
    test('trims, drops empty items and repeats', () {
      expect(parseCommaList(' Flutter, UI ,, flutter,Python '), [
        'Flutter',
        'UI',
        'Python',
      ]);
      expect(parseCommaList(''), isEmpty);
    });

    test('validators check counts, lengths and links', () {
      final skills = commaListValidator(
        'Skills',
        maxItems: 2,
        maxLength: 5,
        required: true,
      );
      expect(skills(''), 'Skills are required.');
      expect(skills('a, b, c'), 'Add at most 2 skills.');
      expect(skills('toolong'), contains('too long'));
      expect(skills('Dart, UI'), isNull);

      final link = optionalLinkValidator(maxLength: 40);
      expect(link(''), isNull);
      expect(link('github.com/me'), contains('http'));
      expect(link('https://github.com/me'), isNull);
    });
  });

  group('Showcase form', () {
    testWidgets('shows errors for empty and invalid input', (tester) async {
      await pumpScreen(tester, const ShowcaseFormScreen());

      await tester.tap(find.text('Share Project'));
      await tester.pumpAndSettle();
      expect(find.text('Project title is required.'), findsOneWidget);
      expect(find.text('Description is required.'), findsOneWidget);

      await tester.enterText(field('Project Link (optional)'), 'github.com');

      // Clear the validation SnackBar from the first submission.
      // It can cover the fixed Share Project button.
      ScaffoldMessenger.of(
        tester.element(find.byType(ShowcaseFormScreen)),
      ).removeCurrentSnackBar();
      await tester.pumpAndSettle();

      final submitButton = find.text('Share Project');
      expect(submitButton.hitTestable(), findsOneWidget);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();
      expect(
        find.text('Links must start with http:// or https://'),
        findsOneWidget,
      );
      expect(read<ShowcaseProvider>(tester).myShowcases, hasLength(1));
    });

    testWidgets('shares a project with tags and a link', (tester) async {
      await pumpScreen(tester, const ShowcaseFormScreen());

      await tester.enterText(field('Project Title'), 'Campus Map');
      await tester.enterText(
        field('Description'),
        'An indoor map of the campus buildings.',
      );
      await tester.enterText(field('Tags (optional)'), 'Flutter, Maps');
      await tester.enterText(
        field('Project Link (optional)'),
        'https://github.com/ada/map',
      );
      await tester.tap(find.text('Share Project'));
      await tester.pumpAndSettle();

      final mine = read<ShowcaseProvider>(tester).myShowcases;
      final created = mine.firstWhere((s) => s.title == 'Campus Map');
      expect(created.tags, ['Flutter', 'Maps']);
      expect(created.projectUrl, 'https://github.com/ada/map');
      expect(created.authorName, studentAda.name);
    });

    testWidgets('edits a project and removes its link', (tester) async {
      final original = showcase(
        'ada-1',
      ).copyWith(projectUrl: 'https://example.com');
      showcases = FakeShowcaseRepository([original]);
      await pumpScreen(tester, ShowcaseFormScreen(showcase: original));

      expect(find.text('Edit Project'), findsOneWidget);
      await tester.enterText(field('Project Title'), 'Renamed Project');
      await tester.enterText(field('Project Link (optional)'), '');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      final saved = read<ShowcaseProvider>(tester).showcaseById('ada-1')!;
      expect(saved.title, 'Renamed Project');
      expect(saved.projectUrl, isNull);
    });
  });

  group('Collaboration form', () {
    testWidgets('requires at least one skill', (tester) async {
      await pumpScreen(tester, const CollaborationFormScreen());

      await tester.enterText(field('Project Idea'), 'Study Buddy');
      await tester.enterText(
        field('Description'),
        'An app that matches students who study the same course.',
      );
      await tester.tap(find.text('Post Collaboration'));
      await tester.pumpAndSettle();
      expect(find.text('Skills are required.'), findsOneWidget);
    });

    testWidgets('posts an idea with skills and a teammate limit', (
      tester,
    ) async {
      await pumpScreen(tester, const CollaborationFormScreen());

      await tester.enterText(field('Project Idea'), 'Study Buddy');
      await tester.enterText(
        field('Description'),
        'An app that matches students who study the same course.',
      );
      await tester.enterText(field('Skills Needed'), 'Flutter, UI design');
      await tester.tap(find.text('2 teammates'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3 teammates').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Post Collaboration'));
      await tester.pumpAndSettle();

      final created = read<CollaborationProvider>(
        tester,
      ).myCollaborations.firstWhere((c) => c.title == 'Study Buddy');
      expect(created.skills, ['Flutter', 'UI design']);
      expect(created.maxCollaborators, 3);
      expect(created.isOpen, isTrue);
    });
  });

  group('Manage collaboration', () {
    testWidgets('the owner accepts and declines requests', (tester) async {
      await pumpScreen(
        tester,
        CollaborationManageScreen(collaborationId: adaProject.id),
      );

      expect(find.text('Waiting for your answer (2)'), findsOneWidget);
      expect(find.text(studentBerk.name), findsOneWidget);

      // Accept Berk: he becomes a teammate.
      await tester.tap(find.text('Accept').first);
      await tester.pumpAndSettle();
      expect(find.text('Teammates (1)'), findsOneWidget);
      expect(
        read<CollaborationProvider>(
          tester,
        ).collaborationById(adaProject.id)!.collaboratorIds,
        [studentBerk.uid],
      );

      // Decline Cem after confirming.
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline request?'), findsOneWidget);
      await tester.tap(find.text('Decline').last);
      await tester.pumpAndSettle();
      expect(find.text('No new requests'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Declined (1)'), 200);
      expect(find.text('Declined (1)'), findsOneWidget);
    });

    testWidgets('the owner closes and deletes a collaboration', (tester) async {
      await pumpScreen(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  CollaborationManageScreen.open(context, adaProject.id),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Collaboration closed.'), findsOneWidget);
      expect(
        read<CollaborationProvider>(
          tester,
        ).collaborationById(adaProject.id)!.isOpen,
        isFalse,
      );

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(
        read<CollaborationProvider>(tester).collaborationById(adaProject.id),
        isNull,
      );
    });
  });

  group('My Community', () {
    testWidgets('lists the student\'s projects and deletes one', (
      tester,
    ) async {
      await pumpScreen(tester, const MyCommunityScreen());

      expect(find.text('Showcase ada-1'), findsOneWidget);
      expect(find.text('Showcase berk-1'), findsNothing);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('No projects yet'), findsOneWidget);
    });

    testWidgets('shows new requests on the Collaborations tab', (tester) async {
      await pumpScreen(
        tester,
        const MyCommunityScreen(initialTab: MyCommunityTab.collaborations),
      );
      expect(find.text('Project ada-project'), findsOneWidget);
      expect(find.text('2 new requests'), findsOneWidget);
    });

    testWidgets('a club account cannot manage Community posts', (tester) async {
      await pumpScreen(
        tester,
        const MyCommunityScreen(),
        signedIn: roboticsClub,
      );
      expect(find.text('Student account needed'), findsOneWidget);
      expect(find.text('Share a project'), findsNothing);
    });
  });

  group('Profile', () {
    Widget profile() => ProfileScreen(onExploreEvents: () {});

    testWidgets('signed out shows login and sign-up', (tester) async {
      await pumpScreen(tester, Scaffold(body: profile()), signedIn: null);
      expect(find.text('Log In'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
      expect(find.text('Saved Events'), findsOneWidget);
      expect(find.text('Log Out'), findsNothing);
    });

    testWidgets('a student sees Community shortcuts', (tester) async {
      await pumpScreen(tester, Scaffold(body: profile()));
      expect(find.text(studentAda.name), findsOneWidget);
      expect(find.text('My Projects'), findsOneWidget);
      expect(find.text('1 idea · 2 new requests'), findsOneWidget);
      expect(find.text('Club Dashboard'), findsNothing);
    });

    testWidgets('a club opens its dashboard from the profile', (tester) async {
      await pumpScreen(
        tester,
        Scaffold(body: profile()),
        signedIn: roboticsClub,
      );
      expect(find.text('Club Dashboard'), findsOneWidget);
      expect(find.text('My Projects'), findsNothing);
    });

    testWidgets('logging out asks first and keeps the user in the app', (
      tester,
    ) async {
      await pumpScreen(tester, Scaffold(body: profile()));

      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);
      await tester.tap(find.text('Log Out').last);
      await tester.pumpAndSettle();

      expect(find.text('You have been logged out.'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
      expect(read<ClubAuthProvider>(tester).account, isNull);
    });
  });
}

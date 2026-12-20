import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/collaboration_request.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/collaboration_details_screen.dart';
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
import 'package:campusly/widgets/campusly_network_image.dart';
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

  group('Profile layout', () {
    Widget profile() => ProfileScreen(onExploreEvents: () {});

    ScrollableState profileScroll(WidgetTester tester) => tester.state(
      find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      ),
    );

    testWidgets('the account card shows initials, email, role and status', (
      tester,
    ) async {
      await pumpScreen(tester, Scaffold(body: profile()));
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('AY'), findsOneWidget);
      expect(find.text(studentAda.email), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      // Nothing left to do, so no call to action.
      expect(find.text('Verify your email'), findsNothing);
      expect(find.text('Complete your profile'), findsNothing);
    });

    testWidgets('Community rows show real counts and open the right tab', (
      tester,
    ) async {
      await pumpScreen(tester, Scaffold(body: profile()));
      expect(find.text('1 project'), findsOneWidget);
      expect(find.text('0 requests'), findsOneWidget);
      // The pending count is also shown as a badge.
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.text('My Collaborations'));
      await tester.pumpAndSettle();
      expect(find.byType(MyCommunityScreen), findsOneWidget);
      expect(find.text('Project ada-project'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sent Requests'));
      await tester.pumpAndSettle();
      expect(find.text('No requests sent'), findsOneWidget);
    });

    testWidgets('an unverified student is asked to verify first', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        Scaffold(body: profile()),
        signedIn: unverifiedStudent,
      );
      expect(find.text('UA'), findsOneWidget);
      expect(find.text('Email not verified'), findsOneWidget);
      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text('My Projects'), findsNothing);
      expect(find.text('Log Out'), findsOneWidget);
    });

    testWidgets('an account without a role is asked to finish it', (
      tester,
    ) async {
      await pumpScreen(tester, Scaffold(body: profile()), signedIn: legacyClub);
      expect(find.text('Profile not finished'), findsOneWidget);
      expect(find.text('Complete your profile'), findsOneWidget);
      expect(find.text('Club Dashboard'), findsNothing);
      expect(find.text('My Projects'), findsNothing);
    });

    testWidgets('a guest sees no account details', (tester) async {
      await pumpScreen(tester, Scaffold(body: profile()), signedIn: null);
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
      expect(find.text('Student'), findsNothing);
    });

    testWidgets('a student profile fits a phone without scrolling', (
      tester,
    ) async {
      await pumpScreen(tester, Scaffold(body: profile()));
      // An iPhone 15 screen less the status bar, home indicator and tab bar.
      tester.view.physicalSize = const Size(393 * 3, (852 - 59 - 34 - 64) * 3);
      tester.view.devicePixelRatio = 3;
      await tester.pumpAndSettle();
      expect(profileScroll(tester).position.maxScrollExtent, 0);
      expect(find.text('Log Out').hitTestable(), findsOneWidget);
    });

    testWidgets('large text scrolls instead of overflowing', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpScreen(tester, Scaffold(body: profile()));
      expect(tester.takeException(), isNull);

      // The page is taller than the screen, and scrolls to the bottom.
      expect(profileScroll(tester).position.maxScrollExtent, greaterThan(0));
      await tester.ensureVisible(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(find.text('Log Out').hitTestable(), findsOneWidget);
    });

    testWidgets('on a tablet the profile is centered at a readable width', (
      tester,
    ) async {
      await pumpScreen(tester, Scaffold(body: profile()));
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpAndSettle();

      final row = tester.getRect(
        find.ancestor(
          of: find.text('My Projects'),
          matching: find.byType(InkWell),
        ),
      );
      expect(row.width, lessThanOrEqualTo(ProfileScreen.maxContentWidth));
      expect(row.center.dx, closeTo(640, 1));
    });
  });

  group('My Community layout', () {
    testWidgets('project cards show the image, skills and actions', (
      tester,
    ) async {
      final withImage = showcase(
        'ada-1',
        tags: ['Flutter', 'Firebase'],
      ).copyWith(imageUrl: 'https://example.com/map.png');
      showcases = FakeShowcaseRepository([withImage]);
      await pumpScreen(tester, const MyCommunityScreen());

      expect(
        find.byWidgetPredicate(
          (w) => w is CampuslyNetworkImage && w.url == withImage.imageUrl,
        ),
        findsOneWidget,
      );
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Firebase'), findsOneWidget);
      expect(find.text('1 project'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Project'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Share Project'));
      await tester.pumpAndSettle();
      expect(find.text('Share a Project'), findsOneWidget);
    });

    testWidgets('collaboration cards show status and team size', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const MyCommunityScreen(initialTab: MyCommunityTab.collaborations),
      );
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('0 of 2 teammates'), findsOneWidget);
      expect(find.text('Post an Idea'), findsOneWidget);

      await tester.tap(find.text('Project ada-project'));
      await tester.pumpAndSettle();
      expect(find.byType(CollaborationManageScreen), findsOneWidget);
    });

    testWidgets('joined projects open their details', (tester) async {
      collaborations = FakeCollaborationRepository(
        collaborations: [
          collaboration('team', collaboratorIds: [studentBerk.uid]),
        ],
      );
      await pumpScreen(
        tester,
        const MyCommunityScreen(initialTab: MyCommunityTab.collaborations),
        signedIn: studentBerk,
      );
      expect(find.text('Projects you joined'), findsOneWidget);
      await tester.tap(find.text('Project team'));
      await tester.pumpAndSettle();
      expect(find.byType(CollaborationDetailsScreen), findsOneWidget);
    });

    testWidgets('sent requests show their status and can be withdrawn', (
      tester,
    ) async {
      final closed = collaboration(
        'closed',
        status: CollaborationStatus.closed,
      );
      collaborations = FakeCollaborationRepository(
        collaborations: [adaProject, closed],
        requests: [
          collaborationRequest(adaProject, studentBerk),
          collaborationRequest(
            closed,
            studentBerk,
            status: CollaborationRequestStatus.declined,
            daysAgo: 1,
          ),
        ],
      );
      await pumpScreen(
        tester,
        const MyCommunityScreen(initialTab: MyCommunityTab.requests),
        signedIn: studentBerk,
      );

      expect(find.text('2 requests'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Declined'), findsOneWidget);
      expect(find.text('"I would like to join."'), findsNWidgets(2));
      // Only the pending request can be withdrawn.
      expect(find.text('Withdraw'), findsOneWidget);

      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      expect(find.text('Withdraw request?'), findsOneWidget);
      await tester.tap(find.text('Withdraw').last);
      await tester.pumpAndSettle();
      expect(find.text('Request withdrawn.'), findsOneWidget);
      expect(find.text('Pending'), findsNothing);
      expect(find.text('1 request'), findsOneWidget);
    });
  });

  group('Form layout', () {
    TextField textField(WidgetTester tester, String label) =>
        tester.widget<TextField>(
          find.descendant(of: field(label), matching: find.byType(TextField)),
        );

    testWidgets('keeps every showcase field and starts descriptions short', (
      tester,
    ) async {
      await pumpScreen(tester, const ShowcaseFormScreen());
      for (final label in [
        'Project Title',
        'Description',
        'Tags (optional)',
        'Project Link (optional)',
        'Project Image URL (optional)',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      final description = textField(tester, 'Description');
      expect(description.minLines, 3);
      expect(description.maxLines, greaterThan(3));
    });

    testWidgets('checks the image link', (tester) async {
      await pumpScreen(tester, const ShowcaseFormScreen());
      await tester.enterText(
        field('Project Image URL (optional)'),
        'example.com/a',
      );
      await tester.tap(find.text('Share Project'));
      await tester.pumpAndSettle();
      expect(
        find.text('Links must start with http:// or https://'),
        findsOneWidget,
      );
    });

    testWidgets('keeps every collaboration field', (tester) async {
      await pumpScreen(tester, const CollaborationFormScreen());
      for (final label in [
        'Project Idea',
        'Description',
        'Skills Needed',
        'Teammates Needed',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(textField(tester, 'Description').minLines, 3);
    });

    testWidgets('the submit button stays above the keyboard', (tester) async {
      await pumpScreen(tester, const CollaborationFormScreen());
      await tester.tap(field('Project Idea'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2.75);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final screenHeight = 2400 / 2.75;
      final button = find.text('Post Collaboration');
      expect(button.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(button).bottom,
        lessThanOrEqualTo(screenHeight - 300),
      );
    });

    testWidgets('on a tablet the form is centered at a readable width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      await pumpScreen(tester, const ShowcaseFormScreen());
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpAndSettle();

      final title = tester.getRect(field('Project Title'));
      expect(title.width, lessThanOrEqualTo(640));
      expect(title.center.dx, closeTo(640, 1));
      expect(
        tester.getRect(find.text('Share Project')).center.dx,
        closeTo(640, 1),
      );
    });
  });

  group('Manage layout', () {
    Future<void> pumpManage(WidgetTester tester, String id) =>
        pumpScreen(
          tester,
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => CollaborationManageScreen.open(context, id),
                child: const Text('open'),
              ),
            ),
          ),
        ).then((_) async {
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
        });

    testWidgets('requests show the applicant, message and two clear actions', (
      tester,
    ) async {
      await pumpManage(tester, adaProject.id);

      expect(find.text('BD'), findsOneWidget);
      expect(find.text('CK'), findsOneWidget);
      expect(find.text(studentCem.name), findsOneWidget);
      expect(find.text('I would like to join.'), findsNWidgets(2));
      expect(find.text('Pending'), findsNWidgets(2));
      expect(find.text('0 of 2 spots filled'), findsOneWidget);
      expect(find.text('2 spots available'), findsOneWidget);

      // Accept is filled and Decline is outlined, so they can't be mixed up.
      for (final label in ['Accept', 'Decline']) {
        expect(
          find.ancestor(
            of: find.text(label).first,
            matching: find.byWidgetPredicate(
              (w) =>
                  label == 'Accept' ? w is FilledButton : w is OutlinedButton,
            ),
          ),
          findsOneWidget,
          reason: label,
        );
      }
    });

    testWidgets('a full project cannot accept more and says why', (
      tester,
    ) async {
      final full = collaboration(
        'full',
        maxCollaborators: 1,
        collaboratorIds: [studentCem.uid],
      );
      collaborations = FakeCollaborationRepository(
        collaborations: [full],
        requests: [collaborationRequest(full, studentBerk)],
      );
      await pumpManage(tester, full.id);

      expect(find.text('Team full'), findsOneWidget);
      expect(find.textContaining('Your project is full.'), findsOneWidget);
      final accept = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Accept'),
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      );
      expect(accept.onPressed, isNull);
    });

    testWidgets('the owner edits and reopens from the app bar', (tester) async {
      final closed = collaboration(
        'closed',
        status: CollaborationStatus.closed,
      );
      collaborations = FakeCollaborationRepository(collaborations: [closed]);
      await pumpManage(tester, closed.id);
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('Not accepting new teammates.'), findsOneWidget);

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reopen'));
      await tester.pumpAndSettle();
      expect(find.text('Collaboration reopened.'), findsOneWidget);
      expect(
        read<CollaborationProvider>(
          tester,
        ).collaborationById(closed.id)!.isOpen,
        isTrue,
      );

      await tester.tap(find.byTooltip('Edit project'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Collaboration'), findsOneWidget);
    });
  });
}

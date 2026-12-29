import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/collaboration_request.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/screens/collaboration_details_screen.dart';
import 'package:campusly/screens/collaboration_screen.dart';
import 'package:campusly/screens/community/collaboration_manage_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// The collaboration list, signed in as Ada (or [account]; a guest with
/// [guest]), over [repository] or one holding [projects] and [requests].
Widget collaborationTestApp(
  List<Collaboration> projects, {
  bool verified = true,
  ClubAccount? account,
  bool guest = false,
  List<CollaborationRequest> requests = const [],
  FakeCollaborationRepository? repository,
  double textScale = 1,
}) {
  final signedIn = guest
      ? null
      : account ?? (verified ? studentAda : unverifiedStudent);
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ClubAuthProvider>(
        create: (_) => ClubAuthProvider(FakeAuthService(signedIn: signedIn)),
      ),
      ...communityProviders(
        showcases: FakeShowcaseRepository([]),
        collaborations:
            repository ??
            FakeCollaborationRepository(
              collaborations: projects,
              requests: requests,
            ),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const Scaffold(body: CollaborationScreen()),
    ),
  );
}

/// Sets the screen to [size] logical pixels until the test ends.
void useScreen(WidgetTester tester, Size size, {double bottomInset = 0}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding(bottom: bottomInset);
  addTearDown(tester.view.reset);
}

/// Opens [title] from the list.
Future<void> openProject(WidgetTester tester, String title) async {
  final card = find.text(title);
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

Finder button(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is ButtonStyleButton &&
      find
          .descendant(of: find.byWidget(widget), matching: find.text(label))
          .evaluate()
          .isNotEmpty,
);

ButtonStyleButton buttonWidget(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(button(label));

final verticalList = find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable && widget.axisDirection == AxisDirection.down,
);

/// The scrolling page of the details screen.
Finder detailsPage() => find
    .descendant(
      of: find.byType(CollaborationDetailsScreen),
      matching: find.byType(ListView),
    )
    .first;

void main() {
  final robotics = collaboration('c1').copyWith(
    title: 'Campus Robotics',
    description: 'Building a campus robotics platform.',
    skills: ['Flutter'],
    status: CollaborationStatus.open,
    maxCollaborators: 3,
    collaboratorIds: [],
  );

  final art = collaboration('c2').copyWith(
    title: 'Digital Art Archive',
    description: 'Designing an interactive art collection.',
    skills: ['Design'],
    status: CollaborationStatus.closed,
  );

  /// Berk's open project, for Ada to join.
  Collaboration berksProject({
    int maxCollaborators = 3,
    List<String> collaboratorIds = const [],
    CollaborationStatus status = CollaborationStatus.open,
  }) => collaboration(
    'berk-project',
    owner: studentBerk,
    maxCollaborators: maxCollaborators,
    collaboratorIds: collaboratorIds,
    status: status,
  ).copyWith(title: 'Robotics Team Project');

  group('Collaboration list', () {
    testWidgets('Shows empty state without collaborations', (tester) async {
      await tester.pumpWidget(collaborationTestApp([]));
      await tester.pumpAndSettle();

      expect(find.text('No collaborations yet'), findsOneWidget);
      // The Community tab has the only page title.
      expect(find.text('Project Collaboration'), findsNothing);
      expect(find.text('BUILD SOMETHING TOGETHER'), findsNothing);
    });

    testWidgets('Displays open opportunities', (tester) async {
      await tester.pumpWidget(collaborationTestApp([robotics, art]));
      await tester.pumpAndSettle();

      expect(find.text('Campus Robotics'), findsOneWidget);
      expect(find.text('Digital Art Archive'), findsNothing);
      expect(find.text('1 project'), findsOneWidget);
    });

    testWidgets('Open and All projects filters', (tester) async {
      await tester.pumpWidget(collaborationTestApp([robotics, art]));
      await tester.pumpAndSettle();

      final open = find.widgetWithText(ChoiceChip, 'Open');
      final all = find.widgetWithText(ChoiceChip, 'All projects');
      expect(tester.widget<ChoiceChip>(open).selected, isTrue);

      await tester.tap(all);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(all).selected, isTrue);
      expect(find.text('Digital Art Archive'), findsOneWidget);
      expect(find.text('2 projects'), findsOneWidget);

      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text('Digital Art Archive'), findsNothing);
    });

    testWidgets('Searches projects by required skills', (tester) async {
      await tester.pumpWidget(collaborationTestApp([robotics, art]));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'All projects'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Design');
      await tester.pumpAndSettle();

      expect(find.text('Digital Art Archive'), findsOneWidget);
      expect(find.text('Campus Robotics'), findsNothing);
    });

    testWidgets('Search can browse matching closed projects', (tester) async {
      await tester.pumpWidget(collaborationTestApp([robotics, art]));
      await tester.pumpAndSettle();

      // The default Open filter hides the closed Design project.
      await tester.enterText(find.byType(TextField), 'Design');
      await tester.pumpAndSettle();
      expect(find.text('No matching projects'), findsOneWidget);

      // The empty state should let students see the matching project without
      // discarding the search they already entered.
      expect(find.text('Browse all projects'), findsOneWidget);
      await tester.tap(find.text('Browse all projects'));
      await tester.pumpAndSettle();

      expect(find.text('Digital Art Archive'), findsOneWidget);
      expect(find.text('Campus Robotics'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Design',
      );
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All projects'))
            .selected,
        isTrue,
      );
    });

    testWidgets('Search without matches says so', (tester) async {
      await tester.pumpWidget(collaborationTestApp([robotics]));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Quantum');
      await tester.pumpAndSettle();

      expect(find.text('No matching projects'), findsOneWidget);
    });

    testWidgets('Cards show the essentials without banners or a repeated '
        'capacity', (tester) async {
      final project = robotics.copyWith(
        skills: ['Flutter', 'Firebase', 'Design', 'Testing', 'Research'],
        ownerName: 'Ada Yilmaz',
      );
      await tester.pumpWidget(collaborationTestApp([project]));
      await tester.pumpAndSettle();

      expect(find.text('Campus Robotics'), findsOneWidget);
      expect(find.text('Building a campus robotics platform.'), findsOneWidget);
      expect(find.text('Ada Yilmaz'), findsOneWidget);
      // Three skills, then a count of the rest.
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Design'), findsOneWidget);
      expect(find.text('Testing'), findsNothing);
      expect(find.text('+2'), findsOneWidget);
      // Availability is said once.
      expect(find.text('3 spots left'), findsOneWidget);
      expect(find.textContaining('collaborator spots filled'), findsNothing);
      expect(find.text('TEAM OPPORTUNITY'), findsNothing);
      expect(find.text('SKILLS NEEDED'), findsNothing);

      // The description is a two-line preview.
      final description = tester.widget<Text>(
        find.text('Building a campus robotics platform.'),
      );
      expect(description.maxLines, 2);
      expect(description.overflow, TextOverflow.ellipsis);
    });

    testWidgets('Cards show open, full and closed projects', (tester) async {
      await tester.pumpWidget(
        collaborationTestApp([
          collaboration(
            'one-left',
            maxCollaborators: 2,
            collaboratorIds: ['x'],
          ).copyWith(title: 'One Spot Project'),
          collaboration(
            'full',
            daysAgo: 1,
            maxCollaborators: 1,
            collaboratorIds: ['x'],
          ).copyWith(title: 'Full Project'),
          collaboration(
            'closed',
            daysAgo: 2,
            status: CollaborationStatus.closed,
          ).copyWith(title: 'Closed Project'),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'All projects'));
      await tester.pumpAndSettle();

      expect(find.text('1 spot left'), findsOneWidget);
      expect(find.text('Team full'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
    });

    testWidgets('A long list is built as it scrolls', (tester) async {
      await tester.pumpWidget(
        collaborationTestApp([
          for (var i = 0; i < 40; i++) collaboration('c$i', daysAgo: i),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Project c0'), findsOneWidget);
      expect(find.text('Project c39'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Project c39'),
        400,
        scrollable: verticalList,
      );
      expect(find.text('Project c39'), findsOneWidget);
    });

    testWidgets('A standard phone shows several cards', (tester) async {
      useScreen(tester, const Size(390, 700));
      await tester.pumpWidget(
        collaborationTestApp([
          for (var i = 0; i < 6; i++) collaboration('c$i', daysAgo: i),
        ]),
      );
      await tester.pumpAndSettle();

      var visible = 0;
      for (var i = 0; i < 6; i++) {
        final title = find.text('Project c$i');
        if (title.evaluate().isNotEmpty &&
            tester.getRect(title).bottom <= 700) {
          visible++;
        }
      }
      expect(visible, greaterThanOrEqualTo(3));
    });

    testWidgets('Tablets show two cards per row', (tester) async {
      useScreen(tester, const Size(1024, 768));
      await tester.pumpWidget(
        collaborationTestApp([
          collaboration('a').copyWith(title: 'First'),
          collaboration('b', daysAgo: 1).copyWith(
            title: 'Second',
            description: 'A much longer description. ' * 6,
          ),
          collaboration('c', daysAgo: 2).copyWith(title: 'Third'),
        ]),
      );
      await tester.pumpAndSettle();

      final first = tester.getTopLeft(find.text('First'));
      final second = tester.getTopLeft(find.text('Second'));
      final third = tester.getTopLeft(find.text('Third'));
      expect(second.dy, first.dy);
      expect(second.dx, greaterThan(first.dx + 300));
      expect(third.dx, first.dx);
      expect(third.dy, greaterThan(first.dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Large text on a small phone does not overflow', (
      tester,
    ) async {
      useScreen(tester, const Size(320, 568));
      await tester.pumpWidget(
        collaborationTestApp([
          robotics.copyWith(
            title: 'A very long collaboration title ' * 4,
            ownerName: 'A student with a remarkably long name',
            skills: ['Machine learning', 'Embedded systems', 'Design'],
          ),
        ], textScale: 2),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('3 spots left'), findsOneWidget);
    });
  });

  group('Collaboration Details', () {
    testWidgets('Opens Collaboration Details', (tester) async {
      await tester.pumpWidget(collaborationTestApp([robotics]));
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Robotics');

      expect(find.byType(CollaborationDetailsScreen), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      expect(find.text('Skills needed'), findsOneWidget);
      expect(find.text('Team availability'), findsOneWidget);
      expect(find.text('TEAM OPPORTUNITY'), findsNothing);
    });

    testWidgets('Shows the full description, skills and capacity once', (
      tester,
    ) async {
      final longDescription = 'We are building a robot. ' * 20;
      await tester.pumpWidget(
        collaborationTestApp([
          robotics.copyWith(
            description: longDescription,
            ownerName: 'Ada Yilmaz',
            skills: ['Flutter', 'Firebase', 'Design', 'Testing', 'Research'],
            maxCollaborators: 3,
            collaboratorIds: ['x'],
          ),
        ]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Robotics');

      expect(find.text('By Ada Yilmaz'), findsOneWidget);
      final description = tester.widget<SelectableText>(
        find.byType(SelectableText),
      );
      expect(description.data, longDescription);
      expect(description.maxLines, isNull);
      // Every skill, not a "+2".
      for (final skill in ['Flutter', 'Firebase', 'Testing', 'Research']) {
        expect(find.text(skill), findsOneWidget);
      }
      expect(find.text('+2'), findsNothing);

      expect(find.text('1 of 3 spots filled'), findsOneWidget);
      expect(find.text('2 spots available'), findsOneWidget);
      final progress = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(progress.value, closeTo(1 / 3, 0.001));
      // The header pill doesn't repeat the count.
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('2 spots left'), findsNothing);
    });

    testWidgets('Uses the singular for one spot', (tester) async {
      await tester.pumpWidget(
        collaborationTestApp([
          collaboration(
            'single',
            owner: studentBerk,
            maxCollaborators: 1,
          ).copyWith(title: 'Solo Helper'),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 spot left'), findsOneWidget);

      await openProject(tester, 'Solo Helper');
      expect(find.text('0 of 1 spot filled'), findsOneWidget);
      expect(find.text('1 spot available'), findsOneWidget);
      expect(find.textContaining('spots available'), findsNothing);
      expect(find.textContaining('places remaining'), findsNothing);
    });

    testWidgets('Says when no skills are listed', (tester) async {
      await tester.pumpWidget(
        collaborationTestApp([robotics.copyWith(skills: [])]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Robotics');

      expect(find.text('No specific skills listed.'), findsOneWidget);
    });

    testWidgets('Student can send and withdraw a join request', (tester) async {
      final project = collaboration('join-test').copyWith(
        title: 'Robotics Team Project',
        ownerId: 'another-student',
        ownerName: 'Another Student',
        status: CollaborationStatus.open,
        maxCollaborators: 3,
        collaboratorIds: [],
      );

      await tester.pumpWidget(collaborationTestApp([project]));
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      // Open the request form.
      await tester.tap(button('Request to join'));
      await tester.pumpAndSettle();

      // Send a short message with the request.
      expect(find.text('Send request'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).last,
        'I can help with the Flutter development.',
      );
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();

      // The project should now show our pending request.
      expect(find.text('Your join request has been sent.'), findsOneWidget);
      expect(find.text('Request pending'), findsOneWidget);

      // Withdraw the request.
      await tester.tap(button('Withdraw request'));
      await tester.pumpAndSettle();

      // The request button should become available again.
      expect(find.text('Join request withdrawn.'), findsOneWidget);
      expect(buttonWidget(tester, 'Request to join').onPressed, isNotNull);
    });

    testWidgets('Cancelling the request form sends nothing', (tester) async {
      final repository = FakeCollaborationRepository(
        collaborations: [berksProject()],
      );
      await tester.pumpWidget(collaborationTestApp([], repository: repository));
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      await tester.tap(button('Request to join'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.allRequests, isEmpty);
      expect(buttonWidget(tester, 'Request to join').onPressed, isNotNull);
    });

    testWidgets('A pending request can be withdrawn', (tester) async {
      final project = berksProject();
      await tester.pumpWidget(
        collaborationTestApp(
          [project],
          requests: [collaborationRequest(project, studentAda)],
        ),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      expect(find.text('Request pending'), findsOneWidget);
      expect(buttonWidget(tester, 'Withdraw request').onPressed, isNotNull);
      expect(button('Request to join'), findsNothing);
    });

    testWidgets('An accepted request says so', (tester) async {
      final project = berksProject(collaboratorIds: [studentAda.uid]);
      await tester.pumpWidget(
        collaborationTestApp(
          [project],
          requests: [
            collaborationRequest(
              project,
              studentAda,
              status: CollaborationRequestStatus.accepted,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      expect(find.text('Request accepted'), findsOneWidget);
      expect(button('Request to join'), findsNothing);
      expect(button('Withdraw request'), findsNothing);
    });

    testWidgets('A declined request says so and cannot be sent again', (
      tester,
    ) async {
      final project = berksProject();
      await tester.pumpWidget(
        collaborationTestApp(
          [project],
          requests: [
            collaborationRequest(
              project,
              studentAda,
              status: CollaborationRequestStatus.declined,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      expect(find.text('Request declined'), findsOneWidget);
      expect(button('Request to join'), findsNothing);
    });

    testWidgets('A team member without a request is told they are in', (
      tester,
    ) async {
      await tester.pumpWidget(
        collaborationTestApp([
          berksProject(collaboratorIds: [studentAda.uid]),
        ]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      expect(find.text('You are part of this team'), findsOneWidget);
      expect(button('Request to join'), findsNothing);
    });

    testWidgets('Closed collaboration does not allow joining', (tester) async {
      final project = collaboration('closed-test').copyWith(
        title: 'Closed Robotics Project',
        ownerId: 'another-student',
        ownerName: 'Another Student',
        status: CollaborationStatus.closed,
      );

      await tester.pumpWidget(collaborationTestApp([project]));
      await tester.pumpAndSettle();

      // Closed projects are hidden from the default Open filter.
      expect(find.text('Closed Robotics Project'), findsNothing);

      // Switch to All projects.
      await tester.tap(find.widgetWithText(ChoiceChip, 'All projects'));
      await tester.pumpAndSettle();
      await openProject(tester, 'Closed Robotics Project');

      // A closed project must not allow a new join request.
      expect(buttonWidget(tester, 'Request to join').onPressed, isNull);
      expect(
        find.text('This project is not accepting requests.'),
        findsOneWidget,
      );
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('Not accepting new teammates.'), findsOneWidget);
    });

    testWidgets('A full team does not allow joining', (tester) async {
      await tester.pumpWidget(
        collaborationTestApp([
          berksProject(maxCollaborators: 1, collaboratorIds: [studentCem.uid]),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'All projects'));
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      expect(buttonWidget(tester, 'Request to join').onPressed, isNull);
      expect(find.text('This project has no open spots left.'), findsOneWidget);
      expect(find.text('Team full'), findsOneWidget);
      expect(find.text('1 of 1 spot filled'), findsOneWidget);
    });

    testWidgets('Owners manage their project instead of joining it', (
      tester,
    ) async {
      final project = collaboration('own-project').copyWith(
        title: 'My Own Collaboration',
        ownerId: studentAda.uid,
        status: CollaborationStatus.open,
        maxCollaborators: 3,
        collaboratorIds: [],
      );

      await tester.pumpWidget(collaborationTestApp([project]));
      await tester.pumpAndSettle();
      await openProject(tester, 'My Own Collaboration');

      expect(button('Request to join'), findsNothing);
      expect(buttonWidget(tester, 'Manage project').onPressed, isNotNull);

      await tester.tap(button('Manage project'));
      await tester.pumpAndSettle();
      expect(find.byType(CollaborationManageScreen), findsOneWidget);
    });

    testWidgets('Owners see how many requests wait for them', (tester) async {
      final project = collaboration(
        'own',
        maxCollaborators: 3,
      ).copyWith(title: 'My Own Collaboration');
      await tester.pumpWidget(
        collaborationTestApp(
          [project],
          requests: [
            collaborationRequest(project, studentBerk),
            collaborationRequest(project, studentCem),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'My Own Collaboration');

      expect(find.text('2 new requests to review'), findsOneWidget);
      expect(button('Manage project'), findsOneWidget);
    });

    testWidgets('Unverified students cannot request to join', (tester) async {
      final project = collaboration('verified-only').copyWith(
        title: 'Verified Students Project',
        ownerId: 'another-student',
        status: CollaborationStatus.open,
        maxCollaborators: 3,
        collaboratorIds: [],
      );

      await tester.pumpWidget(collaborationTestApp([project], verified: false));
      await tester.pumpAndSettle();
      await openProject(tester, 'Verified Students Project');

      expect(buttonWidget(tester, 'Request to join').onPressed, isNull);
      expect(
        find.text('Verify your email address to continue.'),
        findsOneWidget,
      );
    });

    testWidgets('Guests are asked to log in', (tester) async {
      await tester.pumpWidget(
        collaborationTestApp([berksProject()], guest: true),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      expect(buttonWidget(tester, 'Request to join').onPressed, isNull);
      expect(
        find.text('Log in with a student account to continue.'),
        findsOneWidget,
      );
    });

    testWidgets('Club accounts cannot join', (tester) async {
      await tester.pumpWidget(
        collaborationTestApp([berksProject()], account: roboticsClub),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      expect(buttonWidget(tester, 'Request to join').onPressed, isNull);
      expect(
        find.text('Only student accounts can use this feature.'),
        findsOneWidget,
      );
    });

    testWidgets('Requests that fail to load can be retried', (tester) async {
      final repository = FakeCollaborationRepository(
        collaborations: [berksProject()],
      );
      await tester.pumpWidget(collaborationTestApp([], repository: repository));
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      repository.failWith(const DataException('Offline.'));
      // The fake's streams report the failure outside the test clock.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('Could not check your request'), findsOneWidget);
      expect(find.text('Offline.'), findsOneWidget);
      expect(button('Request to join'), findsNothing);

      repository.recover();
      await tester.tap(button('Try Again'));
      await tester.pumpAndSettle();
      expect(buttonWidget(tester, 'Request to join').onPressed, isNotNull);
    });

    testWidgets('A removed project says it is unavailable', (tester) async {
      final repository = FakeCollaborationRepository(
        collaborations: [berksProject()],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ClubAuthProvider>(
              create: (_) =>
                  ClubAuthProvider(FakeAuthService(signedIn: studentAda)),
            ),
            ...communityProviders(
              showcases: FakeShowcaseRepository([]),
              collaborations: repository,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const CollaborationDetailsScreen(collaborationId: 'gone'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Collaboration unavailable'), findsOneWidget);
      expect(find.text('Go back'), findsOneWidget);
      expect(button('Request to join'), findsNothing);
    });

    testWidgets('The action stays on screen above the home indicator, below '
        'the content', (tester) async {
      useScreen(tester, const Size(390, 844), bottomInset: 34);
      await tester.pumpWidget(
        collaborationTestApp([
          berksProject().copyWith(description: 'A long story. ' * 200),
        ]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      final action = tester.getRect(button('Request to join'));
      expect(action.bottom, lessThanOrEqualTo(844 - 34));
      // The page scrolls above the action bar, never under it.
      final page = tester.getRect(detailsPage());
      expect(page.bottom, lessThanOrEqualTo(action.top));
    });

    testWidgets('A standard phone shows the details and the action without '
        'scrolling', (tester) async {
      useScreen(tester, const Size(390, 844), bottomInset: 34);
      await tester.pumpWidget(
        collaborationTestApp([
          berksProject().copyWith(
            description: 'Building a small robot that maps the campus.',
          ),
        ]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      final page = tester.getRect(detailsPage());
      expect(
        tester.getRect(find.byType(LinearProgressIndicator)).bottom,
        lessThan(page.bottom),
      );
      expect(tester.getRect(button('Request to join')).bottom, lessThan(844));
    });

    testWidgets('Long content and large text on a small phone stay readable', (
      tester,
    ) async {
      useScreen(tester, const Size(320, 568));
      final project = berksProject().copyWith(
        title: 'An unusually long collaboration title that wraps ' * 2,
        description: 'Details. ' * 300,
        skills: ['Machine learning', 'Embedded systems', 'UX research'],
        ownerName: 'A student with a remarkably long name',
      );
      await tester.pumpWidget(
        collaborationTestApp(
          [project],
          requests: [collaborationRequest(project, studentAda)],
          textScale: 2,
        ),
      );
      await tester.pumpAndSettle();
      await openProject(tester, project.title);

      expect(tester.takeException(), isNull);
      // The pending state and its action fit on screen.
      expect(find.text('Request pending'), findsOneWidget);
      expect(
        tester.getRect(button('Withdraw request')).bottom,
        lessThanOrEqualTo(568),
      );

      // The rest of the page scrolls into view.
      await tester.scrollUntilVisible(
        find.byType(LinearProgressIndicator),
        300,
        scrollable: find
            .descendant(of: detailsPage(), matching: verticalList)
            .first,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tablets center the details at a readable width', (
      tester,
    ) async {
      useScreen(tester, const Size(1024, 768));
      await tester.pumpWidget(collaborationTestApp([berksProject()]));
      await tester.pumpAndSettle();
      await openProject(tester, 'Robotics Team Project');

      final title = tester.getRect(
        find.descendant(
          of: find.byType(CollaborationDetailsScreen),
          matching: find.text('Robotics Team Project'),
        ),
      );
      expect(title.left, closeTo((1024 - 720) / 2, 1));
      final action = tester.getRect(button('Request to join'));
      expect(action.width, lessThanOrEqualTo(720));
      expect(tester.takeException(), isNull);
    });
  });
}

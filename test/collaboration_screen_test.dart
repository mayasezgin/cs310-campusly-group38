import 'package:campusly/models/collaboration.dart';
import 'package:campusly/screens/collaboration_details_screen.dart';
import 'package:campusly/screens/collaboration_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

Widget collaborationTestApp(
  List<Collaboration> projects, {
  bool verified = true,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ClubAuthProvider>(
        create: (_) => ClubAuthProvider(
          FakeAuthService(signedIn: verified ? studentAda : unverifiedStudent),
        ),
      ),
      ...communityProviders(
        showcases: FakeShowcaseRepository([]),
        collaborations: FakeCollaborationRepository(collaborations: projects),
      ),
    ],
    child: const MaterialApp(home: Scaffold(body: CollaborationScreen())),
  );
}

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

  testWidgets('Shows empty state without collaborations', (tester) async {
    await tester.pumpWidget(collaborationTestApp([]));
    await tester.pumpAndSettle();

    expect(find.text('Project Collaboration'), findsOneWidget);
    expect(find.text('No collaborations yet'), findsOneWidget);
  });

  testWidgets('Displays open opportunities', (tester) async {
    await tester.pumpWidget(collaborationTestApp([robotics, art]));
    await tester.pumpAndSettle();

    expect(find.text('Campus Robotics'), findsOneWidget);
    expect(find.text('Digital Art Archive'), findsNothing);
    expect(find.text('1 project'), findsOneWidget);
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

  testWidgets('Opens Collaboration Details', (tester) async {
    await tester.pumpWidget(collaborationTestApp([robotics]));
    await tester.pumpAndSettle();

    final projectTitle = find.text('Campus Robotics');
    await tester.ensureVisible(projectTitle);
    await tester.pumpAndSettle();
    await tester.tap(projectTitle);
    await tester.pumpAndSettle();

    expect(find.byType(CollaborationDetailsScreen), findsOneWidget);
    expect(find.text('About this project'), findsOneWidget);
    expect(find.text('Skills needed'), findsOneWidget);
    expect(find.text('Team availability'), findsOneWidget);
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

    // Open the project.
    final card = find.text('Robotics Team Project');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    // Open the request form.
    final requestButton = find.widgetWithText(FilledButton, 'Request to join');
    await tester.ensureVisible(requestButton);
    await tester.pumpAndSettle();
    await tester.tap(requestButton);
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
    expect(find.text('Request pending'), findsOneWidget);

    // Withdraw the request.
    final withdraw = find.text('Withdraw request');
    await tester.ensureVisible(withdraw);
    await tester.pumpAndSettle();
    await tester.tap(withdraw);
    await tester.pumpAndSettle();

    // The request button should become available again.
    expect(
      find.widgetWithText(FilledButton, 'Request to join'),
      findsOneWidget,
    );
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

    final card = find.text('Closed Robotics Project');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    final requestButton = find.widgetWithText(FilledButton, 'Request to join');

    await tester.ensureVisible(requestButton);
    await tester.pumpAndSettle();

    // A closed project must not allow a new join request.
    expect(tester.widget<FilledButton>(requestButton).onPressed, isNull);
  });

  testWidgets('Students cannot join their own projects', (tester) async {
    final project = collaboration('own-project').copyWith(
      title: 'My Own Collaboration',
      ownerId: studentAda.uid,
      status: CollaborationStatus.open,
      maxCollaborators: 3,
      collaboratorIds: [],
    );

    await tester.pumpWidget(collaborationTestApp([project]));
    await tester.pumpAndSettle();

    final title = find.text('My Own Collaboration');
    await tester.ensureVisible(title);
    await tester.tap(title);
    await tester.pumpAndSettle();

    final joinButton = find.widgetWithText(FilledButton, 'Request to join');

    await tester.ensureVisible(joinButton);
    await tester.pumpAndSettle();

    expect(tester.widget<FilledButton>(joinButton).onPressed, isNull);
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

    final title = find.text('Verified Students Project');
    await tester.ensureVisible(title);
    await tester.tap(title);
    await tester.pumpAndSettle();

    final joinButton = find.widgetWithText(FilledButton, 'Request to join');

    await tester.ensureVisible(joinButton);
    await tester.pumpAndSettle();

    expect(tester.widget<FilledButton>(joinButton).onPressed, isNull);
  });
}

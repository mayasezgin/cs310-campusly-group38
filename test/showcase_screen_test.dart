import 'package:campusly/models/showcase.dart';
import 'package:campusly/screens/showcase_details_screen.dart';
import 'package:campusly/screens/showcase_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

Widget showcaseTestApp(List<Showcase> projects) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ClubAuthProvider>(
        create: (_) => ClubAuthProvider(FakeAuthService(signedIn: studentAda)),
      ),
      ...communityProviders(
        showcases: FakeShowcaseRepository(projects),
        collaborations: FakeCollaborationRepository(collaborations: []),
      ),
    ],
    child: const MaterialApp(home: Scaffold(body: ShowcaseScreen())),
  );
}

void main() {
  final firstProject = showcase('s1').copyWith(
    title: 'Campus Solar Tracker',
    description: 'An application monitoring solar energy.',
    tags: ['Flutter'],
  );

  final secondProject = showcase('s2').copyWith(
    title: 'Visual Story Archive',
    description: 'A collection of student design work.',
    tags: ['Design'],
  );

  testWidgets('Shows an empty state with no projects', (tester) async {
    await tester.pumpWidget(showcaseTestApp([]));
    await tester.pumpAndSettle();

    expect(find.text('Student Showcase'), findsOneWidget);
    expect(find.text('No student projects yet'), findsOneWidget);
  });

  testWidgets('Displays projects from ShowcaseProvider', (tester) async {
    await tester.pumpWidget(showcaseTestApp([firstProject, secondProject]));
    await tester.pumpAndSettle();

    expect(find.text('Campus Solar Tracker'), findsOneWidget);
    expect(find.text('Visual Story Archive'), findsOneWidget);
    expect(find.text('2 projects'), findsOneWidget);
  });

  testWidgets('Search filters projects by tags', (tester) async {
    await tester.pumpWidget(showcaseTestApp([firstProject, secondProject]));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Flutter');
    await tester.pumpAndSettle();

    expect(find.text('Campus Solar Tracker'), findsOneWidget);
    expect(find.text('Visual Story Archive'), findsNothing);
    expect(find.text('1 project'), findsOneWidget);
  });

  testWidgets('Tag chips filter projects', (tester) async {
    await tester.pumpWidget(showcaseTestApp([firstProject, secondProject]));
    await tester.pumpAndSettle();

    final designChip = find.widgetWithText(ChoiceChip, 'Design');

    await tester.ensureVisible(designChip);
    await tester.pumpAndSettle();
    await tester.tap(designChip);
    await tester.pumpAndSettle();

    expect(find.text('Visual Story Archive'), findsOneWidget);
    expect(find.text('Campus Solar Tracker'), findsNothing);
  });

  testWidgets('Tapping a project opens its details', (tester) async {
    await tester.pumpWidget(showcaseTestApp([firstProject]));
    await tester.pumpAndSettle();

    final projectTitle = find.text('Campus Solar Tracker');

    await tester.ensureVisible(projectTitle);
    await tester.pumpAndSettle();
    await tester.tap(projectTitle);
    await tester.pumpAndSettle();

    expect(find.byType(ShowcaseDetailsScreen), findsOneWidget);
    expect(find.text('About this project'), findsOneWidget);
    expect(
      find.text('An application monitoring solar energy.'),
      findsOneWidget,
    );
  });
}

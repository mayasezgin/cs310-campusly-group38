import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/screens/collaboration_screen.dart';
import 'package:campusly/screens/community/collaboration_form_screen.dart';
import 'package:campusly/screens/community/showcase_form_screen.dart';
import 'package:campusly/screens/community_discovery_screen.dart';
import 'package:campusly/screens/showcase_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/widgets/campusly_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// Which section the test asks for, and how often it asked, like the
/// Home shortcuts do.
typedef SectionRequest = ({CommunitySection section, int id});

/// The Community tab, signed in as [account] (a guest with [guest]).
Widget communityTestApp({
  ClubAccount account = studentAda,
  bool guest = false,
  ValueNotifier<SectionRequest>? request,
  double textScale = 1,
}) {
  final requests =
      request ??
      ValueNotifier<SectionRequest>((
        section: CommunitySection.showcase,
        id: 0,
      ));
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ClubAuthProvider>(
        create: (_) =>
            ClubAuthProvider(FakeAuthService(signedIn: guest ? null : account)),
      ),
      ...communityProviders(
        showcases: FakeShowcaseRepository([
          showcase('solar').copyWith(title: 'Campus Solar Tracker'),
          showcase(
            'story',
            daysAgo: 1,
            tags: ['Design'],
          ).copyWith(title: 'Visual Story Archive'),
        ]),
        collaborations: FakeCollaborationRepository(
          collaborations: [
            collaboration(
              'open',
              owner: studentBerk,
            ).copyWith(title: 'Robotics Team'),
            collaboration(
              'closed',
              owner: studentBerk,
              daysAgo: 1,
              status: CollaborationStatus.closed,
            ).copyWith(title: 'Archived Idea'),
          ],
        ),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      routes: {'/account': (_) => const Scaffold(body: Text('Account screen'))},
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ValueListenableBuilder<SectionRequest>(
          valueListenable: requests,
          builder: (context, value, _) => CommunityDiscoveryScreen(
            section: value.section,
            sectionRequestId: value.id,
          ),
        ),
      ),
    ),
  );
}

Finder createButton(String label) => find.widgetWithText(FilledButton, label);

Future<void> switchTo(WidgetTester tester, String section) async {
  await tester.tap(find.text(section));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('rapid showcase taps do not open duplicate detail routes', (
    tester,
  ) async {
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    // Call the card's tap handler twice before either navigation transition.
    // A second tester.tap after the first push can miss the old card.
    final projectCard = find.ancestor(
      of: find.text('Campus Solar Tracker'),
      matching: find.byType(CampuslyCard),
    );
    final onTap = tester.widget<CampuslyCard>(projectCard).onTap;
    expect(onTap, isNotNull);
    onTap!();
    onTap();
    await tester.pumpAndSettle();

    // One Back action must return to Community, not another details page.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Community'), findsOneWidget);
    expect(find.text('Campus Solar Tracker'), findsOneWidget);
  });

  testWidgets('remembers the selected Community section after reopening', (
    tester,
  ) async {
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();
    await switchTo(tester, 'Collaborate');
    expect(createButton('Post an Idea'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    expect(createButton('Post an Idea'), findsOneWidget);
  });

  testWidgets('a Home shortcut overrides the stored Community selection', (
    tester,
  ) async {
    final shortcut = ValueNotifier<SectionRequest>((
      section: CommunitySection.showcase,
      id: 0,
    ));
    addTearDown(shortcut.dispose);
    await tester.pumpWidget(communityTestApp(request: shortcut));
    await tester.pumpAndSettle();
    await switchTo(tester, 'Collaborate');

    shortcut.value = (section: CommunitySection.showcase, id: 1);
    await tester.pumpAndSettle();

    expect(createButton('Share Project'), findsOneWidget);
  });

  testWidgets('one compact header with the switch below it', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Community'), findsOneWidget);
    expect(
      tester.getRect(find.text('Showcase')).top,
      greaterThan(tester.getRect(find.text('Community')).bottom),
    );
    // No section headings or promotional text.
    for (final old in [
      'Student Showcase',
      'CREATED BY STUDENTS',
      'Explore student work',
      'Project Collaboration',
      'Find your next team',
    ]) {
      expect(find.text(old), findsNothing);
    }
    // Two projects fit on a phone, side by side, even with the wide test
    // font, which moves the button under the title.
    final first = tester.getRect(find.text('Campus Solar Tracker'));
    final second = tester.getRect(find.text('Visual Story Archive'));
    expect(second.top, first.top);
    expect(first.bottom, lessThan(844));
    expect(second.bottom, lessThan(844));
  });

  testWidgets('the create button shares the title row when there is room', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(700, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Community'));
    final button = tester.getRect(createButton('Share Project'));
    expect(button.top, lessThan(title.bottom));
    expect(button.right, closeTo(700 - 20, 0.5));
  });

  testWidgets('the create button follows the section', (tester) async {
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    expect(createButton('Share Project'), findsOneWidget);
    expect(createButton('Post an Idea'), findsNothing);

    await switchTo(tester, 'Collaborate');
    expect(createButton('Post an Idea'), findsOneWidget);
    expect(createButton('Share Project'), findsNothing);
  });

  testWidgets('Share Project opens the showcase form', (tester) async {
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    await tester.tap(createButton('Share Project'));
    await tester.pumpAndSettle();

    expect(find.byType(ShowcaseFormScreen), findsOneWidget);
    expect(find.text('Share a Project'), findsOneWidget);
  });

  testWidgets('Post an Idea opens the collaboration form', (tester) async {
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    await switchTo(tester, 'Collaborate');
    await tester.tap(createButton('Post an Idea'));
    await tester.pumpAndSettle();

    expect(find.byType(CollaborationFormScreen), findsOneWidget);
    expect(find.text('Find Teammates'), findsOneWidget);
  });

  testWidgets('unverified students are asked to verify first', (tester) async {
    await tester.pumpWidget(communityTestApp(account: unverifiedStudent));
    await tester.pumpAndSettle();

    await tester.tap(createButton('Share Project'));
    await tester.pumpAndSettle();

    expect(find.byType(ShowcaseFormScreen), findsNothing);
    expect(find.text('Verify your email address to continue.'), findsOneWidget);
  });

  testWidgets('club accounts are told only students can post', (tester) async {
    await tester.pumpWidget(communityTestApp(account: roboticsClub));
    await tester.pumpAndSettle();

    await switchTo(tester, 'Collaborate');
    await tester.tap(createButton('Post an Idea'));
    await tester.pumpAndSettle();

    expect(find.byType(CollaborationFormScreen), findsNothing);
    expect(
      find.text('Only student accounts can use this feature.'),
      findsOneWidget,
    );
  });

  testWidgets('guests can log in from the message', (tester) async {
    await tester.pumpWidget(communityTestApp(guest: true));
    await tester.pumpAndSettle();

    await tester.tap(createButton('Share Project'));
    await tester.pumpAndSettle();

    expect(find.byType(ShowcaseFormScreen), findsNothing);
    expect(
      find.text('Log in with a student account to continue.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(SnackBarAction, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Account screen'), findsOneWidget);
  });

  testWidgets('each section keeps its search and filters while the other '
      'is shown', (tester) async {
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Solar');
    await tester.pumpAndSettle();
    expect(find.text('Visual Story Archive'), findsNothing);

    await switchTo(tester, 'Collaborate');
    expect(find.byType(CollaborationScreen), findsOneWidget);
    expect(find.byType(ShowcaseScreen), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All projects'));
    await tester.pumpAndSettle();
    expect(find.text('Archived Idea'), findsOneWidget);

    await switchTo(tester, 'Showcase');
    expect(find.text('Solar'), findsOneWidget);
    expect(find.text('Campus Solar Tracker'), findsOneWidget);
    expect(find.text('Visual Story Archive'), findsNothing);

    await switchTo(tester, 'Collaborate');
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All projects'))
          .selected,
      isTrue,
    );
    expect(find.text('Archived Idea'), findsOneWidget);
  });

  testWidgets('Home shortcuts open the section they ask for', (tester) async {
    final request = ValueNotifier<SectionRequest>((
      section: CommunitySection.collaborate,
      id: 1,
    ));
    addTearDown(request.dispose);
    await tester.pumpWidget(communityTestApp(request: request));
    await tester.pumpAndSettle();
    expect(find.byType(CollaborationScreen), findsOneWidget);

    // The student switches; a rebuild doesn't undo it.
    await switchTo(tester, 'Showcase');
    request.value = (section: CommunitySection.collaborate, id: 1);
    await tester.pumpAndSettle();
    expect(find.byType(ShowcaseScreen), findsOneWidget);

    // A new request does.
    request.value = (section: CommunitySection.collaborate, id: 2);
    await tester.pumpAndSettle();
    expect(find.byType(CollaborationScreen), findsOneWidget);
    expect(createButton('Post an Idea'), findsOneWidget);
  });

  testWidgets('large text on a small phone moves the button under the '
      'title', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(communityTestApp(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final title = tester.getRect(find.text('Community'));
    final button = tester.getRect(createButton('Share Project'));
    expect(button.top, greaterThanOrEqualTo(title.bottom));
    expect(button.right, lessThanOrEqualTo(320));
  });

  testWidgets('wide screens keep the switch at a comfortable width', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(communityTestApp());
    await tester.pumpAndSettle();

    final segmented = tester.getRect(
      find.byType(SegmentedButton<CommunitySection>),
    );
    expect(segmented.width, lessThanOrEqualTo(440));
    // Aligned with the title, inside the centered page.
    expect(segmented.left, tester.getRect(find.text('Community')).left);
    expect(tester.takeException(), isNull);
  });
}

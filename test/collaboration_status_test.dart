import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/collaboration_request.dart';
import 'package:campusly/routes/club_routes.dart';
import 'package:campusly/screens/collaboration_details_screen.dart';
import 'package:campusly/screens/collaboration_screen.dart';
import 'package:campusly/screens/community/collaboration_manage_screen.dart';
import 'package:campusly/screens/community/my_community_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/theme/app_colors.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/widgets/bottom_action_bar.dart';
import 'package:campusly/widgets/community_tags.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_event_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// WCAG contrast ratio of two opaque colors.
double contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

/// Pumps [home] with the app's providers over [repository], signed in as
/// [account].
Future<void> pumpWith(
  WidgetTester tester,
  Widget home, {
  required FakeCollaborationRepository repository,
  ClubAccount account = studentAda,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MultiProvider(
      // New providers each time, so a second pump starts fresh.
      key: UniqueKey(),
      providers: [
        ChangeNotifierProvider(
          create: (_) => ClubAuthProvider(FakeAuthService(signedIn: account)),
        ),
        ChangeNotifierProvider(create: (_) => SavedEvents()),
        ChangeNotifierProvider(
          create: (_) => EventProvider(FakeEventRepository()),
        ),
        ...communityProviders(
          showcases: FakeShowcaseRepository([]),
          collaborations: repository,
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        routes: clubRoutes,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The badge showing [text], expected to be drawn as [status]: its icon,
/// and its tone for the text, the icon and the background.
void expectBadge(WidgetTester tester, String text, CommunityStatus status) {
  final label = find.text(text);
  expect(label, findsOneWidget, reason: text);
  final badge = find.ancestor(
    of: label,
    matching: find.byType(CommunityStatusBadge),
  );
  expect(badge, findsOneWidget, reason: '"$text" is a status badge');
  expect(
    tester.widget<CommunityStatusBadge>(badge).status,
    status,
    reason: text,
  );

  expect(
    tester.widget<Text>(label).style!.color,
    status.tone.foreground,
    reason: text,
  );
  final icon = tester.widget<Icon>(
    find.descendant(of: badge, matching: find.byType(Icon)),
  );
  expect(icon.icon, status.icon, reason: text);
  expect(icon.color, status.tone.foreground, reason: text);
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: badge, matching: find.byType(DecoratedBox)).first,
  );
  expect(
    (box.decoration as BoxDecoration).color,
    status.tone.background,
    reason: text,
  );
}

void main() {
  group('the status table', () {
    test('uses the agreed color for each state', () {
      expect(CommunityStatus.open.tone, AppColors.diningTone); // mint
      expect(CommunityStatus.pending.tone, AppColors.noticesTone); // amber
      expect(CommunityStatus.accepted.tone, AppColors.successTone); // green
      expect(CommunityStatus.declined.tone, AppColors.errorTone); // red
      expect(CommunityStatus.full.tone, AppColors.academicTone); // lavender
      expect(CommunityStatus.closed.tone, AppColors.inactiveTone); // grey
    });

    test('every state has its own label, icon and color', () {
      const states = CommunityStatus.values;
      expect(states.map((s) => s.label).toSet(), hasLength(states.length));
      expect(states.map((s) => s.icon).toSet(), hasLength(states.length));
      expect(
        states.map((s) => s.tone.background).toSet(),
        hasLength(states.length),
      );
      for (final status in states) {
        expect(status.label.trim(), isNotEmpty);
      }
    });

    test('every badge meets 4.5:1 text contrast', () {
      for (final status in CommunityStatus.values) {
        expect(
          contrast(status.tone.foreground, status.tone.background),
          greaterThanOrEqualTo(4.5),
          reason: status.name,
        );
      }
    });

    test('a collaboration is Closed, then Team full, then Open', () {
      CommunityStatus of({
        CollaborationStatus status = CollaborationStatus.open,
        List<String> collaboratorIds = const [],
      }) => CommunityStatus.of(
        collaboration(
          'p',
          maxCollaborators: 1,
          status: status,
          collaboratorIds: collaboratorIds,
        ),
      );

      expect(of(), CommunityStatus.open);
      expect(of(collaboratorIds: ['x']), CommunityStatus.full);
      expect(of(status: CollaborationStatus.closed), CommunityStatus.closed);
      expect(
        of(status: CollaborationStatus.closed, collaboratorIds: ['x']),
        CommunityStatus.closed,
      );
    });

    test('maps every request status, and adds none', () {
      expect(
        {
          for (final status in CollaborationRequestStatus.values)
            CommunityStatus.ofRequest(status),
        },
        {
          CommunityStatus.pending,
          CommunityStatus.accepted,
          CommunityStatus.declined,
        },
      );
    });
  });

  group('the badge', () {
    Future<void> showBadges(
      WidgetTester tester,
      List<Widget> badges, {
      double width = 390,
      double textScale = 1,
    }) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: badges,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('shows the icon and label in the state\'s colors', (
      tester,
    ) async {
      await showBadges(tester, [
        for (final status in CommunityStatus.values)
          CommunityStatusBadge(status: status),
      ]);
      for (final status in CommunityStatus.values) {
        expectBadge(tester, status.label, status);
      }
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('an open collaboration counts its spots, once', (tester) async {
      await showBadges(tester, [
        CollaborationStatusPill(collaboration: collaboration('two')),
        CollaborationStatusPill(
          collaboration: collaboration('one', collaboratorIds: ['x']),
        ),
        CollaborationStatusPill(
          collaboration: collaboration('quiet'),
          showSpots: false,
        ),
      ]);
      expectBadge(tester, '2 spots left', CommunityStatus.open);
      expectBadge(tester, '1 spot left', CommunityStatus.open);
      expectBadge(tester, 'Open', CommunityStatus.open);
    });

    testWidgets('a long label wraps in a narrow space with large text', (
      tester,
    ) async {
      await showBadges(
        tester,
        [
          const CommunityStatusBadge(
            status: CommunityStatus.pending,
            label: '12 new requests waiting for review',
          ),
          const CommunityStatusBadge(status: CommunityStatus.full),
        ],
        width: 120,
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      for (final badge in tester.widgetList(
        find.byType(CommunityStatusBadge),
      )) {
        expect(
          tester.getSize(find.byWidget(badge)).width,
          lessThanOrEqualTo(120),
        );
      }
    });
  });

  group('StatusBadgeRow', () {
    Future<void> showRow(
      WidgetTester tester, {
      required double width,
      double textScale = 1,
    }) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: StatusBadgeRow(
                  content: const Text('A project with a long title'),
                  badge: const CommunityStatusBadge(
                    status: CommunityStatus.declined,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('puts the badge at the end of the line when it fits', (
      tester,
    ) async {
      await showRow(tester, width: 600);
      final title = tester.getRect(find.text('A project with a long title'));
      final badge = tester.getRect(find.byType(CommunityStatusBadge));
      expect(badge.right, closeTo(600, 0.01));
      expect(badge.top, title.top);
      expect(title.right, lessThanOrEqualTo(badge.left));
    });

    testWidgets('moves the badge under the content when it would crowd it', (
      tester,
    ) async {
      await showRow(tester, width: 200, textScale: 2);
      expect(tester.takeException(), isNull);
      final title = tester.getRect(find.text('A project with a long title'));
      final badge = tester.getRect(find.byType(CommunityStatusBadge));
      expect(badge.top, greaterThan(title.bottom));
      expect(badge.left, 0);
      // The title keeps the full width.
      expect(title.width, closeTo(200, 0.01));
    });
  });

  group('every screen uses the same styles', () {
    final open = collaboration('open', maxCollaborators: 3);
    final full = collaboration(
      'full',
      owner: studentBerk,
      maxCollaborators: 1,
      collaboratorIds: [studentCem.uid],
    );
    final closed = collaboration(
      'closed',
      owner: studentBerk,
      status: CollaborationStatus.closed,
    );
    final accepted = collaboration('accepted', owner: studentBerk);
    final declined = collaboration('declined', owner: studentBerk);
    final pending = collaboration('pending', owner: studentBerk);

    FakeCollaborationRepository repository() => FakeCollaborationRepository(
      collaborations: [open, full, closed, accepted, declined, pending],
      requests: [
        collaborationRequest(open, studentBerk),
        collaborationRequest(
          accepted,
          studentAda,
          status: CollaborationRequestStatus.accepted,
        ),
        collaborationRequest(
          declined,
          studentAda,
          status: CollaborationRequestStatus.declined,
        ),
        collaborationRequest(pending, studentAda),
      ],
    );

    testWidgets('Collaboration discovery', (tester) async {
      await pumpWith(
        tester,
        const Scaffold(body: CollaborationScreen()),
        repository: repository(),
        size: const Size(390, 2400),
      );
      await tester.tap(find.text('All projects'));
      await tester.pumpAndSettle();

      expectBadge(tester, '3 spots left', CommunityStatus.open);
      expectBadge(tester, 'Team full', CommunityStatus.full);
      expectBadge(tester, 'Closed', CommunityStatus.closed);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('Collaboration Details', (tester) async {
      Future<void> details(Collaboration project) => pumpWith(
        tester,
        CollaborationDetailsScreen(collaborationId: project.id),
        repository: repository(),
        size: const Size(390, 1400),
      );

      // The header badge says Open, and the team size is counted once,
      // under Team availability.
      await details(accepted);
      expectBadge(tester, 'Open', CommunityStatus.open);
      expect(find.textContaining('spots left'), findsNothing);
      expect(find.text('2 spots available'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await details(full);
      expectBadge(tester, 'Team full', CommunityStatus.full);
      await details(closed);
      expectBadge(tester, 'Closed', CommunityStatus.closed);

      // The request box uses the request's icon and colors.
      for (final (project, title, status) in [
        (pending, 'Request pending', CommunityStatus.pending),
        (accepted, 'Request accepted', CommunityStatus.accepted),
        (declined, 'Request declined', CommunityStatus.declined),
      ]) {
        await details(project);
        // The status stays a compact bar under the page content.
        expect(find.text(project.title), findsOneWidget, reason: title);
        expect(
          tester.getSize(find.byType(BottomActionBar)).height,
          lessThan(150),
          reason: title,
        );
        final box = find.ancestor(
          of: find.text(title),
          matching: find.byType(Row),
        );
        final icon = tester.widget<Icon>(
          find.descendant(of: box.first, matching: find.byType(Icon)).first,
        );
        expect(icon.icon, status.icon, reason: title);
        expect(icon.color, status.tone.foreground, reason: title);
      }
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // A teammate without a request sees the Accepted style too, and the
      // page above it.
      final team = collaboration(
        'team',
        owner: studentBerk,
        collaboratorIds: [studentAda.uid],
      );
      await pumpWith(
        tester,
        CollaborationDetailsScreen(collaborationId: team.id),
        repository: FakeCollaborationRepository(collaborations: [team]),
        size: const Size(390, 1400),
      );
      expect(find.text(team.title), findsOneWidget);
      expect(
        tester.getSize(find.byType(BottomActionBar)).height,
        lessThan(150),
      );
      final icon = tester.widget<Icon>(
        find
            .descendant(
              of: find
                  .ancestor(
                    of: find.text('You are part of this team'),
                    matching: find.byType(Row),
                  )
                  .first,
              matching: find.byType(Icon),
            )
            .first,
      );
      expect(icon.icon, CommunityStatus.accepted.icon);
      expect(icon.color, CommunityStatus.accepted.tone.foreground);
    });

    testWidgets('My Collaborations', (tester) async {
      await pumpWith(
        tester,
        const MyCommunityScreen(initialTab: MyCommunityTab.collaborations),
        repository: repository(),
      );
      expectBadge(tester, 'Open', CommunityStatus.open);
      expectBadge(tester, '1 new request', CommunityStatus.pending);
      // The team size is written once, beside the request count.
      expect(find.text('0 of 3 teammates'), findsOneWidget);
      expect(find.textContaining('spots left'), findsNothing);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('Sent Requests', (tester) async {
      await pumpWith(
        tester,
        const MyCommunityScreen(initialTab: MyCommunityTab.requests),
        repository: repository(),
        size: const Size(390, 1400),
      );
      expectBadge(tester, 'Pending', CommunityStatus.pending);
      expectBadge(tester, 'Accepted', CommunityStatus.accepted);
      expectBadge(tester, 'Declined', CommunityStatus.declined);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('Manage Project', (tester) async {
      await pumpWith(
        tester,
        CollaborationManageScreen(collaborationId: open.id),
        repository: repository(),
        size: const Size(390, 1400),
      );
      expectBadge(tester, 'Open', CommunityStatus.open);
      expectBadge(tester, 'Pending', CommunityStatus.pending);
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // A full team's note uses the Team full icon and color.
      await pumpWith(
        tester,
        CollaborationManageScreen(collaborationId: full.id),
        repository: FakeCollaborationRepository(
          collaborations: [full],
          requests: [collaborationRequest(full, studentAda)],
        ),
        account: studentBerk,
        size: const Size(390, 1400),
      );
      expectBadge(tester, 'Team full', CommunityStatus.full);
      final note = find.ancestor(
        of: find.textContaining('Your project is full.'),
        matching: find.byType(Row),
      );
      final icon = tester.widget<Icon>(
        find.descendant(of: note.first, matching: find.byType(Icon)),
      );
      expect(icon.icon, CommunityStatus.full.icon);
      expect(icon.color, CommunityStatus.full.tone.foreground);
    });

    testWidgets('long titles and large text on a small phone', (tester) async {
      final long = collaboration(
        'with a very long title that needs more than one line to fit',
        owner: studentBerk,
      );
      final repo = FakeCollaborationRepository(
        collaborations: [long, open],
        requests: [
          collaborationRequest(
            long,
            studentAda,
            status: CollaborationRequestStatus.declined,
          ),
          collaborationRequest(open, studentBerk),
        ],
      );
      for (final screen in [
        const MyCommunityScreen(initialTab: MyCommunityTab.requests),
        const MyCommunityScreen(initialTab: MyCommunityTab.collaborations),
        CollaborationManageScreen(collaborationId: open.id),
        const Scaffold(body: CollaborationScreen()),
      ]) {
        await pumpWith(
          tester,
          screen,
          repository: repo,
          size: const Size(320, 568),
          textScale: 2,
        );
        expect(tester.takeException(), isNull, reason: '$screen');
        final badge = find.byType(CommunityStatusBadge).first;
        await tester.ensureVisible(badge);
        await tester.pumpAndSettle();
        final rect = tester.getRect(badge);
        expect(rect.left, greaterThanOrEqualTo(0), reason: '$screen');
        expect(rect.right, lessThanOrEqualTo(320), reason: '$screen');
      }
    });
  });
}

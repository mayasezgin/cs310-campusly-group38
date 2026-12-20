import 'dart:async';

import 'package:campusly/data/sample_menus.dart';
import 'package:campusly/main.dart';
import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/models/showcase.dart';
import 'package:campusly/screens/collaboration_screen.dart';
import 'package:campusly/screens/community/my_community_screen.dart';
import 'package:campusly/screens/events_screen.dart';
import 'package:campusly/screens/home_screen.dart';
import 'package:campusly/screens/saved_screen.dart';
import 'package:campusly/screens/showcase_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/menu_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:campusly/theme/app_colors.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/widgets/campusly_chip.dart';
import 'package:campusly/widgets/club_event_card.dart';
import 'package:campusly/widgets/compact_event_card.dart';
import 'package:campusly/widgets/empty_state.dart';
import 'package:campusly/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_event_repository.dart';
import 'fakes/fake_menu_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// Sets the screen to [size] at [textScale] until the test ends.
void _useScreen(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Turns on the system setting to reduce motion until the test ends.
void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Widget _page(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: child),
);

Event _event(
  String id, {
  String title = 'Robot Night',
  EventCategory category = EventCategory.clubs,
  int day = 10,
}) => Event(
  id: id,
  title: title,
  description: 'Build and race small robots.',
  startAt: DateTime(2030, 3, day, 18),
  endAt: DateTime(2030, 3, day, 20),
  location: 'FENS G032',
  category: category,
  organizerName: 'Robotics Club',
  ownerId: 'club-robotics',
);

/// Events that never arrive, so the screens stay loading.
class _PendingEvents extends FakeEventRepository {
  final _never = StreamController<List<Event>>.broadcast();

  @override
  Stream<List<Event>> watchEvents() => _never.stream;
}

/// Projects that never arrive.
class _PendingShowcases extends FakeShowcaseRepository {
  final _never = StreamController<List<Showcase>>.broadcast();

  @override
  Stream<List<Showcase>> watchShowcases() => _never.stream;
}

/// Collaborations that never arrive.
class _PendingCollaborations extends FakeCollaborationRepository {
  final _never = StreamController<List<Collaboration>>.broadcast();

  @override
  Stream<List<Collaboration>> watchCollaborations() => _never.stream;
}

/// A Community screen with in-memory data, signed in as [account].
Widget _community(
  Widget screen, {
  ClubAccount? account = studentAda,
  FakeShowcaseRepository? showcases,
  FakeCollaborationRepository? collaborations,
}) => MultiProvider(
  key: UniqueKey(),
  providers: [
    ChangeNotifierProvider<ClubAuthProvider>(
      create: (_) => ClubAuthProvider(FakeAuthService(signedIn: account)),
    ),
    ...communityProviders(
      showcases: showcases ?? FakeShowcaseRepository([]),
      collaborations: collaborations ?? FakeCollaborationRepository(),
    ),
  ],
  child: _page(screen),
);

/// Every Material button: filled, outlined, text or elevated.
final _buttons = find.byWidgetPredicate(
  (widget) => widget is ButtonStyleButton,
);

Finder _skeletonsNamed(String type) => find.byWidgetPredicate(
  (widget) => widget.runtimeType.toString() == type,
  skipOffstage: false,
);

double _opacityOf(WidgetTester tester, Finder pulse) => tester
    .widget<FadeTransition>(
      find
          .descendant(
            of: pulse,
            matching: find.byType(FadeTransition, skipOffstage: false),
            skipOffstage: false,
          )
          .first,
    )
    .opacity
    .value;

void main() {
  group('empty state', () {
    Widget allKinds({VoidCallback? onAction}) => SingleChildScrollView(
      child: Column(
        children: [
          EmptyState(
            title: 'Nothing yet',
            message: 'Add the first one.',
            actionLabel: 'Add one',
            onAction: onAction,
          ),
          EmptyState.noResults(
            title: 'No matches',
            message: 'Try another search.',
            onClear: onAction,
          ),
          const EmptyState(
            kind: EmptyStateKind.unavailable,
            title: 'Unavailable',
            message: 'It was removed.',
          ),
          EmptyState.error(
            title: 'Could not load',
            message: 'No internet connection.',
            onRetry: onAction,
          ),
        ],
      ),
    );

    testWidgets('each kind has its own icon, colors and kind of action', (
      tester,
    ) async {
      var actions = 0;
      await tester.pumpWidget(_page(allKinds(onAction: () => actions++)));

      for (final kind in EmptyStateKind.values) {
        final icon = tester.widget<Icon>(find.byIcon(kind.icon));
        expect(icon.color, kind.tone.foreground, reason: kind.name);
      }
      expect(EmptyStateKind.error.icon, Icons.cloud_off_outlined);
      expect(EmptyStateKind.noResults.icon, Icons.search_off);
      expect(EmptyStateKind.error.tone, AppColors.errorTone);

      // Going on or retrying is filled, recovering from a search outlined.
      expect(find.widgetWithText(FilledButton, 'Add one'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Try Again'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Clear search and filters'),
        findsOneWidget,
      );
      // Unavailable content has nothing to do.
      expect(_buttons, findsNWidgets(3));

      for (final label in ['Try Again', 'Clear search and filters']) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
      }
      expect(actions, 2);
    });

    testWidgets('shows no buttons without callbacks', (tester) async {
      await tester.pumpWidget(_page(allKinds()));

      expect(_buttons, findsNothing);
      expect(find.text('Try Again'), findsNothing);
    });

    testWidgets('a load error is announced to screen readers', (tester) async {
      await tester.pumpWidget(_page(allKinds()));

      Finder liveRegionAbove(String text) => find.ancestor(
        of: find.text(text),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.liveRegion == true,
        ),
      );
      expect(liveRegionAbove('Could not load'), findsOneWidget);
      expect(liveRegionAbove('Nothing yet'), findsNothing);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      _useScreen(tester, size: const Size(320, 568), textScale: 2);
      await tester.pumpWidget(_page(allKinds(onAction: () {})));

      expect(tester.takeException(), isNull);
      final button = tester.getRect(
        find.widgetWithText(FilledButton, 'Add one'),
      );
      expect(button.width, lessThanOrEqualTo(320));
      expect(button.height, greaterThanOrEqualTo(48));
    });

    testWidgets('keeps lines short on a tablet', (tester) async {
      _useScreen(tester, size: const Size(1024, 1366));
      await tester.pumpWidget(_page(allKinds()));

      expect(
        tester.getSize(find.text('Add the first one.')).width,
        lessThanOrEqualTo(EmptyState.maxTextWidth),
      );
      // Centered on the page.
      expect(
        tester.getCenter(find.text('Nothing yet')).dx,
        moreOrLessEquals(512, epsilon: 1),
      );
    });

    testWidgets('a compact one puts the icon beside the text', (tester) async {
      await tester.pumpWidget(
        _page(
          EmptyState.error(
            compact: true,
            framed: false,
            title: "Could not load today's menu",
            message: 'No internet connection.',
            onRetry: () {},
          ),
        ),
      );

      final icon = tester.getRect(find.byIcon(Icons.cloud_off_outlined));
      final title = tester.getRect(find.text("Could not load today's menu"));
      expect(icon.right, lessThan(title.left));
      expect(find.widgetWithText(TextButton, 'Try Again'), findsOneWidget);
    });
  });

  group('search and filter recovery', () {
    testWidgets('Events says which search found nothing, then clears it', (
      tester,
    ) async {
      final saved = SavedEvents();
      addTearDown(saved.dispose);
      await tester.pumpWidget(
        _page(
          EventsScreen(
            events: [
              _event('a'),
              _event('b', title: 'Jazz Night', day: 12),
            ],
            savedEvents: saved,
            now: DateTime(2030, 3, 1),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'chess');
      await tester.pumpAndSettle();
      expect(find.text('No matching events'), findsOneWidget);
      expect(
        find.text('No event, place or club matches "chess".'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.search_off), findsOneWidget);

      await tester.tap(find.text('Clear search and filters'));
      await tester.pumpAndSettle();
      expect(find.text('Robot Night'), findsOneWidget);
      expect(find.text('Jazz Night', skipOffstage: false), findsOneWidget);
      expect(find.widgetWithText(TextField, 'chess'), findsNothing);

      // A category with no events says so.
      final sports = find.widgetWithText(ChoiceChip, 'Sports');
      await tester.ensureVisible(sports);
      await tester.tap(sports);
      await tester.pumpAndSettle();
      expect(find.text('There are no upcoming Sports events.'), findsOneWidget);
    });

    testWidgets('Showcase clears the search and skill from no results', (
      tester,
    ) async {
      await tester.pumpWidget(
        _community(
          const ShowcaseScreen(),
          showcases: FakeShowcaseRepository([
            showcase('p1', tags: ['Flutter']),
            showcase('p2', tags: ['Design']),
          ]),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(CampuslyChip, 'Design'));
      await tester.enterText(find.byType(TextField), 'Showcase p1');
      await tester.pumpAndSettle();
      expect(find.text('No matching projects'), findsOneWidget);

      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Clear search and filters'),
      );
      await tester.pumpAndSettle();
      expect(find.text('No matching projects'), findsNothing);
      expect(find.text('Showcase p1'), findsOneWidget);
      expect(find.text('Showcase p2'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('Showcase with no projects adds no second Share button', (
      tester,
    ) async {
      await tester.pumpWidget(_community(const ShowcaseScreen()));
      await tester.pumpAndSettle();

      expect(find.text('No student projects yet'), findsOneWidget);
      // Share Project lives in the Community header.
      expect(_buttons, findsNothing);
    });

    testWidgets('Collaborate offers all projects when none is open', (
      tester,
    ) async {
      await tester.pumpWidget(
        _community(
          const CollaborationScreen(),
          collaborations: FakeCollaborationRepository(
            collaborations: [
              collaboration('c1', status: CollaborationStatus.closed),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No open opportunities'), findsOneWidget);
      await tester.tap(find.text('Browse all projects'));
      await tester.pumpAndSettle();
      expect(find.text('Project c1'), findsOneWidget);
    });

    testWidgets('Collaborate clears a search that found nothing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _community(
          const CollaborationScreen(),
          collaborations: FakeCollaborationRepository(
            collaborations: [collaboration('c1')],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'robotics');
      await tester.pumpAndSettle();
      expect(find.text('No matching projects'), findsOneWidget);
      expect(
        find.textContaining('No open project matches "robotics"'),
        findsOneWidget,
      );

      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Project c1'), findsOneWidget);
    });

    testWidgets('Saved tells nothing saved from saved events that are gone', (
      tester,
    ) async {
      var explored = 0;
      Future<void> pumpSaved(
        SavedEvents saved, {
        List<Event>? events,
        String? error,
      }) async {
        await tester.pumpWidget(
          _page(
            SavedScreen(
              key: UniqueKey(),
              events: events ?? [_event('a')],
              savedEvents: saved,
              loadError: error,
              onRetry: () {},
              onExploreEvents: () => explored++,
            ),
          ),
        );
      }

      await pumpSaved(SavedEvents());
      expect(find.text('Nothing saved yet'), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_outline), findsOneWidget);
      await tester.tap(find.text('Explore Events'));
      expect(explored, 1);

      await pumpSaved(SavedEvents()..save('removed'));
      expect(
        find.text('Your saved events are no longer listed'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
      await tester.tap(find.text('Explore Events'));
      expect(explored, 2);

      await pumpSaved(
        SavedEvents()..save('a'),
        events: const [],
        error: 'No connection.',
      );
      expect(find.text('Could not load your saved events'), findsOneWidget);
      expect(find.text('No connection.'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });
  });

  group('skeleton', () {
    Widget pulse() => _page(
      const SkeletonPulse(
        label: 'Loading things',
        child: SkeletonBlock(width: 100, height: 40),
      ),
    );

    testWidgets('pulses gently, then stops when it is removed', (tester) async {
      await tester.pumpWidget(pulse());
      final finder = find.byType(SkeletonPulse);
      expect(_opacityOf(tester, finder), 1);

      await tester.pump(SkeletonPulse.duration ~/ 2);
      final half = _opacityOf(tester, finder);
      expect(half, lessThan(1));
      expect(half, greaterThan(SkeletonPulse.minOpacity));
      await tester.pump(SkeletonPulse.duration ~/ 2);
      expect(
        _opacityOf(tester, finder),
        moreOrLessEquals(SkeletonPulse.minOpacity),
      );
      expect(tester.binding.hasScheduledFrame, isTrue);

      // The content arrives: the animation stops with the placeholder, so
      // the screen settles.
      await tester.pumpWidget(_page(const Text('Loaded')));
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonPulse), findsNothing);
    });

    testWidgets('keeps still when the system reduces motion', (tester) async {
      _reduceMotion(tester);
      await tester.pumpWidget(pulse());

      await tester.pump(const Duration(milliseconds: 450));
      expect(_opacityOf(tester, find.byType(SkeletonPulse)), 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
      // Nothing keeps running.
      await tester.pumpAndSettle();
    });

    testWidgets('stops when reduced motion is turned on', (tester) async {
      Widget withMotion({required bool reduced}) => MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: const SkeletonPulse(
              label: 'Loading things',
              child: SkeletonBlock(width: 100, height: 40),
            ),
          ),
        ),
      );
      await tester.pumpWidget(withMotion(reduced: false));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_opacityOf(tester, find.byType(SkeletonPulse)), lessThan(1));

      await tester.pumpWidget(withMotion(reduced: true));
      await tester.pump();
      expect(_opacityOf(tester, find.byType(SkeletonPulse)), 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('reads as one label to screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _page(
          SkeletonPulse(
            label: 'Loading things',
            child: Column(
              children: [
                SkeletonLine(style: ThemeData().textTheme.bodyMedium),
                const SkeletonBlock(width: 40, height: 40),
              ],
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Loading things'), findsOneWidget);
      // The invisible measuring text is not read.
      expect(find.bySemanticsLabel('\u200B'), findsNothing);
      semantics.dispose();
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('a line is as tall as its text at ${scale}x', (tester) async {
        _useScreen(tester, textScale: scale);
        final style = AppTheme.light().textTheme.bodyMedium;
        await tester.pumpWidget(
          _page(
            Column(
              children: [
                SizedBox(
                  key: const Key('line'),
                  width: 200,
                  child: SkeletonLine(style: style, widthFactor: 0.5),
                ),
                Text('Ag', key: const Key('text'), style: style),
              ],
            ),
          ),
        );

        expect(
          tester.getSize(find.byKey(const Key('line'))).height,
          tester.getSize(find.byKey(const Key('text'))).height,
        );
        // Half as wide as the space.
        final bar = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('line')),
            matching: find.byType(DecoratedBox),
          ),
        );
        expect(bar.width, 100);
      });

      testWidgets('card placeholders are the size of the cards at ${scale}x', (
        tester,
      ) async {
        _useScreen(tester, textScale: scale);
        final saved = SavedEvents();
        addTearDown(saved.dispose);
        final event = _event('a', title: 'Robots');
        await tester.pumpWidget(
          _page(
            SizedBox(
              width: 390,
              child: Column(
                children: [
                  const CompactEventCardSkeleton(key: Key('compact-skeleton')),
                  CompactEventCard(
                    key: const Key('compact'),
                    event: event,
                    onTap: () {},
                    onToggleSaved: () {},
                    now: DateTime(2030, 3, 1),
                  ),
                  const ClubEventCardSkeleton(key: Key('club-skeleton')),
                  ClubEventCard(key: const Key('club'), event: event),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          tester.getSize(find.byKey(const Key('compact-skeleton'))).height,
          moreOrLessEquals(
            tester.getSize(find.byKey(const Key('compact'))).height,
            epsilon: 1,
          ),
        );
        expect(
          tester.getSize(find.byKey(const Key('club-skeleton'))).height,
          moreOrLessEquals(
            tester.getSize(find.byKey(const Key('club'))).height,
            epsilon: 1,
          ),
        );
      });
    }

    testWidgets('Events keeps its search and filters in place while loading', (
      tester,
    ) async {
      final saved = SavedEvents();
      addTearDown(saved.dispose);
      Widget events({required bool loading}) => _page(
        EventsScreen(
          events: loading ? const [] : [_event('a'), _event('b', day: 12)],
          savedEvents: saved,
          isLoading: loading,
          now: DateTime(2030, 3, 1),
        ),
      );

      await tester.pumpWidget(events(loading: true));
      final search = tester.getRect(find.byType(TextField));
      final chip = tester.getRect(find.widgetWithText(ChoiceChip, 'All'));
      expect(find.byType(CompactEventCardSkeleton), findsWidgets);

      await tester.pumpWidget(events(loading: false));
      await tester.pump();
      expect(tester.getRect(find.byType(TextField)), search);
      expect(tester.getRect(find.widgetWithText(ChoiceChip, 'All')), chip);
      expect(find.byType(SkeletonPulse), findsNothing);
    });

    for (final (width, columns) in [(390.0, 2), (1000.0, 4)]) {
      testWidgets('Showcase shows $columns placeholder columns at $width', (
        tester,
      ) async {
        _useScreen(tester, size: Size(width, 900));
        await tester.pumpWidget(
          _community(const ShowcaseScreen(), showcases: _PendingShowcases()),
        );
        await tester.pump();

        expect(
          _skeletonsNamed('_PortfolioCardSkeleton'),
          findsNWidgets(columns * 2),
        );
        expect(
          find.bySemanticsLabel('Loading student projects'),
          findsOneWidget,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });
    }

    testWidgets('Collaborate and My Community show card placeholders', (
      tester,
    ) async {
      await tester.pumpWidget(
        _community(
          const CollaborationScreen(),
          collaborations: _PendingCollaborations(),
        ),
      );
      await tester.pump();
      expect(find.byType(SkeletonCard), findsNWidgets(3));
      expect(find.bySemanticsLabel('Loading collaborations'), findsOneWidget);

      await tester.pumpWidget(
        _community(const MyCommunityScreen(), showcases: _PendingShowcases()),
      );
      await tester.pump();
      expect(find.byType(SkeletonCard), findsNWidgets(2));
      expect(find.bySemanticsLabel('Loading your projects'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('placeholders on hidden tabs pause until the tab shows', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ClubAuthProvider>(
              create: (_) => ClubAuthProvider(FakeAuthService()),
            ),
            ...communityProviders(
              showcases: FakeShowcaseRepository([]),
              collaborations: FakeCollaborationRepository(),
            ),
            ChangeNotifierProvider(create: (_) => SavedEvents()),
            ChangeNotifierProvider(create: (_) => UserPreferences()),
            ChangeNotifierProvider(
              create: (_) => EventProvider(_PendingEvents()),
            ),
            ChangeNotifierProvider(
              create: (_) => MenuProvider(FakeMenuRepository(sampleMenus())),
            ),
          ],
          child: const CampuslyApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      Finder pulsesIn(Type screen) => find.descendant(
        of: find.byType(screen, skipOffstage: false),
        matching: find.byType(SkeletonPulse, skipOffstage: false),
      );
      bool ticking(Finder pulse) =>
          TickerMode.valuesOf(tester.element(pulse.first)).enabled;

      expect(pulsesIn(HomeScreen), findsWidgets);
      expect(pulsesIn(EventsScreen), findsOneWidget);
      expect(ticking(pulsesIn(HomeScreen)), isTrue);
      expect(ticking(pulsesIn(EventsScreen)), isFalse);

      // The hidden Events placeholders keep still.
      final hidden = _opacityOf(tester, pulsesIn(EventsScreen));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_opacityOf(tester, pulsesIn(EventsScreen)), hidden);

      await tester.tap(find.text('Events'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(ticking(pulsesIn(EventsScreen)), isTrue);
      expect(ticking(pulsesIn(HomeScreen)), isFalse);
      await tester.pump(const Duration(milliseconds: 400));
      expect(_opacityOf(tester, pulsesIn(EventsScreen)), isNot(hidden));
    });
  });

  group('permissions', () {
    testWidgets('My Projects has a single Share Project action', (
      tester,
    ) async {
      await tester.pumpWidget(_community(const MyCommunityScreen()));
      await tester.pumpAndSettle();

      expect(find.text('No projects yet'), findsOneWidget);
      expect(find.text('Share Project'), findsOneWidget);
    });

    testWidgets('a club sees that a student account is needed', (tester) async {
      await tester.pumpWidget(
        _community(const MyCommunityScreen(), account: roboticsClub),
      );
      await tester.pumpAndSettle();

      expect(find.text('Student account needed'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.text('Share Project'), findsNothing);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.lock_outline)).color,
        EmptyStateKind.unavailable.tone.foreground,
      );
    });
  });
}

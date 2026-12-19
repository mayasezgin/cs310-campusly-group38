import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/models/menu.dart';
import 'package:campusly/models/user_profile.dart';
import 'package:campusly/routes/app_tab.dart';
import 'package:campusly/screens/community_discovery_screen.dart';
import 'package:campusly/screens/event_details_screen.dart';
import 'package:campusly/screens/home_screen.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/widgets/compact_event_card.dart';
import 'package:campusly/widgets/event_poster.dart';

import 'fakes/community_fixtures.dart';

/// Monday, 7 January 2030, 09:00.
final _now = DateTime(2030, 1, 7, 9);

Event _event(String id, String title, DateTime start) => Event(
  id: id,
  title: title,
  description: 'Campus activity',
  startAt: start,
  endAt: start.add(const Duration(hours: 1)),
  location: 'Student Center',
  category: EventCategory.social,
  organizerName: 'Student Council',
);

void main() {
  late SavedEvents savedEvents;

  setUp(() {
    savedEvents = SavedEvents();
  });

  tearDown(() {
    savedEvents.dispose();
  });

  Future<void> showHome(
    WidgetTester tester, {
    List<Event>? events,
    bool isLoading = false,
    String? error,
    VoidCallback? onRetry,
    Menu? todayMenu,
    bool isLoadingMenu = false,
    String? menuLoadError,
    VoidCallback? onRetryMenu,
    ValueChanged<int>? onTabSelected,
    ValueChanged<CommunitySection>? onCommunitySectionSelected,
    ValueChanged<String>? onSearchSubmitted,
    ClubAccount? account,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: HomeScreen(
            savedEvents: savedEvents,
            now: _now,
            account: account,
            events: events,
            isLoadingEvents: isLoading,
            eventsLoadError: error,
            onRetryEvents: onRetry,
            todayMenu: todayMenu,
            isLoadingMenu: isLoadingMenu,
            menuLoadError: menuLoadError,
            onRetryMenu: onRetryMenu,
            onTabSelected: onTabSelected,
            onCommunitySectionSelected: onCommunitySectionSelected,
            onSearchSubmitted: onSearchSubmitted,
          ),
        ),
      ),
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  group('header and greeting', () {
    testWidgets('greets a signed-in student by first name', (tester) async {
      await showHome(tester, events: const [], account: studentAda);

      expect(find.text('Hello, Ada.'), findsOneWidget);
    });

    testWidgets('greets a guest without a name', (tester) async {
      await showHome(tester, events: const []);

      expect(find.text('Hello there.'), findsOneWidget);
    });

    test(
      'greets a club by its full name, and an unnamed account as a guest',
      () {
        const club = ClubAccount(
          uid: 'club-1',
          email: 'robotics@university.edu',
          clubName: 'Robotics Club',
          emailVerified: true,
        );
        const unnamed = ClubAccount(
          uid: 'new',
          email: 'new@university.edu',
          clubName: '  ',
          emailVerified: true,
          role: UserRole.student,
        );

        expect(HomeScreen.greetingFor(club), 'Hello, Robotics Club.');
        expect(HomeScreen.greetingFor(unnamed), 'Hello there.');
        expect(HomeScreen.greetingFor(null), 'Hello there.');
      },
    );

    testWidgets('shows the current date', (tester) async {
      await showHome(tester, events: const []);

      expect(find.text('MONDAY, 7 JANUARY'), findsOneWidget);
      expect(
        HomeScreen.formatDate(DateTime(2026, 12, 19)),
        'Saturday, 19 December',
      );
    });

    testWidgets('has Profile access instead of notifications and slogans', (
      tester,
    ) async {
      final selectedTabs = <int>[];
      await showHome(tester, events: const [], onTabSelected: selectedTabs.add);

      expect(find.byTooltip('Notifications'), findsNothing);
      expect(find.text('YOUR CAMPUS, CONNECTED.'), findsNothing);
      expect(find.text('Club login'), findsNothing);

      await tester.tap(find.byTooltip('Profile'));
      expect(selectedTabs, [AppTab.profile.index]);
    });

    testWidgets('a search is passed on when submitted', (tester) async {
      final searches = <String>[];
      await showHome(tester, events: const [], onSearchSubmitted: searches.add);

      await tester.enterText(find.byType(TextField), 'game');
      await tester.testTextInput.receiveAction(TextInputAction.search);

      expect(searches, ['game']);
    });
  });

  group('campus summary', () {
    testWidgets('counts the supplied upcoming events', (tester) async {
      await showHome(
        tester,
        events: [
          _event('a', 'Today', _now.add(const Duration(hours: 2))),
          _event('b', 'This week', _now.add(const Duration(days: 6))),
          _event('c', 'Next week', _now.add(const Duration(days: 8))),
          _event('d', 'Next month', _now.add(const Duration(days: 30))),
        ],
      );

      expect(
        find.text('4 upcoming events', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('2 in the next 7 days'), findsOneWidget);
    });

    testWidgets('uses the singular for one event', (tester) async {
      await showHome(
        tester,
        events: [_event('a', 'Only Event', _now.add(const Duration(days: 1)))],
      );

      expect(find.text('1 upcoming event', findRichText: true), findsOneWidget);
      expect(find.text('1 in the next 7 days'), findsOneWidget);
    });

    testWidgets('Browse events opens the Events tab', (tester) async {
      final selectedTabs = <int>[];
      await showHome(tester, events: const [], onTabSelected: selectedTabs.add);

      await tapText(tester, 'Browse events');

      expect(selectedTabs, [AppTab.events.index]);
    });

    testWidgets('Home shows events loading state', (tester) async {
      await showHome(tester, isLoading: true);

      expect(find.text('Loading upcoming events...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Upcoming events'), findsNothing);
      expect(find.text('Browse events'), findsOneWidget);
    });

    testWidgets('Home shows empty events state', (tester) async {
      await showHome(tester, events: []);

      expect(find.text('No upcoming events yet.'), findsOneWidget);
      expect(find.text('Upcoming events'), findsNothing);
      expect(find.text('Browse events'), findsOneWidget);
    });

    testWidgets('Home shows events loading error', (tester) async {
      await showHome(tester, events: [], error: 'Network error');

      expect(find.text('Could not load upcoming events.'), findsOneWidget);
      expect(find.text('Upcoming events'), findsNothing);
    });

    testWidgets('Home events retry button works', (tester) async {
      int retries = 0;

      await showHome(
        tester,
        events: [],
        error: 'Network error',
        onRetry: () {
          retries++;
        },
      );

      await tapText(tester, 'Try Again');

      expect(retries, 1);
    });
  });

  group('shortcuts', () {
    const labels = ['Dining', 'Saved', 'Showcase', 'Teams'];

    testWidgets('shows Dining, Saved, Showcase and Teams in one row', (
      tester,
    ) async {
      await showHome(tester, events: const []);

      final tops = {
        for (final label in labels) tester.getTopLeft(find.text(label)).dy,
      };
      expect(tops, hasLength(1));
      final lefts = [
        for (final label in labels) tester.getTopLeft(find.text(label)).dx,
      ];
      expect(lefts, orderedEquals([...lefts]..sort()));

      // The old tiles and headings are gone.
      for (final old in ['Explore campus', 'Clubs', 'Community', 'Events']) {
        expect(find.text(old), findsNothing, reason: old);
      }
    });

    testWidgets('each shortcut is at least 48 dp tall and wide', (
      tester,
    ) async {
      await showHome(tester, events: const []);

      for (final label in labels) {
        final target = tester.getSize(
          find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
        );
        expect(target.width, greaterThanOrEqualTo(48), reason: label);
        expect(target.height, greaterThanOrEqualTo(48), reason: label);
      }
    });

    testWidgets('Dining selects the Dining tab and Showcase and Teams open '
        'their Community sections', (tester) async {
      final selectedTabs = <int>[];
      final sections = <CommunitySection>[];
      await showHome(
        tester,
        events: const [],
        onTabSelected: selectedTabs.add,
        onCommunitySectionSelected: sections.add,
      );

      await tapText(tester, 'Dining');
      await tapText(tester, 'Showcase');
      await tapText(tester, 'Teams');

      expect(selectedTabs, [AppTab.dining.index]);
      expect(sections, [
        CommunitySection.showcase,
        CommunitySection.collaborate,
      ]);
    });
  });

  group('upcoming events', () {
    final events = [
      _event('4', 'Fourth Event', DateTime(2030, 1, 20, 18)),
      _event('1', 'First Event', DateTime(2030, 1, 10, 10, 30)),
      _event('3', 'Third Event', DateTime(2030, 1, 15, 9)),
      _event('2', 'Second Event', DateTime(2030, 1, 12, 14)),
    ];

    testWidgets('Home lists the earliest three supplied events', (
      tester,
    ) async {
      await showHome(tester, events: events);

      final titles = ['First Event', 'Second Event', 'Third Event'];
      final tops = [
        for (final title in titles) tester.getTopLeft(find.text(title)).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.text('Fourth Event'), findsNothing);
    });

    testWidgets('a row shows the poster, date, time and place', (tester) async {
      final semantics = tester.ensureSemantics();
      await showHome(tester, events: events);

      // The row shows "Thu 10 Jan · 10:30"; screen readers hear the date
      // written out as part of the row.
      expect(find.text('Thu 10 Jan · 10:30'), findsOneWidget);
      // Events without a poster show their category artwork.
      expect(find.byType(EventPoster), findsNWidgets(3));
      expect(
        find.bySemanticsLabel(
          RegExp(
            'Thursday, 10 January at 10:30.*First Event.*Student Center',
            dotAll: true,
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Student Center'), findsNWidgets(3));
      semantics.dispose();
    });

    testWidgets('rows with a poster thumbnail are no taller than before', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await showHome(
        tester,
        events: [
          _event(
            '1',
            'Chess',
            DateTime(2030, 1, 10, 10, 30),
          ).copyWith(imageUrl: 'https://images.example.com/chess.png'),
        ],
      );

      // The rows with a date badge were 80 high with a one-line title.
      final row = find.byType(CompactEventCard);
      expect(tester.getSize(row).height, lessThanOrEqualTo(80));
      expect(
        find.descendant(of: row, matching: find.byType(EventPoster)),
        findsOneWidget,
      );
    });

    testWidgets('the bookmark saves and unsaves the event', (tester) async {
      await showHome(tester, events: events);

      await tester.tap(find.byTooltip('Save First Event'));
      await tester.pump();
      expect(savedEvents.isSaved('1'), isTrue);
      expect(find.byTooltip('Unsave First Event'), findsOneWidget);

      await tester.tap(find.byTooltip('Unsave First Event'));
      await tester.pump();
      expect(savedEvents.isSaved('1'), isFalse);
    });

    testWidgets('a row opens the event details', (tester) async {
      await showHome(tester, events: events);

      await tapText(tester, 'Second Event');

      expect(find.byType(EventDetailsScreen), findsOneWidget);
    });

    testWidgets('See all opens the Events tab', (tester) async {
      final selectedTabs = <int>[];
      await showHome(tester, events: events, onTabSelected: selectedTabs.add);

      await tapText(tester, 'See all');

      expect(selectedTabs, [AppTab.events.index]);
    });
  });

  group("today's dining", () {
    testWidgets('Home displays supplied lunch and dinner meals', (
      tester,
    ) async {
      final menu = Menu(
        date: _now,
        lunch: const [
          MenuItem(name: 'Lentil Soup', category: 'Soup'),
          MenuItem(name: 'Grilled Chicken', category: 'Main'),
        ],
        dinner: const [
          MenuItem(name: 'Vegetable Pasta', category: 'Main'),
          MenuItem(name: 'Green Salad', category: 'Salad'),
        ],
      );

      await showHome(tester, events: const [], todayMenu: menu);

      expect(find.text('Lentil Soup • Grilled Chicken'), findsOneWidget);
      expect(find.text('Vegetable Pasta • Green Salad'), findsOneWidget);
    });

    testWidgets('says when a meal has no dishes, without making any up', (
      tester,
    ) async {
      final menu = Menu(
        date: _now,
        lunch: const [MenuItem(name: 'Lentil Soup', category: 'Soup')],
        dinner: const [],
      );

      await showHome(tester, events: const [], todayMenu: menu);

      expect(find.text('Lentil Soup'), findsOneWidget);
      expect(find.text('No dinner items listed.'), findsOneWidget);
      // No opening hours are shown, since the menu data has none.
      expect(find.textContaining(RegExp(r'\d{1,2}[:.]\d{2}')), findsNothing);
    });

    testWidgets('Home handles an unpublished cafeteria menu', (tester) async {
      await showHome(tester, events: const [], todayMenu: null);

      expect(
        find.text('No cafeteria menu published for today yet.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the menu loading state', (tester) async {
      await showHome(tester, events: const [], isLoadingMenu: true);

      expect(find.text("Loading today's menu..."), findsOneWidget);
    });

    testWidgets('shows a menu error with a working retry', (tester) async {
      var retries = 0;
      await showHome(
        tester,
        events: const [],
        menuLoadError: 'Network error',
        onRetryMenu: () => retries++,
      );

      expect(find.text("Could not load today's menu."), findsOneWidget);
      await tapText(tester, 'Try Again');
      expect(retries, 1);
    });

    testWidgets('Full menu selects the Dining tab', (tester) async {
      int? selectedTab;

      await showHome(
        tester,
        events: const [],
        onTabSelected: (index) {
          selectedTab = index;
        },
      );

      await tapText(tester, 'Full menu');

      expect(selectedTab, AppTab.dining.index);
    });
  });

  group('layout', () {
    final events = [
      for (var day = 1; day <= 3; day++)
        _event(
          '$day',
          'A long campus event title number $day',
          _now.add(Duration(days: day)),
        ),
    ];
    final menu = Menu(
      date: _now,
      lunch: const [MenuItem(name: 'Lentil Soup', category: 'Soup')],
      dinner: const [MenuItem(name: 'Vegetable Pasta', category: 'Main')],
    );

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('fits a small phone at ${scale}x text', (tester) async {
        tester.view.physicalSize = const Size(375, 667) * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await showHome(
          tester,
          events: events,
          todayMenu: menu,
          account: studentAda,
        );

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('shows events and dining side by side on a wide screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await showHome(tester, events: events, todayMenu: menu);

      // The section header rows; a title may wrap inside its row.
      Offset header(String title) => tester.getTopLeft(
        find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
      );
      final eventsHeader = header('Upcoming events');
      final diningHeader = header("Today's dining");
      expect(diningHeader.dy, eventsHeader.dy);
      expect(diningHeader.dx, greaterThan(eventsHeader.dx));
    });

    testWidgets('stacks events above dining on a phone', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await showHome(tester, events: events, todayMenu: menu);

      final eventsTitle = tester.getTopLeft(find.text('Upcoming events'));
      final diningTitle = tester.getTopLeft(find.text("Today's dining"));
      expect(diningTitle.dy, greaterThan(eventsTitle.dy));
    });
  });
}

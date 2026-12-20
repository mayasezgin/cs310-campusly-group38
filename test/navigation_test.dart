import 'package:campusly/data/sample_events.dart';
import 'package:campusly/data/sample_menus.dart';
import 'package:campusly/main.dart';
import 'package:campusly/models/club_account.dart';
import 'package:campusly/routes/app_tab.dart';
import 'package:campusly/screens/collaboration_screen.dart';
import 'package:campusly/screens/events_screen.dart';
import 'package:campusly/screens/home_screen.dart';
import 'package:campusly/screens/menu_screen.dart';
import 'package:campusly/screens/profile/profile_screen.dart';
import 'package:campusly/screens/saved_events_page.dart';
import 'package:campusly/screens/showcase_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/menu_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:campusly/theme/app_colors.dart';
import 'package:campusly/theme/app_sizes.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/widgets/campusly_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_event_repository.dart';
import 'fakes/fake_menu_repository.dart';
import 'fakes/fake_showcase_repository.dart';

const _gameNightId = 'sample-campus-game-night';

/// The whole app with in-memory data. [signedIn] null is a guest.
Widget _app({ClubAccount? signedIn, Set<String> saved = const {}}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ClubAuthProvider>(
          create: (_) => ClubAuthProvider(FakeAuthService(signedIn: signedIn)),
        ),
        ...communityProviders(
          showcases: FakeShowcaseRepository([]),
          collaborations: FakeCollaborationRepository(collaborations: []),
        ),
        ChangeNotifierProvider(
          create: (_) {
            final savedEvents = SavedEvents();
            saved.forEach(savedEvents.save);
            return savedEvents;
          },
        ),
        ChangeNotifierProvider(create: (_) => UserPreferences()),
        ChangeNotifierProvider(
          create: (_) => EventProvider(FakeEventRepository(sampleEvents())),
        ),
        ChangeNotifierProvider(
          create: (_) => MenuProvider(FakeMenuRepository(sampleMenus())),
        ),
      ],
      child: const CampuslyApp(),
    );

Finder _tab(String label) => find.widgetWithText(NavigationDestination, label);

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(_tab(label));
  await tester.pumpAndSettle();
}

/// Scrolls the Profile tab to its Saved Events row. Profile builds its list
/// lazily, so the row only exists once it is scrolled into view.
Future<void> _scrollToSavedRow(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Saved Events'),
    200,
    scrollable: find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.byType(Scrollable),
    ),
  );
}

/// Opens Saved Events from the Profile tab.
Future<void> _openSavedFromProfile(WidgetTester tester) async {
  await _openTab(tester, 'Profile');
  await _scrollToSavedRow(tester);
  await tester.tap(find.text('Saved Events'));
  await tester.pumpAndSettle();
}

/// The bar alone, so screen content cannot affect the layout checks.
Widget _barOnly() => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(
    bottomNavigationBar: CampuslyNavigationBar(
      selectedIndex: AppTab.community.index,
      onDestinationSelected: (_) {},
    ),
  ),
);

Finder _inBar(Finder finder) =>
    find.descendant(of: find.byType(NavigationBar), matching: finder);

void main() {
  testWidgets('has exactly five tabs, in order', (tester) async {
    await tester.pumpWidget(_app());

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    final labels = [
      for (final destination in bar.destinations)
        (destination as NavigationDestination).label,
    ];
    expect(labels, ['Home', 'Events', 'Community', 'Dining', 'Profile']);
    expect(_tab('Saved'), findsNothing);
    expect(_tab('Menu'), findsNothing);
    expect(_selectedTab(tester), AppTab.home.index);
  });

  group('Saved Events through Profile', () {
    for (final (who, account) in [
      ('a guest', null),
      ('a signed-in student', studentAda),
    ]) {
      testWidgets('$who opens Saved Events and comes back to Profile', (
        tester,
      ) async {
        await tester.pumpWidget(_app(signedIn: account, saved: {_gameNightId}));
        await _openTab(tester, 'Profile');
        expect(
          find.text(account == null ? 'Log In' : account.name),
          findsOneWidget,
        );
        await _scrollToSavedRow(tester);
        expect(find.text('1 saved event'), findsOneWidget);

        await tester.tap(find.text('Saved Events'));
        await tester.pumpAndSettle();
        expect(find.byType(SavedEventsPage), findsOneWidget);
        expect(find.widgetWithText(Card, 'Campus Game Night'), findsOneWidget);

        // The back button returns to Profile, on the Profile tab.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(SavedEventsPage), findsNothing);
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(_selectedTab(tester), AppTab.profile.index);
      });
    }

    testWidgets('removing an event there updates Profile', (tester) async {
      await tester.pumpWidget(_app(saved: {_gameNightId}));
      await _openSavedFromProfile(tester);

      await tester.tap(
        find.descendant(
          of: find.widgetWithText(Card, 'Campus Game Night'),
          matching: find.text('Remove'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('0 saved events'), findsOneWidget);
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('Explore Events closes the page and opens the Events tab', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      await _openSavedFromProfile(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Explore Events'));
      await tester.pumpAndSettle();

      expect(find.byType(SavedEventsPage), findsNothing);
      expect(find.byType(EventsScreen), findsOneWidget);
      expect(_selectedTab(tester), AppTab.events.index);
    });
  });

  testWidgets('Home opens Saved Events and comes back to Home', (tester) async {
    await tester.pumpWidget(_app(saved: {_gameNightId}));

    final shortcut = find.descendant(
      of: find.byType(InkWell),
      matching: find.text('Saved'),
    );
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Card, 'Campus Game Night'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(_selectedTab(tester), AppTab.home.index);
  });

  testWidgets('Showcase and Teams open their Community sections', (
    tester,
  ) async {
    await tester.pumpWidget(_app());

    Future<void> tapShortcut(String label) async {
      await _openTab(tester, 'Home');
      final shortcut = find.descendant(
        of: find.byType(InkWell),
        matching: find.text(label),
      );
      await tester.ensureVisible(shortcut);
      await tester.pumpAndSettle();
      await tester.tap(shortcut);
      await tester.pumpAndSettle();
    }

    await tapShortcut('Teams');
    expect(_selectedTab(tester), AppTab.community.index);
    expect(find.byType(CollaborationScreen), findsOneWidget);
    expect(find.byType(ShowcaseScreen), findsNothing);

    await tapShortcut('Showcase');
    expect(_selectedTab(tester), AppTab.community.index);
    expect(find.byType(ShowcaseScreen), findsOneWidget);

    // After switching section by hand, the shortcut still wins.
    await tester.tap(find.text('Collaborate'));
    await tester.pumpAndSettle();
    expect(find.byType(CollaborationScreen), findsOneWidget);
    await tapShortcut('Showcase');
    expect(find.byType(ShowcaseScreen), findsOneWidget);

    await tapShortcut('Dining');
    expect(_selectedTab(tester), AppTab.dining.index);
    expect(find.byType(MenuScreen), findsOneWidget);
  });

  group('Home with the app data', () {
    testWidgets('greets the signed-in student by first name', (tester) async {
      await tester.pumpWidget(_app(signedIn: studentAda));

      expect(find.text('Hello, Ada.'), findsOneWidget);
    });

    testWidgets('greets a guest', (tester) async {
      await tester.pumpWidget(_app());

      expect(find.text('Hello there.'), findsOneWidget);
      expect(find.textContaining('Ada'), findsNothing);
    });

    testWidgets('the Profile button opens the Profile tab', (tester) async {
      await tester.pumpWidget(_app());

      // The Profile tab has the same tooltip, so look inside Home.
      await tester.tap(
        find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byTooltip('Profile'),
        ),
      );
      await tester.pumpAndSettle();

      expect(_selectedTab(tester), AppTab.profile.index);
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('counts the upcoming events the app has loaded', (
      tester,
    ) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      final upcoming = tester
          .element(find.byType(HomeScreen))
          .read<EventProvider>()
          .upcomingEvents;
      expect(upcoming, isNotEmpty);
      expect(
        find.bySemanticsLabel(
          RegExp(
            '^${upcoming.length} upcoming '
            '${upcoming.length == 1 ? 'event' : 'events'},',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('tabs keep their state while other screens are open', (
    tester,
  ) async {
    await tester.pumpWidget(_app());

    await _openTab(tester, 'Events');
    await tester.enterText(find.byType(TextField), 'basket');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sports'));
    await tester.pumpAndSettle();

    await _openSavedFromProfile(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _openTab(tester, 'Dining');
    await _openTab(tester, 'Events');

    expect(find.text('basket'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Sports'))
          .selected,
      isTrue,
    );
  });

  group('navigation bar style', () {
    testWidgets('uses the shared colors and sizes', (tester) async {
      await tester.pumpWidget(_app());

      final theme = NavigationBarTheme.of(
        tester.element(find.byType(NavigationBar)),
      );
      expect(theme.indicatorColor, AppColors.primary);
      expect(theme.height, AppSizes.navigationBar);
      expect(
        tester.getSize(find.byType(NavigationBar)).height,
        AppSizes.navigationBar,
      );

      // Selected: lime icon on the dark green indicator.
      final selectedIcon = IconTheme.of(
        tester.element(_inBar(find.byIcon(AppTab.home.selectedIcon))),
      );
      expect(selectedIcon.color, AppColors.accent);
      expect(selectedIcon.size, 24);

      // Unselected: muted icons.
      for (final tab in AppTab.values.skip(1)) {
        final icon = IconTheme.of(
          tester.element(_inBar(find.byIcon(tab.icon))),
        );
        expect(icon.color, AppColors.muted, reason: tab.label);
        expect(icon.size, 24);
      }

      for (final tab in AppTab.values) {
        final label = tester.widget<Text>(
          find.descendant(of: _tab(tab.label), matching: find.text(tab.label)),
        );
        expect(label.style?.fontSize, 12, reason: tab.label);
      }
    });

    testWidgets('sits above the bottom safe area', (tester) async {
      const bottomInset = 34.0;
      tester.view.padding = FakeViewPadding(
        bottom: bottomInset * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetPadding);

      await tester.pumpWidget(_app());

      expect(
        tester.getSize(find.byType(NavigationBar)).height,
        AppSizes.navigationBar + bottomInset,
      );
    });

    testWidgets('labels stay on one line when large text is tight', (
      tester,
    ) async {
      // 600 dp gives each tab 120 dp. The test font draws "Community" 108 dp
      // wide at 12 sp, so Flutter's own 1.3x cap (140 dp) would wrap it.
      tester.view.physicalSize = const Size(600, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(_barOnly());
      expect(tester.takeException(), isNull);

      final slotWidth = 600 / AppTab.values.length;
      final lineHeight = tester.getSize(_inBar(find.text('Home'))).height;
      for (final tab in AppTab.values) {
        final label = tester.getSize(_inBar(find.text(tab.label)));
        expect(label.height, lineHeight, reason: '${tab.label} wrapped');
        expect(label.width, lessThanOrEqualTo(slotWidth), reason: tab.label);
      }
      final scale = MediaQuery.textScalerOf(
        tester.element(_inBar(find.text('Home'))),
      ).scale(1);
      expect(scale, greaterThan(1));
      expect(
        tester.getSize(find.byType(NavigationBar)).height,
        AppSizes.navigationBar,
      );
    });

    testWidgets('labels never shrink below 12 sp on a small phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 667) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_barOnly());

      final context = tester.element(_inBar(find.text('Community')));
      expect(MediaQuery.textScalerOf(context).scale(12), 12);
    });

    testWidgets('labels still grow with the text size when there is room', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(_app());

      final context = tester.element(find.text('Home'));
      expect(MediaQuery.textScalerOf(context).scale(12), closeTo(15.6, 0.01));
    });
  });
}

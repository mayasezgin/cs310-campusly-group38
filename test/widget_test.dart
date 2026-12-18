import 'package:campusly/data/sample_events.dart';
import 'package:campusly/data/sample_menus.dart';
import 'package:campusly/main.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/screens/events_screen.dart';
import 'package:campusly/screens/home_screen.dart';
import 'package:campusly/screens/menu_screen.dart';
import 'package:campusly/screens/saved_screen.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/menu_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_event_repository.dart';
import 'fakes/fake_menu_repository.dart';

import 'package:campusly/screens/showcase_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';
import 'package:campusly/screens/community_discovery_screen.dart';
import 'package:campusly/screens/collaboration_screen.dart';

/// The app with the shared providers from main.dart, backed by in-memory
/// repositories instead of Firestore.
Widget campuslyApp({FakeEventRepository? events}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<ClubAuthProvider>(
      create: (_) => ClubAuthProvider(FakeAuthService(signedIn: studentAda)),
    ),
    ...communityProviders(
      showcases: FakeShowcaseRepository([]),
      collaborations: FakeCollaborationRepository(collaborations: []),
    ),
    ChangeNotifierProvider(create: (_) => SavedEvents()),
    ChangeNotifierProvider(create: (_) => UserPreferences()),
    ChangeNotifierProvider(
      create: (_) =>
          EventProvider(events ?? FakeEventRepository(sampleEvents())),
    ),
    ChangeNotifierProvider(
      create: (_) => MenuProvider(FakeMenuRepository(sampleMenus())),
    ),
  ],
  child: const CampuslyApp(),
);

void main() {
  testWidgets('Starts on Home and opens each tab', (tester) async {
    await tester.pumpWidget(campuslyApp());

    const screens = {
      'Home': HomeScreen,
      'Menu': MenuScreen,
      'Events': EventsScreen,
      'Saved': SavedScreen,
      'Community': CommunityDiscoveryScreen,
    };

    void expectVisibleScreen(String selectedTab) {
      for (final screen in screens.entries) {
        expect(
          find.byType(screen.value),
          screen.key == selectedTab ? findsOneWidget : findsNothing,
        );
      }
    }

    expectVisibleScreen('Home');

    for (final label in ['Menu', 'Events', 'Saved', 'Community', 'Home']) {
      final destination = find.widgetWithText(NavigationDestination, label);
      await tester.tap(destination);
      await tester.pumpAndSettle();

      expectVisibleScreen(label);
    }
  });

  testWidgets('Saved cards and Events bookmarks share state', (tester) async {
    final workshop = sampleEvents().firstWhere(
      (event) => event.title == 'Study Skills Workshop',
    );

    // Keep this event upcoming regardless of when tests are run.
    final startAt = DateTime.now().add(const Duration(days: 2));

    final repository = FakeEventRepository([
      workshop.copyWith(
        startAt: startAt,
        endAt: startAt.add(const Duration(hours: 2)),
      ),
    ]);

    await tester.pumpWidget(campuslyApp(events: repository));

    Future<void> openTab(String label) async {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
    }

    const title = 'Study Skills Workshop';
    // Every Events card uses the same bookmark tooltip, so look inside the
    // Study Skills Workshop card. Only the visible tab is searched, so this
    // finds the Events card there and the Saved card on the Saved tab.

    final savedCard = find.widgetWithText(Card, title);

    final save = find.byTooltip('Save $title');

    final unsave = find.byTooltip('Unsave $title');

    final explore = find.widgetWithText(FilledButton, 'Explore Events');

    await openTab('Saved');
    await tester.tap(explore);
    await tester.pumpAndSettle();
    expect(find.byType(EventsScreen), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(unsave, findsOneWidget);

    await openTab('Saved');
    expect(savedCard, findsOneWidget);
    await tester.tap(
      find.descendant(of: savedCard, matching: find.text('Remove')),
    );
    await tester.pumpAndSettle();
    expect(savedCard, findsNothing);
    expect(explore, findsOneWidget);

    await tester.tap(explore);
    await tester.pumpAndSettle();
    expect(save, findsOneWidget);
    expect(unsave, findsNothing);
  });

  testWidgets('Events tab shows events published while it is open', (
    tester,
  ) async {
    final repository = FakeEventRepository(sampleEvents());
    await tester.pumpWidget(campuslyApp(events: repository));
    await tester.tap(find.widgetWithText(NavigationDestination, 'Events'));
    await tester.pumpAndSettle();
    expect(find.text('Chess Night'), findsNothing);

    // Starts before every sample event, so it is first in the list.
    final start = DateTime.now().add(const Duration(hours: 1));
    await repository.createEvent(
      Event(
        id: '',
        title: 'Chess Night',
        description: 'Open games for every level.',
        startAt: start,
        endAt: start.add(const Duration(hours: 2)),
        location: 'Student Center',
        category: EventCategory.clubs,
        organizerName: 'Chess Club',
        ownerId: 'uid-chess',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chess Night'), findsOneWidget);
  });

  testWidgets('Community switches between Showcase and Collaborate', (
    tester,
  ) async {
    await tester.pumpWidget(campuslyApp());

    await tester.tap(find.widgetWithText(NavigationDestination, 'Community'));
    await tester.pumpAndSettle();

    expect(find.byType(CommunityDiscoveryScreen), findsOneWidget);
    expect(find.byType(ShowcaseScreen), findsOneWidget);

    await tester.tap(find.text('Collaborate'));
    await tester.pumpAndSettle();

    expect(find.byType(CollaborationScreen), findsOneWidget);
    expect(find.byType(ShowcaseScreen), findsNothing);

    await tester.tap(find.text('Showcase'));
    await tester.pumpAndSettle();

    expect(find.byType(ShowcaseScreen), findsOneWidget);
    expect(find.byType(CollaborationScreen), findsNothing);
  });
}

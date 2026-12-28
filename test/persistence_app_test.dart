import 'package:campusly/data/sample_events.dart';
import 'package:campusly/data/sample_menus.dart';
import 'package:campusly/main.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/screens/profile/profile_screen.dart';
import 'package:campusly/screens/saved_screen.dart';
import 'package:campusly/services/preferences_service.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/menu_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/saved_events_provider.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_event_repository.dart';
import 'fakes/fake_menu_repository.dart';
import 'fakes/fake_preferences.dart';

import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

// The app below is signed in as Ada, so her own list is used.
final savedKey = PreferenceKeys.savedEventIdsFor(studentAda.uid);
const categoryKey = PreferenceKeys.selectedEventCategory;

/// The app with the providers from main.dart, storing settings in
/// [preferences] and reading events from an in-memory repository.
Widget persistentApp(
  PreferencesService preferences, {
  FakeEventRepository? events,
}) => MultiProvider(
  providers: [
    // Community providers required by the new Community tab.
    ChangeNotifierProvider<ClubAuthProvider>(
      create: (_) => ClubAuthProvider(FakeAuthService(signedIn: studentAda)),
    ),
    ...communityProviders(
      showcases: FakeShowcaseRepository([]),
      collaborations: FakeCollaborationRepository(collaborations: []),
    ),
    savedEventsProvider(preferences),
    ChangeNotifierProvider(
      create: (_) => UserPreferences(preferences: preferences),
    ),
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

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(NavigationDestination, label));
  await tester.pumpAndSettle();
}

/// Opens Saved Events from the Profile tab, since Saved is not a tab.
Future<void> openSavedEvents(WidgetTester tester) async {
  await openTab(tester, 'Profile');
  // Profile builds its list lazily, so scroll until the row exists.
  final tile = find.text('Saved Events');
  await tester.scrollUntilVisible(
    tile,
    200,
    scrollable: find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Finder chip(String label) => find.widgetWithText(ChoiceChip, label);

bool isChipSelected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(chip(label)).selected;

Finder savedCard(String title) => find.widgetWithText(Card, title);

void main() {
  group('App with device storage', () {
    testWidgets('restores saved events and the category after a restart', (
      tester,
    ) async {
      await tester.pumpWidget(persistentApp(await mockPreferences()));

      await openTab(tester, 'Events');
      expect(isChipSelected(tester, 'All'), isTrue);
      await tester.tap(chip('Sports'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save Pickup Basketball'));
      await tester.pumpAndSettle();

      // Restart: new providers that read only the mock device storage.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(persistentApp(await restartPreferences()));

      await openTab(tester, 'Events');
      expect(isChipSelected(tester, 'Sports'), isTrue);
      expect(isChipSelected(tester, 'All'), isFalse);
      expect(find.byTooltip('Unsave Pickup Basketball'), findsOneWidget);
      expect(find.text('Campus Game Night'), findsNothing);

      await openSavedEvents(tester);
      expect(savedCard('Pickup Basketball'), findsOneWidget);
    });

    testWidgets('bookmarks stay in sync across screens and are stored', (
      tester,
    ) async {
      await tester.pumpWidget(persistentApp(await mockPreferences()));
      const title = 'Study Skills Workshop';
      const id = 'sample-study-skills-workshop';

      await openTab(tester, 'Events');
      await tester.tap(find.byTooltip('Save $title'));
      await tester.pumpAndSettle();
      expect(await storedValue(savedKey), [id]);

      // The details screen shows the same state and can remove it.
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();

      final remove = find.text('Remove from saved');
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);

      await tester.pumpAndSettle();
      expect(find.text('Save event'), findsOneWidget);
      expect(await storedValue(savedKey), isEmpty);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Save $title'), findsOneWidget);

      await tester.tap(find.byTooltip('Save $title'));
      await tester.pumpAndSettle();
      await openSavedEvents(tester);
      await tester.tap(
        find.descendant(of: savedCard(title), matching: find.text('Remove')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Explore Events'), findsOneWidget);
      expect(await storedValue(savedKey), isEmpty);
    });

    testWidgets('Saved shows stored events and follows Firestore changes', (
      tester,
    ) async {
      final repository = FakeEventRepository(sampleEvents());
      const storedIds = [
        'sample-campus-game-night',
        'sample-pickup-basketball',
        'deleted-before-start',
      ];
      await tester.pumpWidget(
        persistentApp(
          await mockPreferences({savedKey: storedIds}),
          events: repository,
        ),
      );

      await openSavedEvents(tester);
      expect(savedCard('Campus Game Night'), findsOneWidget);
      expect(savedCard('Pickup Basketball'), findsOneWidget);

      final gameNight = await repository.getEvent('sample-campus-game-night');
      await repository.updateEvent(gameNight!.copyWith(title: 'Board Games'));
      await tester.pumpAndSettle();
      expect(savedCard('Board Games'), findsOneWidget);
      expect(savedCard('Campus Game Night'), findsNothing);

      await repository.deleteEvent('sample-pickup-basketball');
      await tester.pumpAndSettle();
      expect(savedCard('Pickup Basketball'), findsNothing);
      expect(savedCard('Board Games'), findsOneWidget);

      // Missing events are skipped, but their IDs are kept.
      final savedEvents = tester
          .element(find.byType(SavedScreen))
          .read<SavedEvents>();
      expect(savedEvents.savedIds, storedIds.toSet());
      expect(await storedValue(savedKey), storedIds);
    });

    testWidgets('Saved shows a load error and recovers on retry', (
      tester,
    ) async {
      final repository = FakeEventRepository(sampleEvents())
        ..failWith(const DataException('Cannot reach the server.'));
      await tester.pumpWidget(
        persistentApp(
          await mockPreferences({
            savedKey: ['sample-campus-game-night'],
          }),
          events: repository,
        ),
      );

      await openSavedEvents(tester);
      expect(find.text('Cannot reach the server.'), findsOneWidget);
      expect(find.text('Explore Events'), findsNothing);

      repository.recover();
      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();
      expect(savedCard('Campus Game Night'), findsOneWidget);
    });

    testWidgets('a search from Home shows and stores All Events', (
      tester,
    ) async {
      await tester.pumpWidget(
        persistentApp(await mockPreferences({categoryKey: 'sports'})),
      );

      await tester.enterText(find.byType(TextField), 'game');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(isChipSelected(tester, 'All'), isTrue);
      expect(find.byTooltip('Save Campus Game Night'), findsOneWidget);
      expect(await storedValue(categoryKey), PreferencesService.allEventsValue);
    });

    testWidgets('starts with defaults when stored values are invalid', (
      tester,
    ) async {
      await tester.pumpWidget(
        persistentApp(
          await mockPreferences({savedKey: 'not-a-list', categoryKey: 42}),
        ),
      );

      await openTab(tester, 'Events');
      expect(isChipSelected(tester, 'All'), isTrue);
      expect(find.byTooltip('Save Study Skills Workshop'), findsOneWidget);

      await openSavedEvents(tester);
      expect(find.text('Explore Events'), findsOneWidget);
    });
  });

  group('Saved screen states', () {
    Future<void> pumpSavedScreen(
      WidgetTester tester,
      SavedEvents savedEvents, {
      bool isLoading = false,
      String? loadError,
      VoidCallback? onRetry,
    }) async {
      addTearDown(savedEvents.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SavedScreen(
              events: const [],
              savedEvents: savedEvents,
              onExploreEvents: () {},
              isLoading: isLoading,
              loadError: loadError,
              onRetry: onRetry,
            ),
          ),
        ),
      );
    }

    testWidgets('waits while saved events are loading', (tester) async {
      await pumpSavedScreen(tester, SavedEvents()..save('a'), isLoading: true);

      expect(
        find.bySemanticsLabel('Loading your saved events'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Explore Events'), findsNothing);
    });

    testWidgets('shows the empty state at once when nothing is saved', (
      tester,
    ) async {
      await pumpSavedScreen(tester, SavedEvents(), isLoading: true);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Explore Events'), findsOneWidget);
    });

    testWidgets('shows a load error with a retry button', (tester) async {
      var retries = 0;
      await pumpSavedScreen(
        tester,
        SavedEvents()..save('a'),
        loadError: 'Could not load events. Please try again.',
        onRetry: () => retries++,
      );

      expect(
        find.text('Could not load events. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Try Again'));
      expect(retries, 1);
    });

    testWidgets('shows the empty state when saved events no longer exist', (
      tester,
    ) async {
      await pumpSavedScreen(tester, SavedEvents()..save('deleted'));

      expect(find.text('Explore Events'), findsOneWidget);
    });
  });
}

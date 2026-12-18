import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

import 'repositories/firestore_collaboration_repository.dart';
import 'repositories/firestore_event_repository.dart';
import 'repositories/firestore_menu_repository.dart';
import 'repositories/firestore_showcase_repository.dart';
import 'routes/club_routes.dart';
import 'screens/events_screen.dart';
import 'screens/home_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/saved_screen.dart';
import 'services/firebase_auth_service.dart';
import 'services/preferences_service.dart';
import 'state/club_auth_provider.dart';
import 'state/community_providers.dart';
import 'state/event_provider.dart';
import 'state/menu_provider.dart';
import 'state/saved_events.dart';
import 'state/user_preferences.dart';
import 'theme/campusly_style.dart';
import 'theme/app_theme.dart';
import 'screens/community_discovery_screen.dart';

const campusGreen = CampuslyColors.green;
const campusCream = CampuslyColors.cream;
const campusLightGreen = CampuslyColors.lightGreen;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('Firebase initialized: ${Firebase.app().options.projectId}');

  // Loaded before the first frame, so saved events and the last selected
  // category are restored right away. Null if the device storage fails.
  final preferences = await PreferencesService.load();

  runApp(
    MultiProvider(
      providers: [
        // Shares the club's login state with every screen.
        ChangeNotifierProvider(
          create: (_) => ClubAuthProvider(FirebaseAuthService()),
        ),
        // Bookmarked events, shared by every bookmark button.
        ChangeNotifierProvider(
          create: (_) => SavedEvents(preferences: preferences),
        ),
        // The student's settings, such as the last selected event category.
        ChangeNotifierProvider(
          create: (_) => UserPreferences(preferences: preferences),
        ),
        // Live events and cafeteria menus from Cloud Firestore.
        ChangeNotifierProvider(
          create: (_) => EventProvider(FirestoreEventRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => MenuProvider(FirestoreMenuRepository()),
        ),
        // Community: Student Showcase, Project Collaboration and requests.
        // They follow the signed-in account, so they come after
        // ClubAuthProvider. See docs/community_api.md.
        ...communityProviders(
          showcases: FirestoreShowcaseRepository(),
          collaborations: FirestoreCollaborationRepository(),
        ),
      ],
      child: const CampuslyApp(),
    ),
  );
}

class CampuslyApp extends StatelessWidget {
  const CampuslyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campusly',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: campusCream,

        colorScheme: ColorScheme.fromSeed(
          seedColor: campusGreen,
          surface: campusCream,
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: campusCream,
          foregroundColor: campusGreen,
          elevation: 0,
        ),

        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: campusCream,
          indicatorColor: campusLightGreen,
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(
              color: campusGreen,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          iconTheme: WidgetStateProperty.all(
            const IconThemeData(color: campusGreen),
          ),
        ),
      ),

      home: const _CampuslyNavigation(),
      routes: clubRoutes,
      // Applies the shared colors and custom font to every screen.
      builder: (context, child) =>
          Theme(data: campuslyTheme(Theme.of(context)), child: child!),
    );
  }
}

class _CampuslyNavigation extends StatefulWidget {
  const _CampuslyNavigation();

  @override
  State<_CampuslyNavigation> createState() => _CampuslyNavigationState();
}

class _CampuslyNavigationState extends State<_CampuslyNavigation> {
  static const _eventsTabIndex = 2;
  static const _profileTabIndex = 4;

  int _selectedIndex = 0;
  String _homeSearchQuery = '';
  int _searchRequestId = 0;

  void _searchFromHome(String query) {
    // The Events screen shows all categories for a search from Home.
    context.read<UserPreferences>().selectEventCategory(null);
    setState(() {
      _homeSearchQuery = query;
      _searchRequestId++;
      _selectedIndex = _eventsTabIndex;
    });
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // The screens use SavedEvents and UserPreferences themselves, so they are
    // only read here.
    final savedEvents = context.read<SavedEvents>();
    final userPreferences = context.read<UserPreferences>();
    final events = context.watch<EventProvider>();
    final menuProvider = context.watch<MenuProvider>();

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            HomeScreen(
              onTabSelected: _selectTab,
              savedEvents: savedEvents,
              onSearchSubmitted: _searchFromHome,
              events: events.upcomingEvents,
              isLoadingEvents: events.isLoading,
              eventsLoadError: events.errorMessage,
              onRetryEvents: events.retry,
              todayMenu: menuProvider.menuFor(DateTime.now()),
              isLoadingMenu: menuProvider.isLoading,
              menuLoadError: menuProvider.errorMessage,
              onRetryMenu: menuProvider.retry,
            ),

            MenuScreen(
              menus: menuProvider.menus,
              isLoading: menuProvider.isLoading,
              loadError: menuProvider.errorMessage,
              onRetry: menuProvider.retry,
            ),

            EventsScreen(
              events: events.upcomingEvents,
              savedEvents: savedEvents,
              userPreferences: userPreferences,
              homeSearchQuery: _homeSearchQuery,
              searchRequestId: _searchRequestId,
              isLoading: events.isLoading,
              loadError: events.errorMessage,
              onRetry: events.retry,
            ),

            SavedScreen(
              events: events.events,
              savedEvents: savedEvents,
              onExploreEvents: () => _selectTab(_eventsTabIndex),
              isLoading: events.isLoading,
              loadError: events.errorMessage,
              onRetry: events.retry,
            ),
            const CommunityDiscoveryScreen(),

            // Account, saved events and Community shortcuts. Built only
            // while the tab is open, since it listens to several providers.
            if (_selectedIndex == _profileTabIndex)
              ProfileScreen(onExploreEvents: () => _selectTab(_eventsTabIndex))
            else
              const SizedBox.shrink(),
          ],
        ),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            label: 'Events',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

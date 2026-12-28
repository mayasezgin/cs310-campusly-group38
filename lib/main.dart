import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'models/club_account.dart';

import 'repositories/firestore_collaboration_repository.dart';
import 'repositories/firestore_event_repository.dart';
import 'repositories/firestore_menu_repository.dart';
import 'repositories/firestore_showcase_repository.dart';
import 'routes/app_tab.dart';
import 'routes/club_routes.dart';
import 'screens/events_screen.dart';
import 'screens/home_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'services/firebase_auth_service.dart';
import 'services/preferences_service.dart';
import 'state/club_auth_provider.dart';
import 'state/community_providers.dart';
import 'state/event_provider.dart';
import 'state/menu_provider.dart';
import 'state/saved_events.dart';
import 'state/saved_events_provider.dart';
import 'state/user_preferences.dart';
import 'theme/app_motion.dart';
import 'theme/app_theme.dart';
import 'widgets/campusly_launch_splash.dart';
import 'widgets/campusly_navigation_bar.dart';
import 'screens/community_discovery_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The native launch screen stays up until the first frame: give the system
  // bars their launch colors now, before Firebase starts.
  SystemChrome.setSystemUIOverlayStyle(CampuslyLaunchSplash.systemUiStyle);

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
        // Bookmarked events, shared by every bookmark button. Each account
        // has its own list, so it follows ClubAuthProvider.
        savedEventsProvider(preferences),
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
      child: const CampuslyApp(launchSplash: true),
    ),
  );
}

class CampuslyApp extends StatelessWidget {
  const CampuslyApp({super.key, this.launchSplash = false});

  /// Whether to play the launch animation over the app as it starts. Only
  /// [main] turns it on: it continues the native launch screen.
  final bool launchSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campusly',
      debugShowCheckedModeBanner: false,

      // Colors, typography and component styles for every screen.
      theme: AppTheme.light(),

      // The launch animation covers the app while it builds underneath. Its
      // state lives as long as the app, so it plays once per cold launch.
      builder: launchSplash
          ? (context, child) => CampuslyLaunchSplash(child: child!)
          : null,

      home: const _CampuslyNavigation(),
      routes: clubRoutes,
    );
  }
}

class _CampuslyNavigation extends StatefulWidget {
  const _CampuslyNavigation();

  @override
  State<_CampuslyNavigation> createState() => _CampuslyNavigationState();
}

class _CampuslyNavigationState extends State<_CampuslyNavigation>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = AppTab.home.index;
  String _homeSearchQuery = '';
  int _searchRequestId = 0;
  CommunitySection _communitySection = CommunitySection.showcase;
  int _communityRequestId = 0;

  /// Fades the content in after a tab change. At rest it is fully opaque.
  late final AnimationController _contentFade = AnimationController(
    vsync: this,
    duration: AppMotion.short,
    value: 1,
  );
  late final _contentOpacity = CurvedAnimation(
    parent: _contentFade,
    curve: AppMotion.curve,
  );

  @override
  void dispose() {
    _contentOpacity.dispose();
    _contentFade.dispose();
    super.dispose();
  }

  /// Starts the content fade if [index] is another tab, unless the system
  /// asks for reduced motion.
  void _fadeInTab(int index) {
    if (index == _selectedIndex) return;
    if (AppMotion.reduced(context)) {
      _contentFade.value = 1;
    } else {
      _contentFade.forward(from: 0);
    }
  }

  void _searchFromHome(String query) {
    // The Events screen shows all categories for a search from Home.
    context.read<UserPreferences>().selectEventCategory(null);
    _fadeInTab(AppTab.events.index);
    setState(() {
      _homeSearchQuery = query;
      _searchRequestId++;
      _selectedIndex = AppTab.events.index;
    });
  }

  void _selectTab(int index) {
    _fadeInTab(index);
    setState(() {
      _selectedIndex = index;
    });
  }

  void _showEvents() => _selectTab(AppTab.events.index);

  /// Opens the Community tab on [section], for the Home shortcuts.
  void _openCommunity(CommunitySection section) {
    _fadeInTab(AppTab.community.index);
    setState(() {
      _communitySection = section;
      _communityRequestId++;
      _selectedIndex = AppTab.community.index;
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
    // Home greets the signed-in user by name.
    final account = context.select<ClubAuthProvider, ClubAccount?>(
      (auth) => auth.isSignedIn ? auth.account : null,
    );

    Widget screenFor(AppTab tab) => switch (tab) {
      AppTab.home => HomeScreen(
        onTabSelected: _selectTab,
        onCommunitySectionSelected: _openCommunity,
        account: account,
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
      AppTab.events => EventsScreen(
        events: events.upcomingEvents,
        savedEvents: savedEvents,
        userPreferences: userPreferences,
        homeSearchQuery: _homeSearchQuery,
        searchRequestId: _searchRequestId,
        isLoading: events.isLoading,
        loadError: events.errorMessage,
        onRetry: events.retry,
      ),
      AppTab.community => CommunityDiscoveryScreen(
        section: _communitySection,
        sectionRequestId: _communityRequestId,
      ),
      AppTab.dining => MenuScreen(
        menus: menuProvider.menus,
        isLoading: menuProvider.isLoading,
        loadError: menuProvider.errorMessage,
        onRetry: menuProvider.retry,
        // Weeks picked on the calendar after the loaded one.
        loadMenus: menuProvider.watchRange,
      ),
      // Saved Events opens from here, for guests and signed-in users.
      AppTab.profile => ProfileScreen(onExploreEvents: _showEvents),
    };

    return Scaffold(
      body: SafeArea(
        // Always here, so switching tabs never rebuilds the stack below.
        child: FadeTransition(
          opacity: _contentOpacity,
          alwaysIncludeSemantics: true,
          // Keeps every tab alive, so each one keeps its scroll position,
          // filters and search while another tab is shown. Animations on
          // hidden tabs, such as loading placeholders, pause until the tab
          // is shown again.
          child: IndexedStack(
            index: _selectedIndex,
            children: [
              for (final tab in AppTab.values)
                TickerMode(
                  enabled: tab.index == _selectedIndex,
                  child: screenFor(tab),
                ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: CampuslyNavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
      ),
    );
  }
}

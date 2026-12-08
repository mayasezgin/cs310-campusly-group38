import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

import 'data/sample_events.dart';
import 'routes/club_routes.dart';
import 'screens/events_screen.dart';
import 'screens/home_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/saved_screen.dart';
import 'services/firebase_auth_service.dart';
import 'state/club_auth_provider.dart';
import 'state/saved_events.dart';
import 'theme/campusly_style.dart';
import 'theme/app_theme.dart';

const campusGreen = CampuslyColors.green;
const campusCream = CampuslyColors.cream;
const campusLightGreen = CampuslyColors.lightGreen;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('Firebase initialized: ${Firebase.app().options.projectId}');

  runApp(
    // Shares the club's login state with every screen.
    ChangeNotifierProvider(
      create: (_) => ClubAuthProvider(FirebaseAuthService()),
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

  final _events = sampleEvents();
  final _savedEvents = SavedEvents();
  int _selectedIndex = 0;
  String _homeSearchQuery = '';
  int _searchRequestId = 0;

  void _searchFromHome(String query) {
    setState(() {
      _homeSearchQuery = query;
      _searchRequestId++;
      _selectedIndex = _eventsTabIndex;
    });
  }

  @override
  void dispose() {
    _savedEvents.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            HomeScreen(
              onTabSelected: _selectTab,
              savedEvents: _savedEvents,
              onSearchSubmitted: _searchFromHome,
            ),
            const MenuScreen(),
            EventsScreen(
              events: _events,
              savedEvents: _savedEvents,
              homeSearchQuery: _homeSearchQuery,
              searchRequestId: _searchRequestId,
            ),
            SavedScreen(
              events: _events,
              savedEvents: _savedEvents,
              onExploreEvents: () => _selectTab(_eventsTabIndex),
            ),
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
        ],
      ),
    );
  }
}

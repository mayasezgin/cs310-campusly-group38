import 'package:campusly/data/sample_menus.dart';
import 'package:campusly/main.dart';
import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/models/user_profile.dart';
import 'package:campusly/routes/app_tab.dart';
import 'package:campusly/screens/club/add_event_screen.dart';
import 'package:campusly/screens/club/club_dashboard_screen.dart';
import 'package:campusly/screens/club/club_signup_screen.dart';
import 'package:campusly/screens/club/verify_email_screen.dart';
import 'package:campusly/screens/community_discovery_screen.dart';
import 'package:campusly/screens/events_screen.dart';
import 'package:campusly/screens/home_screen.dart';
import 'package:campusly/screens/menu_screen.dart';
import 'package:campusly/screens/profile/account_flow_screen.dart';
import 'package:campusly/screens/profile/profile_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/menu_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:campusly/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_event_repository.dart';
import 'fakes/fake_menu_repository.dart';
import 'fakes/fake_showcase_repository.dart';

const _unverifiedClub = ClubAccount(
  uid: 'club-new',
  email: 'chess@university.edu',
  clubName: 'Chess Club',
  emailVerified: false,
  role: UserRole.club,
);

Event _clubEvent() => Event(
  id: 'robotics-1',
  title: 'Robot Building Night',
  description: 'Build and race small robots with the club.',
  startAt: DateTime(2030, 3, 10, 18),
  endAt: DateTime(2030, 3, 10, 20),
  location: 'FENS G032',
  category: EventCategory.clubs,
  organizerName: roboticsClub.name,
  ownerId: roboticsClub.uid,
);

/// The whole app with in-memory data. [signedIn] null is a guest.
Widget _app({ClubAccount? signedIn}) => MultiProvider(
  key: UniqueKey(),
  providers: [
    ChangeNotifierProvider<ClubAuthProvider>(
      create: (_) => ClubAuthProvider(FakeAuthService(signedIn: signedIn)),
    ),
    ...communityProviders(
      showcases: FakeShowcaseRepository([]),
      collaborations: FakeCollaborationRepository(collaborations: []),
    ),
    ChangeNotifierProvider(create: (_) => SavedEvents()),
    ChangeNotifierProvider(create: (_) => UserPreferences()),
    ChangeNotifierProvider(
      create: (_) => EventProvider(FakeEventRepository([_clubEvent()])),
    ),
    ChangeNotifierProvider(
      create: (_) => MenuProvider(FakeMenuRepository(sampleMenus())),
    ),
  ],
  child: const CampuslyApp(),
);

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Future<void> _openTab(WidgetTester tester, AppTab tab) async {
  await tester.tap(find.widgetWithText(NavigationDestination, tab.label));
  await tester.pumpAndSettle();
}

ClubAuthProvider _auth(WidgetTester tester) => Provider.of<ClubAuthProvider>(
  // The tabs may sit under a pushed page.
  tester.element(find.byType(NavigationBar, skipOffstage: false)),
  listen: false,
);

/// Opens the Club Dashboard from the Profile tab.
Future<void> _openDashboard(WidgetTester tester) async {
  await _openTab(tester, AppTab.profile);
  await tester.ensureVisible(find.text('Club Dashboard'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Club Dashboard'));
  await tester.pumpAndSettle();
  expect(find.byType(ClubDashboardScreen), findsOneWidget);
}

/// Expects the tab shell on Profile, with [account] still signed in.
void _expectBackOnProfile(WidgetTester tester, ClubAccount account) {
  expect(find.byType(ClubDashboardScreen), findsNothing);
  expect(_selectedTab(tester), AppTab.profile.index);
  expect(find.byType(ProfileScreen), findsOneWidget);
  expect(find.text(account.name), findsOneWidget);
  expect(find.text('Log Out'), findsOneWidget);
  expect(_auth(tester).account?.uid, account.uid);
  expect(_auth(tester).canManageEvents, isTrue);
}

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('club account navigation', () {
    testWidgets('the dashboard has a standard back button to Profile', (
      tester,
    ) async {
      await tester.pumpWidget(_app(signedIn: roboticsClub));
      await tester.pumpAndSettle();
      await _openDashboard(tester);

      final back = find.byType(BackButton);
      expect(back, findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(tester.getSize(back).height, greaterThanOrEqualTo(48));
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Club Dashboard'),
        ),
        findsOneWidget,
      );

      await tester.tap(back);
      await tester.pumpAndSettle();
      _expectBackOnProfile(tester, roboticsClub);
    });

    testWidgets('the system back action also returns to Profile', (
      tester,
    ) async {
      await tester.pumpWidget(_app(signedIn: roboticsClub));
      await tester.pumpAndSettle();
      await _openDashboard(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      _expectBackOnProfile(tester, roboticsClub);
    });

    testWidgets('a signed-in club uses all five tabs and reopens the '
        'dashboard', (tester) async {
      await tester.pumpWidget(_app(signedIn: roboticsClub));
      await tester.pumpAndSettle();
      await _openDashboard(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      for (final (tab, screen) in [
        (AppTab.home, HomeScreen),
        (AppTab.events, EventsScreen),
        (AppTab.community, CommunityDiscoveryScreen),
        (AppTab.dining, MenuScreen),
        (AppTab.profile, ProfileScreen),
      ]) {
        await _openTab(tester, tab);
        expect(_selectedTab(tester), tab.index, reason: tab.label);
        expect(find.byType(screen), findsOneWidget, reason: tab.label);
      }
      expect(_auth(tester).isSignedIn, isTrue);

      // Still one tap away from Profile, with its events.
      await _openDashboard(tester);
      expect(find.text('Robot Building Night'), findsOneWidget);
    });

    testWidgets('event management still works between visits', (tester) async {
      await tester.pumpWidget(_app(signedIn: roboticsClub));
      await tester.pumpAndSettle();
      await _openDashboard(tester);

      await tester.tap(find.text('Add Event'));
      await tester.pumpAndSettle();
      expect(find.byType(AddEventScreen), findsOneWidget);
      expect(find.text('Create New Event'), findsOneWidget);

      // The form goes back to the dashboard, then the dashboard to Profile.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AddEventScreen), findsNothing);
      expect(find.byType(ClubDashboardScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      _expectBackOnProfile(tester, roboticsClub);
    });

    testWidgets('logging out on the dashboard still signs the club out', (
      tester,
    ) async {
      await tester.pumpWidget(_app(signedIn: roboticsClub));
      await tester.pumpAndSettle();
      await _openDashboard(tester);

      await tester.ensureVisible(find.text('Log Out'));
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(_auth(tester).isSignedIn, isFalse);
      // The gate hides the dashboard, and the back button leads to the
      // guest Profile.
      expect(find.byType(ClubDashboardScreen), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(_selectedTab(tester), AppTab.profile.index);
      expect(find.text('Guest'), findsOneWidget);
    });

    testWidgets('students and unverified clubs get no dashboard link, but '
        'keep the five tabs', (tester) async {
      for (final account in [studentAda, _unverifiedClub]) {
        await tester.pumpWidget(_app(signedIn: account));
        await tester.pumpAndSettle();
        await _openTab(tester, AppTab.profile);
        expect(find.text('Club Dashboard'), findsNothing, reason: account.name);

        await _openTab(tester, AppTab.events);
        expect(_selectedTab(tester), AppTab.events.index);
      }
    });

    testWidgets('the dashboard route still checks the role and the email', (
      tester,
    ) async {
      for (final (account, blocked) in [
        (studentAda, 'Your student account is ready'),
        (_unverifiedClub, 'Verify your email'),
        (null, 'Welcome back'),
      ]) {
        await tester.pumpWidget(_app(signedIn: account));
        await tester.pumpAndSettle();
        Navigator.of(
          tester.element(find.byType(NavigationBar)),
        ).pushNamed(ClubDashboardScreen.routeName);
        await tester.pumpAndSettle();

        expect(find.byType(ClubDashboardScreen), findsNothing);
        expect(find.textContaining(blocked), findsWidgets, reason: blocked);
        if (account == _unverifiedClub) {
          expect(find.byType(VerifyEmailScreen), findsOneWidget);
        }
      }
    });

    testWidgets('the dashboard header fits a small phone with large text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(_app(signedIn: roboticsClub));
      await tester.pumpAndSettle();
      await _openDashboard(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(BackButton), findsOneWidget);
      expect(
        tester.getRect(find.byType(BackButton)).top,
        greaterThanOrEqualTo(0),
      );
    });
  });

  group('guest Profile buttons', () {
    Future<void> pumpGuestProfile(WidgetTester tester) async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      await _openTab(tester, AppTab.profile);
    }

    Finder button(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    );

    /// The button's style as it draws: its own style over the theme's.
    ButtonStyle styleOf(WidgetTester tester, String label) {
      final widget = tester.widget<ButtonStyleButton>(button(label));
      final context = tester.element(button(label));
      final themeStyle = switch (widget) {
        FilledButton() => FilledButtonTheme.of(context).style,
        OutlinedButton() => OutlinedButtonTheme.of(context).style,
        _ => null,
      };
      return (widget.style ?? const ButtonStyle()).merge(themeStyle);
    }

    testWidgets('Sign Up text shows on the dark card', (tester) async {
      await pumpGuestProfile(tester);

      for (final label in ['Log In', 'Sign Up']) {
        // What is painted: the button's fill over the dark green card.
        final fill = tester
            .widget<Material>(
              find.descendant(
                of: button(label),
                matching: find.byType(Material),
              ),
            )
            .color;
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        final text = paragraph.text.style!.color!;
        final background = Color.alphaBlend(
          fill ?? Colors.transparent,
          AppColors.primary,
        );
        expect(
          _contrast(text, background),
          greaterThanOrEqualTo(4.5),
          reason: '$label: $text on $background',
        );
      }
    });

    testWidgets('both buttons keep 4.5:1 text contrast in every state', (
      tester,
    ) async {
      await pumpGuestProfile(tester);

      for (final label in ['Log In', 'Sign Up']) {
        final style = styleOf(tester, label);
        for (final states in <Set<WidgetState>>[
          {},
          {WidgetState.hovered},
          {WidgetState.focused},
          {WidgetState.pressed},
          {WidgetState.hovered, WidgetState.pressed},
          {WidgetState.disabled},
        ]) {
          final fill =
              style.backgroundColor?.resolve(states) ?? Colors.transparent;
          final overlay =
              style.overlayColor?.resolve(states) ?? Colors.transparent;
          final background = Color.alphaBlend(
            overlay,
            Color.alphaBlend(fill, AppColors.primary),
          );
          final text = style.foregroundColor!.resolve(states)!;
          expect(
            _contrast(text, background),
            greaterThanOrEqualTo(4.5),
            reason: '$label $states',
          );
        }
      }
    });

    testWidgets('the Sign Up outline stays visible, and brighter in focus', (
      tester,
    ) async {
      await pumpGuestProfile(tester);
      final side = styleOf(tester, 'Sign Up').side!;

      final idle = side.resolve({})!;
      final focused = side.resolve({WidgetState.focused})!;
      expect(_contrast(idle.color, AppColors.primary), greaterThanOrEqualTo(3));
      expect(_contrast(focused.color, AppColors.primary), greaterThan(3));
      expect(focused.width, greaterThan(idle.width));
    });

    testWidgets('both buttons are full 48 dp targets and still work', (
      tester,
    ) async {
      await pumpGuestProfile(tester);
      for (final label in ['Log In', 'Sign Up']) {
        expect(tester.getSize(button(label)).height, greaterThanOrEqualTo(48));
      }

      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(find.byType(ClubSignUpScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountFlowScreen), findsOneWidget);
    });
  });
}

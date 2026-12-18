import 'package:flutter/material.dart';

import '../screens/club/add_event_screen.dart';
import '../screens/club/club_auth_gate.dart';
import '../screens/club/club_dashboard_screen.dart';
import '../screens/club/club_login_screen.dart';
import '../screens/club/club_signup_screen.dart';
import '../screens/profile/account_flow_screen.dart';
import '../theme/club_theme.dart';

/// Named routes for the club flow:
/// Club Login → Club Sign-Up, Club Login → Club Dashboard → Add Event.
///
/// The login, dashboard and add event routes go through [ClubAuthGate], so
/// the protected screens are only shown to a signed-in club with a verified
/// email. Everyone else sees the login or email verification screen.
///
/// Every club screen is wrapped in [ClubTheme], so it uses the new palette.
final Map<String, WidgetBuilder> clubRoutes = {
  ClubLoginScreen.routeName: (_) => const ClubTheme(child: ClubAuthGate()),
  ClubSignUpScreen.routeName: (_) => const ClubTheme(child: ClubSignUpScreen()),
  ClubDashboardScreen.routeName: (_) => const ClubTheme(child: ClubAuthGate()),
  AddEventScreen.routeName: (_) =>
      const ClubTheme(child: ClubAuthGate(child: AddEventScreen())),
  // Login for students and clubs from the Profile tab. It closes itself
  // when the account is ready instead of opening the dashboard.
  AccountFlowScreen.routeName: (_) => const AccountFlowScreen(),
};

import 'package:flutter/material.dart';

import '../screens/club/add_event_screen.dart';
import '../screens/club/club_auth_gate.dart';
import '../screens/club/club_dashboard_screen.dart';
import '../screens/club/club_login_screen.dart';
import '../screens/club/club_signup_screen.dart';

/// Named routes for the club flow:
/// Club Login → Club Sign-Up, Club Login → Club Dashboard → Add Event.
///
/// The login, dashboard and add event routes go through [ClubAuthGate], so
/// the protected screens are only shown to a signed-in club and everyone
/// else sees the login screen.
final Map<String, WidgetBuilder> clubRoutes = {
  ClubLoginScreen.routeName: (_) => const ClubAuthGate(),
  ClubSignUpScreen.routeName: (_) => const ClubSignUpScreen(),
  ClubDashboardScreen.routeName: (_) => const ClubAuthGate(),
  AddEventScreen.routeName: (_) => const ClubAuthGate(child: AddEventScreen()),
};

import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../services/preferences_service.dart';
import 'club_auth_provider.dart';
import 'saved_events.dart';

/// Provides [SavedEvents], stored by [preferences], for a [MultiProvider]
/// below [ClubAuthProvider]. It shows the signed-in account's list and
/// switches lists on login and logout.
SingleChildWidget savedEventsProvider(PreferencesService? preferences) =>
    ChangeNotifierProxyProvider<ClubAuthProvider, SavedEvents>(
      create: (_) => SavedEvents(preferences: preferences),
      update: (_, auth, saved) {
        // Until the saved login is restored, nobody has logged in or out.
        if (auth.status != AuthStatus.unknown) {
          saved!.updateAccount(auth.account?.uid);
        }
        return saved!;
      },
    );

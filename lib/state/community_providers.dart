import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../repositories/collaboration_repository.dart';
import '../repositories/showcase_repository.dart';
import 'club_auth_provider.dart';
import 'collaboration_provider.dart';
import 'collaboration_request_provider.dart';
import 'showcase_provider.dart';

/// The Community providers, for a [MultiProvider] below [ClubAuthProvider].
///
/// Each provider follows the signed-in account through
/// [ChangeNotifierProxyProvider], so screens only read them:
///
/// ```dart
/// final showcases = context.watch<ShowcaseProvider>();
/// final collaborations = context.watch<CollaborationProvider>();
/// final requests = context.watch<CollaborationRequestProvider>();
/// ```
///
/// main.dart passes the Firestore repositories; tests pass in-memory fakes.
/// The providers are created the first time a screen reads them.
List<SingleChildWidget> communityProviders({
  required ShowcaseRepository showcases,
  required CollaborationRepository collaborations,
}) => [
  ChangeNotifierProxyProvider<ClubAuthProvider, ShowcaseProvider>(
    create: (_) => ShowcaseProvider(showcases),
    update: (_, auth, provider) => provider!..updateAccount(auth.account),
  ),
  ChangeNotifierProxyProvider<ClubAuthProvider, CollaborationProvider>(
    create: (_) => CollaborationProvider(collaborations),
    update: (_, auth, provider) => provider!..updateAccount(auth.account),
  ),
  ChangeNotifierProxyProvider<ClubAuthProvider, CollaborationRequestProvider>(
    create: (_) => CollaborationRequestProvider(collaborations),
    update: (_, auth, provider) => provider!..updateAccount(auth.account),
  ),
];

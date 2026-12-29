import 'dart:async';

import '../models/showcase.dart';

/// A loaded Showcase list together with Firestore snapshot freshness metadata.
class CachedShowcaseList {
  const CachedShowcaseList(this.showcases, {required this.isFromCache});

  final List<Showcase> showcases;
  final bool isFromCache;
}

/// Optional repository capability for providers that need cache metadata.
/// Fake repositories may implement only ShowcaseRepository as before.
abstract interface class CacheAwareShowcaseSource {
  Stream<CachedShowcaseList> watchShowcasesWithCache();
}

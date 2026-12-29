import 'dart:async';

import 'package:campusly/models/showcase.dart';
import 'package:campusly/repositories/cached_showcase_source.dart';
import 'package:campusly/repositories/showcase_repository.dart';
import 'package:campusly/state/showcase_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCachedRepository
    implements ShowcaseRepository, CacheAwareShowcaseSource {
  final controller = StreamController<CachedShowcaseList>();

  @override
  Stream<CachedShowcaseList> watchShowcasesWithCache() => controller.stream;

  @override
  Stream<List<Showcase>> watchShowcases() =>
      controller.stream.map((snapshot) => snapshot.showcases);

  @override
  Future<Showcase?> getShowcase(String id) async => null;

  @override
  Future<String> createShowcase(Showcase showcase) async => 'new';

  @override
  Future<void> updateShowcase(Showcase showcase) async {}

  @override
  Future<void> deleteShowcase(String id) async {}
}

void main() {
  test(
    'Showcase provider updates freshness when Firestore metadata changes',
    () async {
      final repository = FakeCachedRepository();
      final provider = ShowcaseProvider(repository);
      addTearDown(() async {
        provider.dispose();
        await repository.controller.close();
      });

      repository.controller.add(
        const CachedShowcaseList([], isFromCache: true),
      );
      await Future<void>.delayed(Duration.zero);
      expect(provider.isLoading, isFalse);
      expect(provider.isFromCache, isTrue);

      // Reconnection can change only metadata, not document contents.
      repository.controller.add(
        const CachedShowcaseList([], isFromCache: false),
      );
      await Future<void>.delayed(Duration.zero);
      expect(provider.isFromCache, isFalse);
    },
  );
}

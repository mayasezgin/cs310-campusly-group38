import 'dart:async';

import 'package:campusly/models/showcase.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/repositories/showcase_repository.dart';

/// In-memory [ShowcaseRepository] for tests, so they don't need Firebase.
///
/// Its stream emits the current showcases on listen and again after every
/// change, like Firestore snapshots.
class FakeShowcaseRepository implements ShowcaseRepository {
  FakeShowcaseRepository([Iterable<Showcase> showcases = const []]) {
    for (final showcase in showcases) {
      _showcases[showcase.id] = showcase;
    }
  }

  final _showcases = <String, Showcase>{};
  final _changes = StreamController<void>.broadcast();
  Object? _error;
  int _nextId = 1;

  /// How many times a stream was listened to.
  int watchCount = 0;

  /// The showcases passed to [createShowcase] and [updateShowcase], in order.
  final saved = <Showcase>[];

  /// When set, writes throw it.
  DataException? writeError;

  /// The server time given to new and updated showcases.
  DateTime now = DateTime(2026, 12, 18, 12);

  Showcase? operator [](String id) => _showcases[id];

  /// Makes the open stream, and new ones until [recover], fail with [error].
  void failWith(Object error) {
    _error = error;
    _changes.add(null);
  }

  void recover() => _error = null;

  List<Showcase> get _newestFirst =>
      _showcases.values.toList()
        ..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));

  @override
  Stream<List<Showcase>> watchShowcases() async* {
    watchCount++;
    if (_error != null) throw _error!;
    yield _newestFirst;
    await for (final _ in _changes.stream) {
      if (_error != null) throw _error!;
      yield _newestFirst;
    }
  }

  @override
  Future<Showcase?> getShowcase(String id) async => _showcases[id];

  @override
  Future<String> createShowcase(Showcase showcase) async {
    if (writeError != null) throw writeError!;
    saved.add(showcase);
    final id = 'showcase-${_nextId++}';
    _showcases[id] = showcase.copyWith(id: id, createdAt: now, updatedAt: now);
    _changes.add(null);
    return id;
  }

  @override
  Future<void> updateShowcase(Showcase showcase) async {
    if (writeError != null) throw writeError!;
    final existing = _showcases[showcase.id];
    if (existing == null) {
      throw const DataException('This item no longer exists.');
    }
    saved.add(showcase);
    // Like Firestore, the author and creation time never change.
    _showcases[showcase.id] = Showcase(
      id: showcase.id,
      title: showcase.title,
      description: showcase.description,
      tags: showcase.tags,
      projectUrl: showcase.projectUrl,
      imageUrl: showcase.imageUrl,
      authorId: existing.authorId,
      authorName: existing.authorName,
      createdAt: existing.createdAt,
      updatedAt: now,
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteShowcase(String id) async {
    if (writeError != null) throw writeError!;
    _showcases.remove(id);
    _changes.add(null);
  }
}

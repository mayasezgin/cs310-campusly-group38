import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/showcase.dart';
import '../repositories/data_exception.dart';
import '../repositories/cached_showcase_source.dart';
import '../repositories/showcase_repository.dart';
import 'community_access.dart';

/// Student Showcase posts, provided with Provider.
///
/// Listens to every showcase in real time, newest first. Anyone can browse;
/// only a signed-in student with a verified email ([canPost]) can post, and
/// only the author can edit or delete a showcase ([canEdit]).
///
/// Registered in main.dart through `communityProviders()`, which keeps
/// [account] in sync with [ClubAuthProvider]. Screens never talk to Firebase
/// directly.
class ShowcaseProvider extends ChangeNotifier with CommunityAccountAware {
  ShowcaseProvider(this._repository) {
    _listen();
  }

  final ShowcaseRepository _repository;
  StreamSubscription<List<Showcase>>? _subscription;

  List<Showcase> _showcases = const [];
  bool _isLoading = true;
  bool _isFromCache = false;
  String? _errorMessage;

  /// Every showcase, newest first.
  List<Showcase> get showcases => _showcases;

  /// The signed-in student's showcases, newest first. Empty when signed out.
  List<Showcase> get myShowcases {
    final uid = currentUserId;
    return uid == null ? const [] : showcasesBy(uid);
  }

  /// Showcases posted by the student with Firebase UID [authorId].
  List<Showcase> showcasesBy(String authorId) =>
      List.unmodifiable(_showcases.where((s) => s.authorId == authorId));

  /// Showcases with [tag], ignoring case.
  List<Showcase> showcasesTagged(String tag) {
    final wanted = tag.trim().toLowerCase();
    return List.unmodifiable(
      _showcases.where((s) => s.tags.any((t) => t.toLowerCase() == wanted)),
    );
  }

  /// The loaded showcase with [id], or null if there is none.
  Showcase? showcaseById(String id) {
    for (final showcase in _showcases) {
      if (showcase.id == id) return showcase;
    }
    return null;
  }

  /// Whether the signed-in account can edit and delete [showcase].
  bool canEdit(Showcase showcase) =>
      canPost && showcase.isOwnedBy(currentUserId);

  /// True until the first result (or error) arrives, and again after [retry].
  bool get isLoading => _isLoading;

  /// A readable message when loading failed, otherwise null.
  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  /// True when the visible list came from local Firestore cache.
  bool get isFromCache => _isFromCache;

  /// True when loading finished without an error and there are no showcases.
  bool get isEmpty => !_isLoading && !hasError && _showcases.isEmpty;

  /// Starts listening again, for example after an error.
  void retry() {
    _listen();
    notifyListeners();
  }

  /// Posts a showcase for the signed-in student and returns its ID. The text
  /// is trimmed, and empty tags and links are left out. The list updates by
  /// itself.
  ///
  /// Throws a [DataException] with a readable message when the account
  /// can't post, the input breaks a limit in [Showcase] or saving fails.
  Future<String> createShowcase({
    required String title,
    required String description,
    List<String> tags = const [],
    String? projectUrl,
    String? imageUrl,
  }) async {
    final author = requirePoster();
    final showcase = Showcase(
      id: '',
      title: title,
      description: description,
      tags: tags,
      projectUrl: projectUrl,
      imageUrl: imageUrl,
      authorId: author.uid,
      authorName: author.name,
    ).normalized();
    _checkValid(showcase.validate());
    return _repository.createShowcase(showcase);
  }

  /// Saves changes to one of the signed-in student's showcases. Use
  /// [Showcase.copyWith] on a loaded showcase; pass an empty string to remove
  /// a link.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> updateShowcase(Showcase showcase) async {
    _requireOwner(showcase);
    final cleaned = showcase.normalized();
    _checkValid(cleaned.validate());
    await _repository.updateShowcase(cleaned);
  }

  /// Deletes one of the signed-in student's showcases.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> deleteShowcase(Showcase showcase) async {
    _requireOwner(showcase);
    await _repository.deleteShowcase(showcase.id);
  }

  void _requireOwner(Showcase showcase) {
    final uid = requirePoster().uid;
    // The loaded copy is the source of truth for who owns the showcase.
    final owner = showcaseById(showcase.id)?.authorId ?? showcase.authorId;
    if (owner != uid) throw notOwnerError();
  }

  void _checkValid(String? problem) {
    if (problem != null) throw invalidInputError(problem);
  }

  void _listen() {
    _subscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    // Firestore offers cache metadata; in-memory test repositories can keep
    // using the ordinary stream without needing to implement that interface.
    final source = _repository;
    final Stream<List<Showcase>> stream = source is CacheAwareShowcaseSource
        ? (source as CacheAwareShowcaseSource).watchShowcasesWithCache().map((
            snapshot,
          ) {
            _isFromCache = snapshot.isFromCache;
            return snapshot.showcases;
          })
        : source.watchShowcases();
    if (source is! CacheAwareShowcaseSource) _isFromCache = false;

    _subscription = stream.listen(
      (showcases) {
        _showcases = List.unmodifiable(
          [...showcases]
            ..sort((a, b) => compareNewestFirst(a.createdAt, b.createdAt)),
        );
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = error is DataException
            ? error.message
            : 'Could not load showcases. Please try again.';
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

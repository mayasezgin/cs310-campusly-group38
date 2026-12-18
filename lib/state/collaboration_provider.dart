import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/collaboration.dart';
import '../repositories/collaboration_repository.dart';
import '../repositories/data_exception.dart';
import 'community_access.dart';

/// Project Collaboration posts, provided with Provider.
///
/// Listens to every collaboration in real time, newest first. Anyone can
/// browse; only a signed-in student with a verified email ([canPost]) can
/// post, and only the owner can edit, close or delete a collaboration
/// ([canEdit]). Requests to join are handled by
/// [CollaborationRequestProvider].
///
/// Registered in main.dart through `communityProviders()`, which keeps
/// [account] in sync with [ClubAuthProvider]. Screens never talk to Firebase
/// directly.
class CollaborationProvider extends ChangeNotifier with CommunityAccountAware {
  CollaborationProvider(this._repository) {
    _listen();
  }

  final CollaborationRepository _repository;
  StreamSubscription<List<Collaboration>>? _subscription;

  List<Collaboration> _collaborations = const [];
  bool _isLoading = true;
  String? _errorMessage;

  /// Every collaboration, open and closed, newest first.
  List<Collaboration> get collaborations => _collaborations;

  /// Collaborations that accept requests: open and not full. Newest first.
  List<Collaboration> get openCollaborations =>
      List.unmodifiable(_collaborations.where((c) => c.isOpen && !c.isFull));

  /// Collaborations the signed-in student owns. Empty when signed out.
  List<Collaboration> get myCollaborations {
    final uid = currentUserId;
    return uid == null ? const [] : collaborationsBy(uid);
  }

  /// Collaborations the signed-in student joined through an accepted
  /// request. Empty when signed out.
  List<Collaboration> get joinedCollaborations {
    final uid = currentUserId;
    if (uid == null) return const [];
    return List.unmodifiable(
      _collaborations.where((c) => c.hasCollaborator(uid)),
    );
  }

  /// Collaborations owned by the student with Firebase UID [ownerId].
  List<Collaboration> collaborationsBy(String ownerId) =>
      List.unmodifiable(_collaborations.where((c) => c.ownerId == ownerId));

  /// The loaded collaboration with [id], or null if there is none.
  Collaboration? collaborationById(String id) {
    for (final collaboration in _collaborations) {
      if (collaboration.id == id) return collaboration;
    }
    return null;
  }

  /// Whether the signed-in account can edit, close and delete
  /// [collaboration].
  bool canEdit(Collaboration collaboration) =>
      canPost && collaboration.isOwnedBy(currentUserId);

  /// True until the first result (or error) arrives, and again after [retry].
  bool get isLoading => _isLoading;

  /// A readable message when loading failed, otherwise null.
  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  /// True when loading finished without an error and there are no
  /// collaborations.
  bool get isEmpty => !_isLoading && !hasError && _collaborations.isEmpty;

  /// Starts listening again, for example after an error.
  void retry() {
    _listen();
    notifyListeners();
  }

  /// Posts an open collaboration for the signed-in student and returns its
  /// ID. The text is trimmed and empty skills are left out. The list updates
  /// by itself.
  ///
  /// Throws a [DataException] with a readable message when the account
  /// can't post, the input breaks a limit in [Collaboration] or saving
  /// fails.
  Future<String> createCollaboration({
    required String title,
    required String description,
    List<String> skills = const [],
    int maxCollaborators = 1,
  }) async {
    final owner = requirePoster();
    final collaboration = Collaboration(
      id: '',
      title: title,
      description: description,
      skills: skills,
      maxCollaborators: maxCollaborators,
      ownerId: owner.uid,
      ownerName: owner.name,
    ).normalized();
    _checkValid(collaboration.validate());
    return _repository.createCollaboration(collaboration);
  }

  /// Saves changes to one of the signed-in student's collaborations: title,
  /// description, skills, [Collaboration.maxCollaborators] and
  /// [Collaboration.status]. Use [Collaboration.copyWith] on a loaded
  /// collaboration. Collaborators can't be changed here.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> updateCollaboration(Collaboration collaboration) async {
    final current = _requireOwner(collaboration);
    // Validate against the collaborators the server has, so the limit
    // can't drop below them.
    final cleaned = collaboration
        .copyWith(
          collaboratorIds:
              current?.collaboratorIds ?? collaboration.collaboratorIds,
        )
        .normalized();
    _checkValid(cleaned.validate());
    await _repository.updateCollaboration(cleaned);
  }

  /// Opens or closes one of the signed-in student's collaborations. A closed
  /// collaboration stays visible but accepts no new requests.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> setStatus(
    Collaboration collaboration,
    CollaborationStatus status,
  ) => updateCollaboration(
    (collaborationById(collaboration.id) ?? collaboration).copyWith(
      status: status,
    ),
  );

  /// Deletes one of the signed-in student's collaborations and every request
  /// sent to it.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> deleteCollaboration(Collaboration collaboration) async {
    final current = _requireOwner(collaboration);
    await _repository.deleteCollaboration(current ?? collaboration);
  }

  /// Checks that the signed-in student owns [collaboration] and returns the
  /// loaded copy, if any.
  Collaboration? _requireOwner(Collaboration collaboration) {
    final uid = requirePoster().uid;
    // The loaded copy is the source of truth for who owns the post.
    final current = collaborationById(collaboration.id);
    if ((current ?? collaboration).ownerId != uid) throw notOwnerError();
    return current;
  }

  void _checkValid(String? problem) {
    if (problem != null) throw invalidInputError(problem);
  }

  void _listen() {
    _subscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    _subscription = _repository.watchCollaborations().listen(
      (collaborations) {
        _collaborations = List.unmodifiable(
          [...collaborations]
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
            : 'Could not load collaborations. Please try again.';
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

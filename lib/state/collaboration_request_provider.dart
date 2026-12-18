import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/club_account.dart';
import '../models/collaboration.dart';
import '../models/collaboration_request.dart';
import '../repositories/collaboration_repository.dart';
import '../repositories/data_exception.dart';
import 'community_access.dart';

/// The signed-in student's collaboration requests, provided with Provider.
///
/// Listens in real time to the requests sent to the student's
/// collaborations ([incomingRequests]) and the requests the student sent
/// ([sentRequests]). Both lists are empty, and nothing is loaded, unless a
/// student with a verified email is signed in ([canPost]); they reload when
/// another account signs in.
///
/// Registered in main.dart through `communityProviders()`, which keeps
/// [account] in sync with [ClubAuthProvider]. Screens never talk to Firebase
/// directly.
class CollaborationRequestProvider extends ChangeNotifier
    with CommunityAccountAware {
  CollaborationRequestProvider(this._repository);

  final CollaborationRepository _repository;
  StreamSubscription<List<CollaborationRequest>>? _incomingSubscription;
  StreamSubscription<List<CollaborationRequest>>? _sentSubscription;

  List<CollaborationRequest> _incoming = const [];
  List<CollaborationRequest> _sent = const [];
  bool _incomingLoaded = true;
  bool _sentLoaded = true;
  String? _errorMessage;
  final _processing = <String>{};
  bool _isDisposed = false;

  /// Requests sent to the signed-in student's collaborations, newest first.
  List<CollaborationRequest> get incomingRequests => _incoming;

  /// Incoming requests that wait for the student's answer, newest first.
  List<CollaborationRequest> get pendingIncomingRequests =>
      List.unmodifiable(_incoming.where((r) => r.isPending));

  /// How many incoming requests wait for an answer, for example for a badge.
  int get pendingIncomingCount => _incoming.where((r) => r.isPending).length;

  /// Requests the signed-in student sent, newest first.
  List<CollaborationRequest> get sentRequests => _sent;

  /// Incoming requests for the student's collaboration [collaborationId],
  /// newest first.
  List<CollaborationRequest> requestsFor(String collaborationId) =>
      List.unmodifiable(
        _incoming.where((r) => r.collaborationId == collaborationId),
      );

  /// The signed-in student's request for [collaborationId], or null if they
  /// haven't sent one (or withdrew it).
  CollaborationRequest? sentRequestFor(String collaborationId) {
    for (final request in _sent) {
      if (request.collaborationId == collaborationId) return request;
    }
    return null;
  }

  /// Why the signed-in account can't request to join [collaboration], for
  /// example "This project has no open spots left.", or null if it can.
  String? requestBlockedReason(Collaboration collaboration) =>
      _requestBlock(collaboration)?.message;

  /// Whether the signed-in account can request to join [collaboration].
  bool canRequest(Collaboration collaboration) =>
      _requestBlock(collaboration) == null;

  /// True while a request with [requestId] is being sent, accepted,
  /// declined or withdrawn, so its buttons can be disabled.
  bool isProcessing(String requestId) => _processing.contains(requestId);

  /// True while the signed-in student's request to [collaborationId] is
  /// being sent.
  bool isSendingTo(String collaborationId) {
    final uid = currentUserId;
    return uid != null &&
        isProcessing(CollaborationRequest.idFor(collaborationId, uid));
  }

  /// True until both request lists have loaded, and again after [retry].
  bool get isLoading => !_incomingLoaded || !_sentLoaded;

  /// A readable message when loading failed, otherwise null.
  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  /// Starts listening again, for example after an error.
  void retry() {
    _listen();
    notifyListeners();
  }

  /// Sends a request to join [collaboration] with an optional [message] to
  /// the owner, and returns the request's ID. [sentRequests] updates by
  /// itself.
  ///
  /// Throws a [DataException] with a readable message when the student can't
  /// join (see [requestBlockedReason]), already sent a request, or sending
  /// fails.
  Future<String> sendRequest(
    Collaboration collaboration, {
    String message = '',
  }) async {
    final requester = requirePoster();
    final block = _requestBlock(collaboration);
    if (block != null) throw block;
    final request = CollaborationRequest(
      id: '',
      collaborationId: collaboration.id,
      collaborationTitle: collaboration.title,
      ownerId: collaboration.ownerId,
      requesterId: requester.uid,
      requesterName: requester.name,
      message: message.trim(),
    );
    final problem = request.validate();
    if (problem != null) throw invalidInputError(problem);
    return _track(
      CollaborationRequest.idFor(collaboration.id, requester.uid),
      () => _repository.sendRequest(request),
    );
  }

  /// Accepts a pending request to one of the signed-in student's
  /// collaborations. The requester joins the collaboration's collaborators.
  ///
  /// Throws a [DataException] with a readable message when it fails, for
  /// example when the collaboration is full.
  Future<void> acceptRequest(CollaborationRequest request) =>
      _answer(request, _repository.acceptRequest);

  /// Declines a pending request to one of the signed-in student's
  /// collaborations.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> declineRequest(CollaborationRequest request) =>
      _answer(request, _repository.declineRequest);

  /// Withdraws one of the signed-in student's pending requests. They can
  /// send a new one afterwards.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> withdrawRequest(CollaborationRequest request) async {
    final uid = requirePoster().uid;
    final current = _loaded(request);
    if (current.requesterId != uid) throw notOwnerError();
    _requirePending(current);
    await _track(current.id, () => _repository.withdrawRequest(current.id));
  }

  Future<void> _answer(
    CollaborationRequest request,
    Future<void> Function(String requestId) action,
  ) async {
    final uid = requirePoster().uid;
    final current = _loaded(request);
    if (current.ownerId != uid) throw notOwnerError();
    _requirePending(current);
    await _track(current.id, () => action(current.id));
  }

  void _requirePending(CollaborationRequest request) {
    if (!request.isPending) {
      throw const DataException(
        'This request has already been answered or withdrawn.',
        code: 'failed-precondition',
      );
    }
  }

  DataException? _requestBlock(Collaboration collaboration) {
    final accessError = communityAccessError(account);
    if (accessError != null) return accessError;
    final block = collaboration.joinBlockFor(currentUserId!);
    if (block != null) {
      return DataException(block.message, code: 'failed-precondition');
    }
    final existing = sentRequestFor(collaboration.id);
    if (existing == null) return null;
    return switch (existing.status) {
      CollaborationRequestStatus.pending => const DataException(
        'You have already sent a request for this project.',
        code: 'already-exists',
      ),
      CollaborationRequestStatus.declined => const DataException(
        'Your request for this project was declined.',
        code: 'already-exists',
      ),
      CollaborationRequestStatus.accepted => DataException(
        CollaborationJoinBlock.alreadyCollaborator.message,
        code: 'already-exists',
      ),
    };
  }

  /// The loaded copy of [request] from either list, or [request] itself
  /// when it isn't loaded. The loaded copy is the source of truth for who
  /// owns and sent a request, so an edited copy can't pass the checks.
  CollaborationRequest _loaded(CollaborationRequest request) {
    for (final loaded in [..._incoming, ..._sent]) {
      if (loaded.id == request.id) return loaded;
    }
    return request;
  }

  Future<T> _track<T>(String requestId, Future<T> Function() action) async {
    _processing.add(requestId);
    notifyListeners();
    try {
      return await action();
    } finally {
      _processing.remove(requestId);
      notifyListeners();
    }
  }

  @override
  void onAccountChanged(ClubAccount? previous) => _listen();

  void _listen() {
    _cancelSubscriptions();
    _incoming = const [];
    _sent = const [];
    _processing.clear();
    _errorMessage = null;

    final uid = canPost ? currentUserId : null;
    if (uid == null) {
      _incomingLoaded = true;
      _sentLoaded = true;
      return;
    }
    _incomingLoaded = false;
    _sentLoaded = false;
    _incomingSubscription = _repository.watchIncomingRequests(uid).listen((
      requests,
    ) {
      _incoming = _sorted(requests);
      _incomingLoaded = true;
      notifyListeners();
    }, onError: _onError);
    _sentSubscription = _repository.watchSentRequests(uid).listen((requests) {
      _sent = _sorted(requests);
      _sentLoaded = true;
      notifyListeners();
    }, onError: _onError);
  }

  void _onError(Object error) {
    // A failed Firestore stream stops, so it counts as loaded until retry.
    _incomingLoaded = true;
    _sentLoaded = true;
    _errorMessage = error is DataException
        ? error.message
        : 'Could not load collaboration requests. Please try again.';
    notifyListeners();
  }

  static List<CollaborationRequest> _sorted(
    List<CollaborationRequest> requests,
  ) => List.unmodifiable(
    [...requests]..sort((a, b) => compareNewestFirst(a.createdAt, b.createdAt)),
  );

  void _cancelSubscriptions() {
    _incomingSubscription?.cancel();
    _sentSubscription?.cancel();
    _incomingSubscription = null;
    _sentSubscription = null;
  }

  // An answer can finish after the provider is gone, for example when the
  // app closes while a request is being accepted.
  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cancelSubscriptions();
    super.dispose();
  }
}

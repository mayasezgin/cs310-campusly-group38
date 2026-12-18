import 'dart:async';

import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/collaboration_request.dart';
import 'package:campusly/repositories/collaboration_repository.dart';
import 'package:campusly/repositories/data_exception.dart';

/// In-memory [CollaborationRepository] for tests, so they don't need
/// Firebase.
///
/// It follows the same rules as FirestoreCollaborationRepository: one
/// request per student and collaboration, only pending requests can be
/// answered or withdrawn, and accepting adds the requester as a
/// collaborator. Its streams emit on listen and again after every change.
class FakeCollaborationRepository implements CollaborationRepository {
  FakeCollaborationRepository({
    Iterable<Collaboration> collaborations = const [],
    Iterable<CollaborationRequest> requests = const [],
  }) {
    for (final collaboration in collaborations) {
      _collaborations[collaboration.id] = collaboration;
    }
    for (final request in requests) {
      _requests[request.id] = request;
    }
  }

  final _collaborations = <String, Collaboration>{};
  final _requests = <String, CollaborationRequest>{};
  final _changes = StreamController<void>.broadcast();
  Object? _error;
  int _nextId = 1;

  /// The server time given to new and updated documents. Each write moves
  /// it forward by a minute, so newer documents sort first.
  DateTime now = DateTime(2026, 12, 18, 12);

  /// How many times each kind of stream was listened to, by owner or
  /// requester UID, for example `incoming:student-a`.
  final watchCounts = <String, int>{};

  /// When set, writes throw it.
  DataException? writeError;

  Collaboration? collaboration(String id) => _collaborations[id];
  CollaborationRequest? request(String id) => _requests[id];
  Iterable<CollaborationRequest> get allRequests => _requests.values;

  /// Makes the open streams, and new ones until [recover], fail with [error].
  void failWith(Object error) {
    _error = error;
    _changes.add(null);
  }

  void recover() => _error = null;

  DateTime _tick() => now = now.add(const Duration(minutes: 1));

  void _changed() => _changes.add(null);

  Stream<List<T>> _watch<T>(String key, List<T> Function() read) async* {
    watchCounts[key] = (watchCounts[key] ?? 0) + 1;
    if (_error != null) throw _error!;
    yield read();
    await for (final _ in _changes.stream) {
      if (_error != null) throw _error!;
      yield read();
    }
  }

  static int _newestFirst(DateTime? a, DateTime? b) => b!.compareTo(a!);

  List<CollaborationRequest> _requestsWhere(
    bool Function(CollaborationRequest) test,
  ) =>
      _requests.values.where(test).toList()
        ..sort((a, b) => _newestFirst(a.createdAt, b.createdAt));

  @override
  Stream<List<Collaboration>> watchCollaborations() => _watch(
    'collaborations',
    () =>
        _collaborations.values.toList()
          ..sort((a, b) => _newestFirst(a.createdAt, b.createdAt)),
  );

  @override
  Future<Collaboration?> getCollaboration(String id) async =>
      _collaborations[id];

  @override
  Future<String> createCollaboration(Collaboration collaboration) async {
    if (writeError != null) throw writeError!;
    final id = 'collaboration-${_nextId++}';
    final time = _tick();
    _collaborations[id] = collaboration.copyWith(
      id: id,
      status: CollaborationStatus.open,
      collaboratorIds: const [],
      createdAt: time,
      updatedAt: time,
    );
    _changed();
    return id;
  }

  @override
  Future<void> updateCollaboration(Collaboration collaboration) async {
    if (writeError != null) throw writeError!;
    final existing = _collaborations[collaboration.id];
    if (existing == null) {
      throw const DataException('This item no longer exists.');
    }
    // Like Firestore, the owner, collaborators and creation time stay.
    _collaborations[collaboration.id] = collaboration.copyWith(
      ownerId: existing.ownerId,
      ownerName: existing.ownerName,
      collaboratorIds: existing.collaboratorIds,
      createdAt: existing.createdAt,
      updatedAt: _tick(),
    );
    _changed();
  }

  @override
  Future<void> deleteCollaboration(Collaboration collaboration) async {
    if (writeError != null) throw writeError!;
    _collaborations.remove(collaboration.id);
    _requests.removeWhere((_, r) => r.collaborationId == collaboration.id);
    _changed();
  }

  @override
  Stream<List<CollaborationRequest>> watchIncomingRequests(String ownerId) =>
      _watch(
        'incoming:$ownerId',
        () => _requestsWhere((r) => r.ownerId == ownerId),
      );

  @override
  Stream<List<CollaborationRequest>> watchSentRequests(String requesterId) =>
      _watch(
        'sent:$requesterId',
        () => _requestsWhere((r) => r.requesterId == requesterId),
      );

  @override
  Future<String> sendRequest(CollaborationRequest request) async {
    if (writeError != null) throw writeError!;
    final id = CollaborationRequest.idFor(
      request.collaborationId,
      request.requesterId,
    );
    if (_requests.containsKey(id)) {
      throw const DataException(
        'You have already sent a request for this project.',
        code: 'already-exists',
      );
    }
    final collaboration = _collaborations[request.collaborationId];
    if (collaboration == null) {
      throw const DataException(
        'This item no longer exists.',
        code: 'not-found',
      );
    }
    final block = collaboration.joinBlockFor(request.requesterId);
    if (block != null) {
      throw DataException(block.message, code: 'failed-precondition');
    }
    final time = _tick();
    _requests[id] = request.copyWith(
      id: id,
      collaborationTitle: collaboration.title,
      ownerId: collaboration.ownerId,
      status: CollaborationRequestStatus.pending,
      createdAt: time,
      updatedAt: time,
    );
    _changed();
    return id;
  }

  CollaborationRequest _pending(String requestId) {
    final request = _requests[requestId];
    if (request == null) {
      throw const DataException(
        'This item no longer exists.',
        code: 'not-found',
      );
    }
    if (!request.isPending) {
      throw const DataException(
        'This request has already been answered or withdrawn.',
        code: 'failed-precondition',
      );
    }
    return request;
  }

  @override
  Future<void> acceptRequest(String requestId) async {
    if (writeError != null) throw writeError!;
    final request = _pending(requestId);
    final collaboration = _collaborations[request.collaborationId];
    if (collaboration == null) {
      throw const DataException(
        'This item no longer exists.',
        code: 'not-found',
      );
    }
    if (collaboration.isFull) {
      throw DataException(
        CollaborationJoinBlock.full.message,
        code: 'failed-precondition',
      );
    }
    final time = _tick();
    _requests[requestId] = request.copyWith(
      status: CollaborationRequestStatus.accepted,
      updatedAt: time,
    );
    _collaborations[collaboration.id] = collaboration.copyWith(
      collaboratorIds: [...collaboration.collaboratorIds, request.requesterId],
      updatedAt: time,
    );
    _changed();
  }

  @override
  Future<void> declineRequest(String requestId) async {
    if (writeError != null) throw writeError!;
    final request = _pending(requestId);
    _requests[requestId] = request.copyWith(
      status: CollaborationRequestStatus.declined,
      updatedAt: _tick(),
    );
    _changed();
  }

  @override
  Future<void> withdrawRequest(String requestId) async {
    if (writeError != null) throw writeError!;
    _pending(requestId);
    _requests.remove(requestId);
    _changed();
  }
}

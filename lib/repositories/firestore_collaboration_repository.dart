import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/collaboration.dart';
import '../models/collaboration_request.dart';
import 'collaboration_repository.dart';
import 'data_exception.dart';
import 'firestore_support.dart';

/// [CollaborationRepository] backed by the Cloud Firestore `collaborations`
/// and `collaborationRequests` collections.
class FirestoreCollaborationRepository implements CollaborationRepository {
  FirestoreCollaborationRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const collectionPath = 'collaborations';
  static const requestsPath = 'collaborationRequests';

  // A batched write holds at most 500 operations.
  static const _batchLimit = 500;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collaborations =>
      _firestore.collection(collectionPath);

  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection(requestsPath);

  List<Collaboration> _parseCollaborations(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => parseDocuments(collectionPath, [
    for (final doc in snapshot.docs) (doc.id, doc.data()),
  ], Collaboration.fromMap);

  List<CollaborationRequest> _parseRequests(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => parseDocuments(requestsPath, [
    for (final doc in snapshot.docs) (doc.id, doc.data()),
  ], CollaborationRequest.fromMap);

  static DataException _notFound() =>
      DataException(dataErrorMessage('not-found'), code: 'not-found');

  static DataException _precondition(String message) =>
      DataException(message, code: 'failed-precondition');

  static const _alreadyAnswered =
      'This request has already been answered or withdrawn.';

  // Collaborations

  @override
  Stream<List<Collaboration>> watchCollaborations() => guardFirestoreStream(
    _collaborations
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(_parseCollaborations),
  );

  @override
  Future<Collaboration?> getCollaboration(String id) => guardFirestore(
    () async => parseDocument(
      await _collaborations.doc(id).get(),
      Collaboration.fromMap,
    ),
  );

  @override
  Future<String> createCollaboration(Collaboration collaboration) async {
    if (collaboration.ownerId.isEmpty) {
      throw ArgumentError.value(
        collaboration.ownerId,
        'collaboration.ownerId',
        'must be the signed-in student UID',
      );
    }
    final doc = _collaborations.doc();
    await guardFirestore(
      () => doc.set({
        ...collaboration.toMap(),
        // A new post always starts open and without collaborators.
        'status': CollaborationStatus.open.name,
        'collaboratorIds': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
    return doc.id;
  }

  @override
  Future<void> updateCollaboration(Collaboration collaboration) {
    if (collaboration.id.isEmpty) {
      throw ArgumentError.value(
        collaboration.id,
        'collaboration.id',
        'must not be empty',
      );
    }
    // Collaborators only change through acceptRequest, and the owner and
    // creation time never change.
    final data = collaboration.toMap()
      ..remove('ownerId')
      ..remove('ownerName')
      ..remove('collaboratorIds')
      ..remove('createdAt')
      ..['updatedAt'] = FieldValue.serverTimestamp();
    return guardFirestore(
      () => _collaborations.doc(collaboration.id).update(data),
    );
  }

  @override
  Future<void> deleteCollaboration(Collaboration collaboration) =>
      guardFirestore(() async {
        // The ownerId filter lets the security rules allow this query.
        final requests = await _requests
            .where('collaborationId', isEqualTo: collaboration.id)
            .where('ownerId', isEqualTo: collaboration.ownerId)
            .get();

        // The rules let the owner delete requests once the collaboration is
        // gone, so it is deleted in the first batch.
        var batch = _firestore.batch()
          ..delete(_collaborations.doc(collaboration.id));
        var operations = 1;
        for (final doc in requests.docs) {
          if (operations == _batchLimit) {
            await batch.commit();
            batch = _firestore.batch();
            operations = 0;
          }
          batch.delete(doc.reference);
          operations++;
        }
        await batch.commit();
      });

  // Requests

  @override
  Stream<List<CollaborationRequest>> watchIncomingRequests(String ownerId) =>
      guardFirestoreStream(
        // Uses the (ownerId, createdAt) index in firestore.indexes.json.
        _requests
            .where('ownerId', isEqualTo: ownerId)
            .orderBy('createdAt', descending: true)
            .snapshots()
            .map(_parseRequests),
      );

  @override
  Stream<List<CollaborationRequest>> watchSentRequests(String requesterId) =>
      guardFirestoreStream(
        // Uses the (requesterId, createdAt) index in firestore.indexes.json.
        _requests
            .where('requesterId', isEqualTo: requesterId)
            .orderBy('createdAt', descending: true)
            .snapshots()
            .map(_parseRequests),
      );

  @override
  Future<String> sendRequest(CollaborationRequest request) async {
    final requesterId = request.requesterId;
    if (requesterId.isEmpty) {
      throw ArgumentError.value(
        requesterId,
        'request.requesterId',
        'must be the signed-in student UID',
      );
    }
    final requestRef = _requests.doc(
      CollaborationRequest.idFor(request.collaborationId, requesterId),
    );
    final collaborationRef = _collaborations.doc(request.collaborationId);

    await guardFirestore(
      () => _firestore.runTransaction((transaction) async {
        final existing = await transaction.get(requestRef);
        if (existing.exists) {
          throw const DataException(
            'You have already sent a request for this project.',
            code: 'already-exists',
          );
        }
        final collaboration = parseDocument(
          await transaction.get(collaborationRef),
          Collaboration.fromMap,
        );
        if (collaboration == null) throw _notFound();
        final block = collaboration.joinBlockFor(requesterId);
        if (block != null) throw _precondition(block.message);

        transaction.set(requestRef, {
          ...request.toMap(),
          'collaborationTitle': collaboration.title,
          'ownerId': collaboration.ownerId,
          'status': CollaborationRequestStatus.pending.name,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }),
    );
    return requestRef.id;
  }

  /// Reads the request at [requestRef] inside [transaction] and checks that
  /// it is still pending.
  Future<CollaborationRequest> _pendingRequest(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> requestRef,
  ) async {
    final request = parseDocument(
      await transaction.get(requestRef),
      CollaborationRequest.fromMap,
    );
    if (request == null) throw _notFound();
    if (!request.isPending) throw _precondition(_alreadyAnswered);
    return request;
  }

  @override
  Future<void> acceptRequest(String requestId) {
    final requestRef = _requests.doc(requestId);
    return guardFirestore(
      () => _firestore.runTransaction((transaction) async {
        final request = await _pendingRequest(transaction, requestRef);
        final collaborationRef = _collaborations.doc(request.collaborationId);
        final collaboration = parseDocument(
          await transaction.get(collaborationRef),
          Collaboration.fromMap,
        );
        if (collaboration == null) throw _notFound();
        if (collaboration.isFull) {
          throw _precondition(CollaborationJoinBlock.full.message);
        }

        // The rules accept the new collaborator only together with the
        // accepted request, so both writes go in this transaction.
        transaction
          ..update(requestRef, {
            'status': CollaborationRequestStatus.accepted.name,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          ..update(collaborationRef, {
            'collaboratorIds': FieldValue.arrayUnion([request.requesterId]),
            'updatedAt': FieldValue.serverTimestamp(),
          });
      }),
    );
  }

  @override
  Future<void> declineRequest(String requestId) {
    final requestRef = _requests.doc(requestId);
    return guardFirestore(
      () => _firestore.runTransaction((transaction) async {
        await _pendingRequest(transaction, requestRef);
        transaction.update(requestRef, {
          'status': CollaborationRequestStatus.declined.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }),
    );
  }

  @override
  Future<void> withdrawRequest(String requestId) {
    final requestRef = _requests.doc(requestId);
    return guardFirestore(
      () => _firestore.runTransaction((transaction) async {
        await _pendingRequest(transaction, requestRef);
        transaction.delete(requestRef);
      }),
    );
  }
}

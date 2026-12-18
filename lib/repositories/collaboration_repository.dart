import '../models/collaboration.dart';
import '../models/collaboration_request.dart';

/// Reads and writes Project Collaboration posts and the requests to join
/// them.
///
/// Both live in one repository because accepting a request changes the
/// request and the collaboration in a single transaction.
///
/// The app uses [FirestoreCollaborationRepository]; tests can pass an
/// in-memory fake. Failures are reported as [DataException]s. Screens use
/// [CollaborationProvider] and [CollaborationRequestProvider] instead of
/// calling this directly.
abstract class CollaborationRepository {
  // Collaborations

  /// Every collaboration, open and closed, newest first. Emits again whenever
  /// one is added, changed or deleted.
  Stream<List<Collaboration>> watchCollaborations();

  /// The collaboration with [id], or null if it doesn't exist.
  Future<Collaboration?> getCollaboration(String id);

  /// Saves a new, open collaboration without collaborators and returns its
  /// Firestore-generated ID.
  ///
  /// [Collaboration.id], [Collaboration.status] and
  /// [Collaboration.collaboratorIds] are ignored and the server sets both
  /// timestamps. [Collaboration.ownerId] must be the signed-in student's UID
  /// and [Collaboration.ownerName] their profile name.
  Future<String> createCollaboration(Collaboration collaboration);

  /// Saves the owner's changes to the title, description, skills,
  /// [Collaboration.maxCollaborators] and [Collaboration.status]. The owner,
  /// collaborators and creation time are never changed here.
  Future<void> updateCollaboration(Collaboration collaboration);

  /// Deletes [collaboration] and every request sent to it.
  Future<void> deleteCollaboration(Collaboration collaboration);

  // Requests

  /// Requests sent to collaborations owned by [ownerId], newest first.
  Stream<List<CollaborationRequest>> watchIncomingRequests(String ownerId);

  /// Requests sent by [requesterId], newest first.
  Stream<List<CollaborationRequest>> watchSentRequests(String requesterId);

  /// Sends a pending request to join [CollaborationRequest.collaborationId]
  /// and returns its ID ([CollaborationRequest.idFor]).
  ///
  /// Only [CollaborationRequest.collaborationId],
  /// [CollaborationRequest.requesterId], [CollaborationRequest.requesterName]
  /// and [CollaborationRequest.message] are used; the owner and title are
  /// copied from the collaboration.
  ///
  /// Throws a [DataException] with code `already-exists` when the student
  /// already sent a request, `not-found` when the collaboration is gone, and
  /// `failed-precondition` (with a [CollaborationJoinBlock] message) when
  /// the student can't join.
  Future<String> sendRequest(CollaborationRequest request);

  /// Accepts the pending request with [requestId] and adds the requester to
  /// the collaboration's collaborators, in one transaction.
  ///
  /// Throws a [DataException] with code `failed-precondition` when the
  /// request was already answered or the collaboration is full.
  Future<void> acceptRequest(String requestId);

  /// Declines the pending request with [requestId].
  Future<void> declineRequest(String requestId);

  /// Deletes the requester's own pending request with [requestId], so they
  /// can send a new one later.
  Future<void> withdrawRequest(String requestId);
}

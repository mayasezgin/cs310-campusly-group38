import 'model_fields.dart';

/// Where a collaboration request stands. Stored by [Enum.name].
enum CollaborationRequestStatus { pending, accepted, declined }

/// A student's request to join a [Collaboration], stored in the
/// `collaborationRequests` collection.
///
/// The document ID is [idFor] (`<collaborationId>_<requesterId>`), so a
/// student can send only one request per collaboration. Only the requester
/// and the collaboration's owner can read it. The owner accepts or declines a
/// pending request; the requester can withdraw (delete) it while it is
/// pending (see firestore.rules).
class CollaborationRequest {
  const CollaborationRequest({
    required this.id,
    required this.collaborationId,
    required this.collaborationTitle,
    required this.ownerId,
    required this.requesterId,
    required this.requesterName,
    this.message = '',
    this.status = CollaborationRequestStatus.pending,
    this.createdAt,
    this.updatedAt,
  });

  /// Limit shared with firestore.rules. The message is optional.
  static const messageMaxLength = 500;

  /// The document ID of [requesterId]'s request for [collaborationId].
  static String idFor(String collaborationId, String requesterId) =>
      '${collaborationId}_$requesterId';

  /// Reads a request from a Firestore document.
  ///
  /// Throws a [FormatException] naming the field when a required field is
  /// missing or has the wrong type.
  factory CollaborationRequest.fromMap(String id, Map<String, dynamic> map) =>
      CollaborationRequest(
        id: id,
        collaborationId: readText(map, 'collaborationId'),
        collaborationTitle: readText(map, 'collaborationTitle'),
        ownerId: readText(map, 'ownerId'),
        requesterId: readText(map, 'requesterId'),
        requesterName: readText(map, 'requesterName'),
        message: readText(map, 'message', allowEmpty: true),
        status: readEnum(map, 'status', CollaborationRequestStatus.values),
        createdAt: readOptionalDate(map, 'createdAt'),
        updatedAt: readOptionalDate(map, 'updatedAt'),
      );

  final String id;
  final String collaborationId;

  /// The collaboration's title when the request was sent, for request lists.
  final String collaborationTitle;

  /// Firebase UID of the collaboration's owner, who answers the request.
  final String ownerId;

  /// Firebase UID of the student who sent the request.
  final String requesterId;

  /// The requester's name from their profile.
  final String requesterName;

  /// An optional note to the owner, such as relevant experience.
  final String message;

  final CollaborationRequestStatus status;

  /// Set by the server. [updatedAt] changes when the owner answers.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isPending => status == CollaborationRequestStatus.pending;
  bool get isAccepted => status == CollaborationRequestStatus.accepted;
  bool get isDeclined => status == CollaborationRequestStatus.declined;

  /// The request as Firestore fields. The [id] is the document ID, so it is
  /// not included.
  Map<String, dynamic> toMap() => {
    'collaborationId': collaborationId,
    'collaborationTitle': collaborationTitle,
    'ownerId': ownerId,
    'requesterId': requesterId,
    'requesterName': requesterName,
    'message': message,
    'status': status.name,
    'createdAt': timestampOrNull(createdAt),
    'updatedAt': timestampOrNull(updatedAt),
  };

  CollaborationRequest copyWith({
    String? id,
    String? collaborationId,
    String? collaborationTitle,
    String? ownerId,
    String? requesterId,
    String? requesterName,
    String? message,
    CollaborationRequestStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CollaborationRequest(
    id: id ?? this.id,
    collaborationId: collaborationId ?? this.collaborationId,
    collaborationTitle: collaborationTitle ?? this.collaborationTitle,
    ownerId: ownerId ?? this.ownerId,
    requesterId: requesterId ?? this.requesterId,
    requesterName: requesterName ?? this.requesterName,
    message: message ?? this.message,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// A readable message when the request breaks the limits in
  /// firestore.rules, or null when it can be sent.
  String? validate() => message.length > messageMaxLength
      ? 'Message must be at most $messageMaxLength characters.'
      : null;
}

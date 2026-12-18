import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/collaboration_request.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';

/// A collaboration document as FirestoreCollaborationRepository stores it.
Map<String, dynamic> validCollaborationMap() => {
  'title': 'Study Buddy Matcher',
  'description': 'Looking for teammates to build a study partner app.',
  'skills': ['Flutter', 'UI design'],
  'maxCollaborators': 2,
  'collaboratorIds': ['student-c'],
  'status': 'open',
  'ownerId': 'student-a',
  'ownerName': 'Ada Yilmaz',
  'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 1, 10)),
  'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 12, 1, 10)),
};

/// A request document as FirestoreCollaborationRepository stores it.
Map<String, dynamic> validRequestMap() => {
  'collaborationId': 'collab-1',
  'collaborationTitle': 'Study Buddy Matcher',
  'ownerId': 'student-a',
  'requesterId': 'student-b',
  'requesterName': 'Berk Demir',
  'message': 'I have built two Flutter apps.',
  'status': 'pending',
  'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 2, 10)),
  'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 12, 2, 10)),
};

Collaboration validCollaboration() =>
    Collaboration.fromMap('collab-1', validCollaborationMap());

Matcher throwsFormatErrorAbout(String field) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(field)),
);

void main() {
  group('Collaboration.fromMap', () {
    test('reads every field', () {
      final c = validCollaboration();

      expect(c.id, 'collab-1');
      expect(c.title, 'Study Buddy Matcher');
      expect(c.skills, ['Flutter', 'UI design']);
      expect(c.maxCollaborators, 2);
      expect(c.collaboratorIds, ['student-c']);
      expect(c.status, CollaborationStatus.open);
      expect(c.ownerId, 'student-a');
      expect(c.ownerName, 'Ada Yilmaz');
      expect(c.createdAt, DateTime.utc(2026, 12, 1, 10).toLocal());
    });

    test('names the field of a malformed document', () {
      Collaboration read(Map<String, dynamic> map) =>
          Collaboration.fromMap('bad', map);

      expect(
        () => read(validCollaborationMap()..['status'] = 'archived'),
        throwsFormatErrorAbout('status'),
      );
      expect(
        () => read(validCollaborationMap()..['maxCollaborators'] = '2'),
        throwsFormatErrorAbout('maxCollaborators'),
      );
      expect(
        () => read(validCollaborationMap()..remove('collaboratorIds')),
        throwsFormatErrorAbout('collaboratorIds'),
      );
      expect(
        () => read(validCollaborationMap()..['skills'] = [true]),
        throwsFormatErrorAbout('skills'),
      );
      expect(
        () => read(validCollaborationMap()..['ownerName'] = ''),
        throwsFormatErrorAbout('ownerName'),
      );
    });

    test('round-trips through toMap', () {
      final c = validCollaboration();
      expect(Collaboration.fromMap(c.id, c.toMap()).toMap(), c.toMap());
    });
  });

  group('Collaboration state', () {
    test('counts open spots', () {
      final c = validCollaboration();
      expect(c.isOpen, isTrue);
      expect(c.isFull, isFalse);
      expect(c.spotsLeft, 1);

      final full = c.copyWith(collaboratorIds: ['student-c', 'student-d']);
      expect(full.isFull, isTrue);
      expect(full.spotsLeft, 0);
    });

    test('joinBlockFor explains why a student cannot join', () {
      final c = validCollaboration();

      expect(c.joinBlockFor('student-b'), isNull);
      expect(c.joinBlockFor('student-a'), CollaborationJoinBlock.ownProject);
      expect(
        c.joinBlockFor('student-c'),
        CollaborationJoinBlock.alreadyCollaborator,
      );
      expect(
        c
            .copyWith(status: CollaborationStatus.closed)
            .joinBlockFor('student-b'),
        CollaborationJoinBlock.closed,
      );
      expect(
        c.copyWith(maxCollaborators: 1).joinBlockFor('student-b'),
        CollaborationJoinBlock.full,
      );
      expect(
        CollaborationJoinBlock.full.message,
        'This project has no open spots left.',
      );
    });

    test('ownership and membership checks', () {
      final c = validCollaboration();
      expect(c.isOwnedBy('student-a'), isTrue);
      expect(c.isOwnedBy(null), isFalse);
      expect(c.hasCollaborator('student-c'), isTrue);
      expect(c.hasCollaborator('student-b'), isFalse);
    });
  });

  group('Collaboration input', () {
    test('normalized trims text and cleans skills', () {
      final c = validCollaboration()
          .copyWith(
            title: ' Study Buddy ',
            skills: [' Flutter', 'flutter ', '', 'Figma'],
          )
          .normalized();

      expect(c.title, 'Study Buddy');
      expect(c.skills, ['Flutter', 'Figma']);
    });

    test('validate reports the limits shared with the security rules', () {
      String? problem(Collaboration Function(Collaboration) change) =>
          change(validCollaboration()).normalized().validate();

      expect(problem((c) => c), isNull);
      expect(problem((c) => c.copyWith(title: '')), 'Title is required.');
      expect(
        problem((c) => c.copyWith(maxCollaborators: 0)),
        'Choose between 1 and 10 collaborators.',
      );
      expect(
        problem((c) => c.copyWith(maxCollaborators: 11)),
        'Choose between 1 and 10 collaborators.',
      );
      expect(
        problem(
          (c) => c.copyWith(
            maxCollaborators: 1,
            collaboratorIds: ['student-c', 'student-d'],
          ),
        ),
        'This project already has 2 collaborators.',
      );
      expect(
        problem(
          (c) => c.copyWith(skills: [for (var i = 0; i < 11; i++) 'Skill $i']),
        ),
        'Add at most 10 skills.',
      );
    });
  });

  group('CollaborationRequest', () {
    test('idFor joins the collaboration and requester IDs', () {
      expect(
        CollaborationRequest.idFor('collab-1', 'student-b'),
        'collab-1_student-b',
      );
    });

    test('fromMap reads every field', () {
      final r = CollaborationRequest.fromMap(
        'collab-1_student-b',
        validRequestMap(),
      );

      expect(r.collaborationId, 'collab-1');
      expect(r.collaborationTitle, 'Study Buddy Matcher');
      expect(r.ownerId, 'student-a');
      expect(r.requesterId, 'student-b');
      expect(r.requesterName, 'Berk Demir');
      expect(r.message, 'I have built two Flutter apps.');
      expect(r.status, CollaborationRequestStatus.pending);
      expect(r.isPending, isTrue);
      expect(r.isAccepted, isFalse);
    });

    test('allows an empty message but not a missing one', () {
      final empty = CollaborationRequest.fromMap(
        'id',
        validRequestMap()..['message'] = '',
      );
      expect(empty.message, '');

      expect(
        () => CollaborationRequest.fromMap(
          'id',
          validRequestMap()..remove('message'),
        ),
        throwsFormatErrorAbout('message'),
      );
    });

    test('rejects an unknown status', () {
      expect(
        () => CollaborationRequest.fromMap(
          'id',
          validRequestMap()..['status'] = 'maybe',
        ),
        throwsFormatErrorAbout('status'),
      );
    });

    test('round-trips through toMap', () {
      final r = CollaborationRequest.fromMap('id', validRequestMap());
      expect(CollaborationRequest.fromMap('id', r.toMap()).toMap(), r.toMap());
    });

    test('validate limits the message length', () {
      final r = CollaborationRequest.fromMap('id', validRequestMap());
      expect(r.validate(), isNull);
      expect(
        r.copyWith(message: 'x' * 501).validate(),
        'Message must be at most 500 characters.',
      );
    });
  });
}

import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/collaboration.dart';
import 'package:campusly/models/collaboration_request.dart';
import 'package:campusly/models/showcase.dart';
import 'package:campusly/models/user_profile.dart';

// Accounts and posts shared by the Community tests.

const studentAda = ClubAccount(
  uid: 'student-a',
  email: 'ada@university.edu',
  clubName: 'Ada Yilmaz',
  emailVerified: true,
  role: UserRole.student,
);

const studentBerk = ClubAccount(
  uid: 'student-b',
  email: 'berk@university.edu',
  clubName: 'Berk Demir',
  emailVerified: true,
  role: UserRole.student,
);

const studentCem = ClubAccount(
  uid: 'student-c',
  email: 'cem@university.edu',
  clubName: 'Cem Kaya',
  emailVerified: true,
  role: UserRole.student,
);

const unverifiedStudent = ClubAccount(
  uid: 'student-u',
  email: 'umut@university.edu',
  clubName: 'Umut Arslan',
  emailVerified: false,
  role: UserRole.student,
);

const roboticsClub = ClubAccount(
  uid: 'club-e',
  email: 'robotics@university.edu',
  clubName: 'Robotics Club',
  emailVerified: true,
  role: UserRole.club,
);

/// A club that signed up before profiles existed and hasn't chosen a role.
const legacyClub = ClubAccount(
  uid: 'club-legacy',
  email: 'chess@university.edu',
  clubName: 'Chess Club',
  emailVerified: true,
  role: null,
);

final day = DateTime(2026, 12, 1, 10);

Showcase showcase(
  String id, {
  ClubAccount author = studentAda,
  int daysAgo = 0,
  List<String> tags = const ['Flutter'],
}) => Showcase(
  id: id,
  title: 'Showcase $id',
  description: 'A project by ${author.name}.',
  tags: tags,
  authorId: author.uid,
  authorName: author.name,
  createdAt: day.subtract(Duration(days: daysAgo)),
  updatedAt: day.subtract(Duration(days: daysAgo)),
);

Collaboration collaboration(
  String id, {
  ClubAccount owner = studentAda,
  int daysAgo = 0,
  int maxCollaborators = 2,
  List<String> collaboratorIds = const [],
  CollaborationStatus status = CollaborationStatus.open,
}) => Collaboration(
  id: id,
  title: 'Project $id',
  description: 'Looking for teammates.',
  skills: const ['Flutter'],
  maxCollaborators: maxCollaborators,
  collaboratorIds: collaboratorIds,
  status: status,
  ownerId: owner.uid,
  ownerName: owner.name,
  createdAt: day.subtract(Duration(days: daysAgo)),
  updatedAt: day.subtract(Duration(days: daysAgo)),
);

CollaborationRequest collaborationRequest(
  Collaboration collaboration,
  ClubAccount requester, {
  CollaborationRequestStatus status = CollaborationRequestStatus.pending,
  int daysAgo = 0,
}) => CollaborationRequest(
  id: CollaborationRequest.idFor(collaboration.id, requester.uid),
  collaborationId: collaboration.id,
  collaborationTitle: collaboration.title,
  ownerId: collaboration.ownerId,
  requesterId: requester.uid,
  requesterName: requester.name,
  message: 'I would like to join.',
  status: status,
  createdAt: day.subtract(Duration(days: daysAgo)),
  updatedAt: day.subtract(Duration(days: daysAgo)),
);

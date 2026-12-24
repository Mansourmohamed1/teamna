import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/datasources/workspace_management_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_invitation_screen.dart';

class _FakeAuth extends Fake implements FirebaseAuth {
  _FakeAuth(this._user);
  final User? _user;
  @override
  User? get currentUser => _user;
}

class _FakeUser extends Fake implements User {
  _FakeUser(this.uid);
  @override
  final String uid;
}

class _FakeDataSource extends Fake implements WorkspaceManagementRemoteDataSource {
  int acceptCalls = 0;
  String? lastProjectId;
  String? lastInviteId;
  Object? acceptError;

  @override
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) async {
    acceptCalls++;
    lastProjectId = projectId;
    lastInviteId = inviteId;
    if (acceptError != null) throw acceptError!;
  }
}

class _TrackingFirestore extends Fake implements FirebaseFirestore {
  _TrackingFirestore({
    required this.projectData,
    required this.inviteData,
    this.roles = const [],
    this.users = const {},
  });

  final Map<String, dynamic>? projectData;
  final Map<String, dynamic>? inviteData;
  final List<Map<String, dynamic>> roles;
  final Map<String, Map<String, dynamic>> users;
  final List<String> accessedCollections = [];

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    accessedCollections.add(path);
    return _FakeCollection(this, path);
  }
}

// ignore: subtype_of_sealed_class
class _FakeCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollection(this.db, this.path);
  final _TrackingFirestore db;
  final String path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _FakeDocRef(db, '$path/${id ?? ''}');

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    if (path.endsWith('/requiredRoles')) {
      return _FakeQuerySnapshot(db.roles);
    }
    return _FakeQuerySnapshot(const []);
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocRef extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocRef(this.db, this.path);
  final _TrackingFirestore db;
  @override
  final String path;

  @override
  CollectionReference<Map<String, dynamic>> collection(String sub) {
    db.accessedCollections.add('$path/$sub');
    return _FakeCollection(db, '$path/$sub');
  }

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    if (path.startsWith('projects/') && !path.contains('/invitations/')) {
      final id = path.split('/').last;
      return _FakeDocSnapshot(id, db.projectData);
    }
    if (path.contains('/invitations/')) {
      final id = path.split('/').last;
      return _FakeDocSnapshot(id, db.inviteData);
    }
    if (path.startsWith('users/')) {
      final id = path.split('/').last;
      return _FakeDocSnapshot(id, db.users[id]);
    }
    return _FakeDocSnapshot('', null);
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocSnapshot(this.id, this._data);
  @override
  final String id;
  final Map<String, dynamic>? _data;

  @override
  bool get exists => _data != null;
  @override
  Map<String, dynamic>? data() => _data;
}

// ignore: subtype_of_sealed_class
class _FakeQueryDocSnapshot extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _FakeQueryDocSnapshot(this.id, this._data);
  @override
  final String id;
  final Map<String, dynamic> _data;
  @override
  Map<String, dynamic> data() => _data;
}

class _FakeQuerySnapshot extends Fake
    implements QuerySnapshot<Map<String, dynamic>> {
  _FakeQuerySnapshot(List<Map<String, dynamic>> raw)
    : _docs = raw
          .map((d) => _FakeQueryDocSnapshot(d['id'] as String, d))
          .toList();
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _docs;
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => _docs;
}

Map<String, dynamic> _project({String status = 'published'}) => {
  'projectName': 'Smart Campus Navigator',
  'problemStatement': 'Indoor maps for university buildings.',
  'domainId': 'edtech',
  'status': status,
  'recruitmentStatus': 'open',
  'acceptingApplications': true,
  'allowFriendInvites': true,
  'createdByUserId': 'leader_1',
  'activeMembers': 3,
  'totalOpenSeats': 2,
  'techStack': ['Flutter', 'Firebase'],
  'commitment': {'weeklyHours': 8, 'durationWeeks': 10, 'term': 'learning'},
};

void main() {
  Widget wrap(Widget child) => ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(theme: AppTheme.light, home: child),
  );

  testWidgets('signed-out visitor sees sign-in preview prompt', (tester) async {
    final db = _TrackingFirestore(projectData: _project(), inviteData: {});
    await tester.pumpWidget(
      wrap(
        ProjectInvitationScreen(
          projectId: 'proj_1',
          inviteId: 'inv_1',
          firestore: db,
          auth: _FakeAuth(null),
          dataSource: _FakeDataSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sign In to Preview Invitation'), findsOneWidget);
    expect(db.accessedCollections, isEmpty);
  });

  testWidgets(
    'role-specific invitation renders public project view without reading private collections',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = _TrackingFirestore(
        projectData: _project(),
        inviteData: {
          'projectId': 'proj_1',
          'invitationType': 'roleSpecific',
          'roleId': 'role_flutter',
          'roleTitle': 'Flutter Developer',
          'createdBy': 'leader_1',
          'status': 'pending',
          'maxUses': 2,
          'usedCount': 0,
          'expiresAt': Timestamp.fromDate(
            DateTime.now().toUtc().add(const Duration(days: 5)),
          ),
        },
        roles: [
          {
            'id': 'role_flutter',
            'title': 'Flutter Developer',
            'subtitle': 'Build mobile UI',
            'totalSeats': 2,
            'filledSeats': 0,
            'skills': ['Flutter'],
          },
        ],
        users: {
          'leader_1': {
            'fullName': 'Sara Mostafa',
            'roleAndCity': 'Product Lead · Cairo',
            'isVerified': true,
          },
        },
      );
      final ds = _FakeDataSource();
      await tester.pumpWidget(
        wrap(
          ProjectInvitationScreen(
            projectId: 'proj_1',
            inviteId: 'inv_1',
            firestore: db,
            auth: _FakeAuth(_FakeUser('invitee_1')),
            dataSource: ds,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Role Invitation'), findsOneWidget);
      expect(find.text('Smart Campus Navigator'), findsOneWidget);
      expect(find.text('Invited by Sara Mostafa'), findsOneWidget);
      expect(find.text('Accept Invitation · Flutter Developer'), findsOneWidget);

      // Verify strict public-only reads (no private workspace subcollections).
      for (final path in db.accessedCollections) {
        expect(path, isNot(contains('/members')));
        expect(path, isNot(contains('/tasks')));
        expect(path, isNot(contains('/handoffs')));
        expect(path, isNot(contains('/meetings')));
        expect(path, isNot(contains('/messages')));
        expect(path, isNot(contains('applications')));
      }

      await tester.tap(find.text('Accept Invitation · Flutter Developer'));
      await tester.pumpAndSettle();
      expect(ds.acceptCalls, 1);
      expect(ds.lastProjectId, 'proj_1');
      expect(ds.lastInviteId, 'inv_1');
      expect(find.text('Invitation Accepted'), findsOneWidget);
      expect(find.text('Open Workspace'), findsOneWidget);
    },
  );

  testWidgets('expired invitation shows warning state and public fallback CTA', (
    tester,
  ) async {
    final db = _TrackingFirestore(
      projectData: _project(),
      inviteData: {
        'projectId': 'proj_1',
        'invitationType': 'general',
        'roleTitle': 'Member',
        'createdBy': 'leader_1',
        'status': 'pending',
        'maxUses': 1,
        'usedCount': 0,
        'expiresAt': Timestamp.fromDate(
          DateTime.now().toUtc().subtract(const Duration(days: 1)),
        ),
      },
    );
    await tester.pumpWidget(
      wrap(
        ProjectInvitationScreen(
          projectId: 'proj_1',
          inviteId: 'inv_expired',
          firestore: db,
          auth: _FakeAuth(_FakeUser('invitee_1')),
          dataSource: _FakeDataSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Invitation Expired'), findsOneWidget);
    expect(find.text('View Project & Apply'), findsOneWidget);
  });

  testWidgets('revoked invitation shows revoked state', (tester) async {
    final db = _TrackingFirestore(
      projectData: _project(),
      inviteData: {
        'projectId': 'proj_1',
        'invitationType': 'general',
        'roleTitle': 'Member',
        'createdBy': 'leader_1',
        'status': 'revoked',
      },
    );
    await tester.pumpWidget(
      wrap(
        ProjectInvitationScreen(
          projectId: 'proj_1',
          inviteId: 'inv_revoked',
          firestore: db,
          auth: _FakeAuth(_FakeUser('invitee_1')),
          dataSource: _FakeDataSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Invitation Revoked'), findsOneWidget);
  });
}

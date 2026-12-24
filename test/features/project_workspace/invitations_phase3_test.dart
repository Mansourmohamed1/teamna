import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/project_invitation_model.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';

class _FakeInviteRepo implements WorkspaceManagementRepository {
  String? lastInviteType;
  String? lastRoleId;
  int? lastMaxUses;
  String? lastIdempotencyKey;
  String? revokedInviteId;

  @override
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
    required String idempotencyKey,
  }) async {
    lastInviteType = invitationType;
    lastRoleId = roleId;
    lastMaxUses = maxUses;
    lastIdempotencyKey = idempotencyKey;
    return 'https://t2mna.app/invite?projectId=$projectId&inviteId=secureToken123';
  }

  @override
  Future<void> revokeProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) async {
    revokedInviteId = inviteId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('ProjectInvitationModel handles general, roleSpecific, expired, revoked, and exhausted states', () {
    final now = DateTime.utc(2026, 6, 15, 12, 0);
    final future = Timestamp.fromDate(now.add(const Duration(days: 3)));
    final past = Timestamp.fromDate(now.subtract(const Duration(hours: 1)));

    final generalMulti = ProjectInvitationModel.fromMap('inv_1', {
      'projectId': 'p1',
      'invitationType': 'general',
      'createdBy': 'leader_1',
      'status': 'pending',
      'maxUses': 5,
      'usedCount': 2,
      'expiresAt': future,
    });
    expect(generalMulti.invitationType, ProjectInvitationType.general);
    expect(generalMulti.remainingUses, 3);
    expect(
      generalMulti.effectiveStatusAt(now),
      EffectiveInvitationStatus.active,
    );

    final exhausted = ProjectInvitationModel.fromMap('inv_2', {
      'projectId': 'p1',
      'invitationType': 'general',
      'createdBy': 'leader_1',
      'status': 'pending',
      'maxUses': 2,
      'usedCount': 2,
      'expiresAt': future,
    });
    expect(
      exhausted.effectiveStatusAt(now),
      EffectiveInvitationStatus.exhausted,
    );

    final expired = ProjectInvitationModel.fromMap('inv_3', {
      'projectId': 'p1',
      'invitationType': 'roleSpecific',
      'roleId': 'role_flutter_dev',
      'roleTitle': 'Flutter Developer',
      'createdBy': 'leader_1',
      'status': 'pending',
      'maxUses': 1,
      'usedCount': 0,
      'expiresAt': past,
    });
    expect(expired.invitationType, ProjectInvitationType.roleSpecific);
    expect(expired.roleId, 'role_flutter_dev');
    expect(expired.effectiveStatusAt(now), EffectiveInvitationStatus.expired);

    final revoked = ProjectInvitationModel.fromMap('inv_4', {
      'projectId': 'p1',
      'createdBy': 'leader_1',
      'status': 'revoked',
    });
    expect(revoked.effectiveStatusAt(now), EffectiveInvitationStatus.revoked);
  });

  test('WorkspaceManagementCubit creates general/roleSpecific invitations and revokes them', () async {
    final repo = _FakeInviteRepo();
    final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));

    final link = await cubit.createProjectInvitation(
      projectId: 'p1',
      actorId: 'leader_1',
      invitationType: 'roleSpecific',
      roleId: 'role_flutter_dev',
      roleTitle: 'Flutter Developer',
      maxUses: 1,
      idempotencyKey: 'request_key_12345678',
    );
    expect(link, contains('inviteId='));
    expect(repo.lastInviteType, 'roleSpecific');
    expect(repo.lastRoleId, 'role_flutter_dev');
    expect(repo.lastMaxUses, 1);
    expect(repo.lastIdempotencyKey, 'request_key_12345678');

    await cubit.revokeProjectInvitation(
      projectId: 'p1',
      inviteId: 'secureToken123',
      actorId: 'leader_1',
    );
    expect(repo.revokedInviteId, 'secureToken123');
    expect(cubit.state.successMessage, 'Invitation revoked.');
    await cubit.close();
  });
}

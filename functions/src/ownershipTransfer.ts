import * as crypto from 'crypto';
import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';

export type TransferOwnershipInput = {
  projectId: string;
  actorUid: string;
  targetUid: string;
  idempotencyKey: string;
};

function stableId(value: string): string {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function activeMember(data: Record<string, unknown> | undefined): boolean {
  const status = String(data?.status ?? '').toLowerCase();
  return data != null && data.isActive !== false &&
    !['removed', 'left', 'inactive'].includes(status);
}

export async function transferProjectOwnership(
  db: Firestore,
  input: TransferOwnershipInput,
) {
  const projectId = input.projectId.trim();
  const actorUid = input.actorUid.trim();
  const targetUid = input.targetUid.trim();
  const idempotencyKey = input.idempotencyKey.trim();
  if (!projectId || !actorUid || !targetUid ||
      idempotencyKey.length < 16 || idempotencyKey.length > 128) {
    throw new HttpsError('invalid-argument', 'INVALID_TRANSFER_REQUEST');
  }
  if (actorUid === targetUid) {
    throw new HttpsError('invalid-argument', 'CANNOT_TRANSFER_TO_SELF');
  }

  const projectRef = db.collection('projects').doc(projectId);
  const operationId = stableId(`${projectId}:${idempotencyKey}`);
  const operationRef = projectRef.collection('ownershipTransfers').doc(operationId);
  const actorMemberRef = projectRef.collection('members').doc(actorUid);
  const targetMemberRef = projectRef.collection('members').doc(targetUid);

  return db.runTransaction(async (tx) => {
    const priorOperation = await tx.get(operationRef);
    if (priorOperation.exists) {
      const prior = priorOperation.data() ?? {};
      if (prior.actorUid !== actorUid || prior.targetUid !== targetUid) {
        throw new HttpsError('already-exists', 'IDEMPOTENCY_KEY_CONFLICT');
      }
      return { transferred: true, alreadyApplied: true, projectId, targetUid };
    }

    const [projectSnap, actorMemberSnap, targetMemberSnap] = await Promise.all([
      tx.get(projectRef), tx.get(actorMemberRef), tx.get(targetMemberRef),
    ]);
    if (!projectSnap.exists) {
      throw new HttpsError('not-found', 'PROJECT_NOT_FOUND');
    }
    const project = projectSnap.data() ?? {};
    if (String(project.createdByUserId ?? '') !== actorUid) {
      throw new HttpsError('failed-precondition', 'NOT_CURRENT_PROJECT_OWNER');
    }
    const targetMember = targetMemberSnap.data();
    const legacyTargetMember = project.members && typeof project.members === 'object'
      ? (project.members as Record<string, unknown>)[targetUid]
      : undefined;
    const resolvedTargetMember = targetMemberSnap.exists
      ? targetMember
      : legacyTargetMember && typeof legacyTargetMember === 'object'
        ? legacyTargetMember as Record<string, unknown>
        : undefined;
    if (!activeMember(resolvedTargetMember)) {
      throw new HttpsError('failed-precondition', 'TRANSFER_TARGET_NOT_ACTIVE_MEMBER');
    }

    const rootMembers = project.members && typeof project.members === 'object'
      ? project.members as Record<string, unknown>
      : {};
    const rootActor = rootMembers[actorUid] && typeof rootMembers[actorUid] === 'object'
      ? rootMembers[actorUid] as Record<string, unknown>
      : {};
    const rootTarget = rootMembers[targetUid] && typeof rootMembers[targetUid] === 'object'
      ? rootMembers[targetUid] as Record<string, unknown>
      : {};
    const legacyActorMember = rootActor;
    const actorWasActive = actorMemberSnap.exists
      ? activeMember(actorMemberSnap.data())
      : activeMember(legacyActorMember);
    const actorMember = {
      ...rootActor,
      ...(actorMemberSnap.data() ?? {}),
      userId: actorUid,
      role: String(actorMemberSnap.data()?.role ?? rootActor.role ?? 'Member'),
      leadershipRole: 'member',
      permissions: {},
      status: 'active',
      isActive: true,
    };
    const newLeaderMember = {
      ...rootTarget,
      ...(resolvedTargetMember ?? {}),
      userId: targetUid,
      leadershipRole: 'leader',
      permissions: {},
      status: 'active',
      isActive: true,
    };
    const projectName = String(project.projectName ?? 'your project');
    const oldOwnerNotificationId = `ownership_${stableId(`${operationId}:${actorUid}`)}`;
    const newOwnerNotificationId = `ownership_${stableId(`${operationId}:${targetUid}`)}`;
    const notification = (recipientUid: string, id: string, title: string, body: string) => ({
      id,
      eventId: id,
      recipientId: recipientUid,
      type: 'project_updated',
      category: 'projects',
      title,
      body,
      actorId: actorUid,
      projectId,
      relatedEntityType: 'ownership_transfer',
      relatedEntityId: operationId,
      navigationTarget: 'project',
      isRead: false,
      isArchived: false,
      createdAt: FieldValue.serverTimestamp(),
    });

    tx.update(projectRef, {
      createdByUserId: targetUid,
      ownerId: targetUid,
      members: {
        ...rootMembers,
        [actorUid]: actorMember,
        [targetUid]: newLeaderMember,
      },
      ...(!actorWasActive ? { activeMembers: FieldValue.increment(1) } : {}),
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.set(actorMemberRef, actorMember, { merge: true });
    tx.set(targetMemberRef, newLeaderMember, { merge: true });
    tx.create(operationRef, {
      projectId,
      actorUid,
      targetUid,
      status: 'completed',
      createdAt: FieldValue.serverTimestamp(),
    });
    tx.create(db.collection('users').doc(actorUid).collection('notifications').doc(oldOwnerNotificationId),
      notification(actorUid, oldOwnerNotificationId, 'Project ownership transferred', `You transferred ${projectName} to another team member.`));
    tx.create(db.collection('users').doc(targetUid).collection('notifications').doc(newOwnerNotificationId),
      notification(targetUid, newOwnerNotificationId, 'You are the project owner', `Ownership of ${projectName} has been transferred to you.`));

    return { transferred: true, alreadyApplied: false, projectId, targetUid };
  });
}

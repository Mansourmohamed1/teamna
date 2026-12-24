"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.transferProjectOwnership = transferProjectOwnership;
const crypto = __importStar(require("crypto"));
const firestore_1 = require("firebase-admin/firestore");
const https_1 = require("firebase-functions/v2/https");
function stableId(value) {
    return crypto.createHash('sha256').update(value).digest('hex');
}
function activeMember(data) {
    const status = String(data?.status ?? '').toLowerCase();
    return data != null && data.isActive !== false &&
        !['removed', 'left', 'inactive'].includes(status);
}
async function transferProjectOwnership(db, input) {
    const projectId = input.projectId.trim();
    const actorUid = input.actorUid.trim();
    const targetUid = input.targetUid.trim();
    const idempotencyKey = input.idempotencyKey.trim();
    if (!projectId || !actorUid || !targetUid ||
        idempotencyKey.length < 16 || idempotencyKey.length > 128) {
        throw new https_1.HttpsError('invalid-argument', 'INVALID_TRANSFER_REQUEST');
    }
    if (actorUid === targetUid) {
        throw new https_1.HttpsError('invalid-argument', 'CANNOT_TRANSFER_TO_SELF');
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
                throw new https_1.HttpsError('already-exists', 'IDEMPOTENCY_KEY_CONFLICT');
            }
            return { transferred: true, alreadyApplied: true, projectId, targetUid };
        }
        const [projectSnap, actorMemberSnap, targetMemberSnap] = await Promise.all([
            tx.get(projectRef), tx.get(actorMemberRef), tx.get(targetMemberRef),
        ]);
        if (!projectSnap.exists) {
            throw new https_1.HttpsError('not-found', 'PROJECT_NOT_FOUND');
        }
        const project = projectSnap.data() ?? {};
        if (String(project.createdByUserId ?? '') !== actorUid) {
            throw new https_1.HttpsError('failed-precondition', 'NOT_CURRENT_PROJECT_OWNER');
        }
        const targetMember = targetMemberSnap.data();
        const legacyTargetMember = project.members && typeof project.members === 'object'
            ? project.members[targetUid]
            : undefined;
        const resolvedTargetMember = targetMemberSnap.exists
            ? targetMember
            : legacyTargetMember && typeof legacyTargetMember === 'object'
                ? legacyTargetMember
                : undefined;
        if (!activeMember(resolvedTargetMember)) {
            throw new https_1.HttpsError('failed-precondition', 'TRANSFER_TARGET_NOT_ACTIVE_MEMBER');
        }
        const rootMembers = project.members && typeof project.members === 'object'
            ? project.members
            : {};
        const rootActor = rootMembers[actorUid] && typeof rootMembers[actorUid] === 'object'
            ? rootMembers[actorUid]
            : {};
        const rootTarget = rootMembers[targetUid] && typeof rootMembers[targetUid] === 'object'
            ? rootMembers[targetUid]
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
        const notification = (recipientUid, id, title, body) => ({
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
            createdAt: firestore_1.FieldValue.serverTimestamp(),
        });
        tx.update(projectRef, {
            createdByUserId: targetUid,
            ownerId: targetUid,
            members: {
                ...rootMembers,
                [actorUid]: actorMember,
                [targetUid]: newLeaderMember,
            },
            ...(!actorWasActive ? { activeMembers: firestore_1.FieldValue.increment(1) } : {}),
            updatedAt: firestore_1.FieldValue.serverTimestamp(),
        });
        tx.set(actorMemberRef, actorMember, { merge: true });
        tx.set(targetMemberRef, newLeaderMember, { merge: true });
        tx.create(operationRef, {
            projectId,
            actorUid,
            targetUid,
            status: 'completed',
            createdAt: firestore_1.FieldValue.serverTimestamp(),
        });
        tx.create(db.collection('users').doc(actorUid).collection('notifications').doc(oldOwnerNotificationId), notification(actorUid, oldOwnerNotificationId, 'Project ownership transferred', `You transferred ${projectName} to another team member.`));
        tx.create(db.collection('users').doc(targetUid).collection('notifications').doc(newOwnerNotificationId), notification(targetUid, newOwnerNotificationId, 'You are the project owner', `Ownership of ${projectName} has been transferred to you.`));
        return { transferred: true, alreadyApplied: false, projectId, targetUid };
    });
}
//# sourceMappingURL=ownershipTransfer.js.map
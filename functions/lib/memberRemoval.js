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
exports.removeProjectMember = removeProjectMember;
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
function leadershipRole(data) {
    const explicit = String(data.leadershipRole ?? '').trim();
    if (explicit)
        return explicit.toLowerCase();
    return String(data.role ?? '').trim().toLowerCase() === 'leader'
        ? 'leader'
        : 'member';
}
async function removeProjectMember(db, input) {
    const projectId = input.projectId.trim();
    const actorUid = input.actorUid.trim();
    const memberUid = input.memberUid.trim();
    if (!projectId || !actorUid || !memberUid) {
        throw new https_1.HttpsError('invalid-argument', 'INVALID_MEMBER_REMOVAL');
    }
    if (actorUid === memberUid) {
        throw new https_1.HttpsError('failed-precondition', 'CANNOT_REMOVE_SELF');
    }
    const projectRef = db.collection('projects').doc(projectId);
    const actorRef = projectRef.collection('members').doc(actorUid);
    const memberRef = projectRef.collection('members').doc(memberUid);
    // Legacy memberships can lack roleId. Resolve the possible role before the
    // transaction, then verify it against the membership again inside it.
    const initialMember = await memberRef.get();
    if (!initialMember.exists) {
        throw new https_1.HttpsError('not-found', 'PROJECT_MEMBER_NOT_FOUND');
    }
    const initialData = initialMember.data() ?? {};
    const roleId = String(initialData.roleId ?? '').trim();
    let roleRef = roleId
        ? projectRef.collection('requiredRoles').doc(roleId)
        : undefined;
    if (!roleRef) {
        const title = String(initialData.role ?? '').trim().toLowerCase();
        if (title) {
            const roles = await projectRef.collection('requiredRoles').get();
            const match = roles.docs.find((doc) => {
                const data = doc.data();
                return String(data.title ?? data.roleName ?? data.role ?? data.name ?? '')
                    .trim().toLowerCase() === title;
            });
            roleRef = match?.ref;
        }
    }
    return db.runTransaction(async (tx) => {
        const [projectSnap, actorSnap, memberSnap] = await Promise.all([
            tx.get(projectRef), tx.get(actorRef), tx.get(memberRef),
        ]);
        if (!projectSnap.exists) {
            throw new https_1.HttpsError('not-found', 'PROJECT_NOT_FOUND');
        }
        if (!memberSnap.exists || !activeMember(memberSnap.data())) {
            throw new https_1.HttpsError('not-found', 'ACTIVE_PROJECT_MEMBER_NOT_FOUND');
        }
        const project = projectSnap.data() ?? {};
        const target = memberSnap.data() ?? {};
        const ownerUid = String(project.createdByUserId ?? '');
        const isOwner = ownerUid === actorUid;
        const actor = actorSnap.data() ?? {};
        const isAuthorizedCoLeader = actorSnap.exists && activeMember(actor) &&
            leadershipRole(actor) === 'coleader' &&
            actor.permissions?.manageMembers === true;
        if (!isOwner && !isAuthorizedCoLeader) {
            throw new https_1.HttpsError('permission-denied', 'MEMBER_MANAGEMENT_NOT_ALLOWED');
        }
        if (memberUid === ownerUid || leadershipRole(target) === 'leader') {
            throw new https_1.HttpsError('failed-precondition', 'CANNOT_REMOVE_PROJECT_LEADER');
        }
        if (leadershipRole(target) === 'coleader') {
            throw new https_1.HttpsError('failed-precondition', 'CO_LEADER_MUST_BE_DEMOTED_FIRST');
        }
        const roleSnap = roleRef ? await tx.get(roleRef) : null;
        const memberRoleId = String(target.roleId ?? '').trim();
        const memberRoleTitle = String(target.role ?? '').trim().toLowerCase();
        const roleData = roleSnap?.data();
        const roleTitle = roleData
            ? String(roleData.title ?? roleData.roleName ?? roleData.role ?? roleData.name ?? '')
                .trim().toLowerCase()
            : '';
        const roleStillMatches = roleSnap?.exists === true &&
            (memberRoleId
                ? roleRef?.id === memberRoleId
                : memberRoleTitle.length > 0 && roleTitle === memberRoleTitle);
        tx.delete(memberRef);
        const activeMembers = Number(project.activeMembers ?? 1);
        const projectUpdates = {
            activeMembers: Math.max(1, activeMembers - 1),
            updatedAt: firestore_1.FieldValue.serverTimestamp(),
        };
        if (roleStillMatches && roleData) {
            const filled = Number(roleData.filledSeats ?? 0);
            const total = Number(roleData.totalSeats ?? roleData.count ?? 0);
            if (filled > 0) {
                const nextFilled = filled - 1;
                tx.update(roleRef, {
                    filledSeats: nextFilled,
                    filled: total > 0 ? nextFilled >= total : false,
                });
                projectUpdates.totalOpenSeats = Number(project.totalOpenSeats ?? 0) + 1;
            }
        }
        tx.update(projectRef, projectUpdates);
        const memberVersion = memberSnap.updateTime?.toMillis() ?? 0;
        const operationId = stableId(`${projectId}:${memberUid}:${memberVersion}`);
        const notificationId = `member_removed_${operationId}`;
        const notification = db.collection('users').doc(memberUid)
            .collection('notifications').doc(notificationId);
        tx.create(notification, {
            id: notificationId,
            eventId: notificationId,
            recipientId: memberUid,
            type: 'member_removed',
            category: 'projects',
            title: 'Project membership ended',
            body: `Your membership in ${String(project.projectName ?? 'the project')} has ended.`,
            actorId: actorUid,
            projectId,
            relatedEntityType: 'project_membership',
            relatedEntityId: memberUid,
            navigationTarget: 'project',
            isRead: false,
            isArchived: false,
            createdAt: firestore_1.FieldValue.serverTimestamp(),
        });
        return { removed: true, projectId, memberUid };
    });
}
//# sourceMappingURL=memberRemoval.js.map
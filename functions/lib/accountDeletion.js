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
exports.accountDeletionPreview = accountDeletionPreview;
exports.executeAccountDeletion = executeAccountDeletion;
const admin = __importStar(require("firebase-admin"));
const https_1 = require("firebase-functions/v2/https");
const accountDeletionPolicy_1 = require("./accountDeletionPolicy");
const db = admin.firestore();
const deletedUser = 'deleted-user';
const activeMember = (data) => data.status !== 'removed' && data.isActive !== false;
async function accountDeletionPreview(uid) {
    const owned = await db.collection('projects').where('createdByUserId', '==', uid).get();
    const projects = [];
    for (const project of owned.docs) {
        const members = await project.ref.collection('members').get();
        const targets = members.docs.filter((member) => member.id !== uid && activeMember(member.data()))
            .map((member) => ({ uid: member.id, name: String(member.data().name ?? member.data().displayName ?? 'Team member') }));
        projects.push({ projectId: project.id, name: String(project.data().projectName ?? 'Untitled project'), hasOtherActiveMembers: targets.length > 0, transferTargets: targets });
    }
    return { projects };
}
async function anonymizeCollectionGroup(collection, field, uid, changes) {
    let cursor;
    while (true) {
        let query = db.collectionGroup(collection).where(field, '==', uid).orderBy('__name__').limit(200);
        if (cursor)
            query = query.startAfter(cursor);
        const page = await query.get();
        if (page.empty)
            break;
        const batch = db.batch();
        for (const doc of page.docs)
            batch.update(doc.ref, changes);
        await batch.commit();
        cursor = page.docs[page.docs.length - 1];
        if (page.size < 200)
            break;
    }
}
async function deleteMatching(collection, field, uid) {
    let cursor;
    while (true) {
        let query = db.collectionGroup(collection).where(field, '==', uid).orderBy('__name__').limit(200);
        if (cursor)
            query = query.startAfter(cursor);
        const page = await query.get();
        if (page.empty)
            break;
        const batch = db.batch();
        page.docs.forEach((doc) => batch.delete(doc.ref));
        await batch.commit();
        cursor = page.docs[page.docs.length - 1];
        if (page.size < 200)
            break;
    }
}
async function removeUidFromArray(collection, field, uid) {
    let cursor;
    while (true) {
        let query = db.collectionGroup(collection).where(field, 'array-contains', uid).orderBy('__name__').limit(200);
        if (cursor)
            query = query.startAfter(cursor);
        const page = await query.get();
        if (page.empty)
            break;
        const batch = db.batch();
        for (const doc of page.docs) {
            const data = doc.data();
            batch.update(doc.ref, { [field]: data[field].filter((item) => item !== uid) });
        }
        await batch.commit();
        cursor = page.docs[page.docs.length - 1];
        if (page.size < 200)
            break;
    }
}
async function cleanupProjectMemberships(uid) {
    const memberships = await db.collectionGroup('members').where('userId', '==', uid).get();
    for (const membership of memberships.docs) {
        const projectRef = membership.ref.parent.parent;
        if (!projectRef)
            continue;
        const project = await projectRef.get();
        if (project.exists && project.data()?.createdByUserId !== uid) {
            const membershipIsActive = activeMember(membership.data());
            const batch = db.batch();
            batch.delete(membership.ref);
            batch.update(projectRef, {
                [`members.${uid}`]: admin.firestore.FieldValue.delete(),
                ...(membershipIsActive ? { activeMembers: admin.firestore.FieldValue.increment(-1) } : {}),
                updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            });
            await batch.commit();
        }
    }
}
async function applyOwnedProjectActions(uid, actions) {
    const owned = await db.collection('projects').where('createdByUserId', '==', uid).get();
    const byId = new Map(actions.map((action) => [action.projectId, action]));
    const states = await Promise.all(owned.docs.map(async (project) => {
        const members = await project.ref.collection('members').get();
        const others = members.docs.filter((member) => member.id !== uid && activeMember(member.data()));
        const action = byId.get(project.id);
        (0, accountDeletionPolicy_1.validateProjectDeletionChoice)(others.length > 0, action, new Set(others.map((member) => member.id)));
        return { project, action, others };
    }));
    for (const { project, action, others } of states) {
        if (others.length === 0 || action?.action === 'delete') {
            await db.recursiveDelete(project.ref);
            continue;
        }
        if (action?.action !== 'transfer' || !action.targetUid)
            throw new https_1.HttpsError('invalid-argument', 'INVALID_TRANSFER_TARGET');
        const target = action.targetUid;
        const targetRef = project.ref.collection('members').doc(target);
        const ownerRef = project.ref.collection('members').doc(uid);
        await db.runTransaction(async (tx) => {
            const [projectSnap, targetSnap] = await Promise.all([tx.get(project.ref), tx.get(targetRef)]);
            if (!projectSnap.exists || projectSnap.data()?.createdByUserId !== uid || !targetSnap.exists || !activeMember(targetSnap.data() ?? {})) {
                throw new https_1.HttpsError('failed-precondition', 'INVALID_TRANSFER_TARGET');
            }
            tx.update(project.ref, { createdByUserId: target, ownerId: target, [`members.${uid}`]: admin.firestore.FieldValue.delete(), activeMembers: admin.firestore.FieldValue.increment(-1), updatedAt: admin.firestore.FieldValue.serverTimestamp() });
            tx.set(targetRef, { role: 'leader', leadershipRole: 'leader' }, { merge: true });
            tx.delete(ownerRef);
        });
    }
}
async function executeAccountDeletion(uid, actions) {
    const jobRef = db.collection('accountDeletionJobs').doc(uid);
    const claim = await db.runTransaction(async (tx) => {
        const snapshot = await tx.get(jobRef);
        const data = snapshot.data();
        if (data?.status === 'complete')
            return { complete: true, actions: [] };
        const startedAt = data?.startedAt?.toMillis?.() ?? 0;
        if (data?.status === 'running' && Date.now() - startedAt < 10 * 60 * 1000) {
            throw new https_1.HttpsError('aborted', 'DELETION_IN_PROGRESS');
        }
        const savedActions = Array.isArray(data?.actions) ? data.actions : actions;
        tx.set(jobRef, { uid, actions: savedActions, status: 'running', startedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
        return { complete: false, actions: savedActions };
    });
    if (claim.complete)
        return { deleted: true };
    try {
        await removeChatReads(uid, claim.actions);
        await applyOwnedProjectActions(uid, claim.actions);
        await cleanupProjectMemberships(uid);
        await deleteMatching('applications', 'applicantId', uid);
        await anonymizeCollectionGroup('tasks', 'reporterId', uid, { reporterId: deletedUser, reporterName: 'Deleted user', updatedAt: admin.firestore.FieldValue.serverTimestamp() });
        await anonymizeCollectionGroup('tasks', 'assigneeId', uid, { assigneeId: deletedUser, assigneeName: 'Deleted user', updatedAt: admin.firestore.FieldValue.serverTimestamp() });
        await removeUidFromArray('tasks', 'assigneeIds', uid);
        await anonymizeCollectionGroup('tasks', 'createdBy', uid, { createdBy: deletedUser, updatedAt: admin.firestore.FieldValue.serverTimestamp() });
        await anonymizeCollectionGroup('tasks', 'updatedBy', uid, { updatedBy: deletedUser, updatedByName: 'Deleted user', actorName: 'Deleted user' });
        await anonymizeCollectionGroup('comments', 'authorId', uid, { authorId: deletedUser, authorName: 'Deleted user' });
        await anonymizeCollectionGroup('activity', 'actorId', uid, { actorId: deletedUser, actorName: 'Deleted user' });
        await anonymizeCollectionGroup('submissions', 'submittedBy', uid, { submittedBy: deletedUser, submitterName: 'Deleted user' });
        await anonymizeCollectionGroup('submissions', 'reviewedBy', uid, { reviewedBy: deletedUser, reviewerName: 'Deleted user' });
        await anonymizeCollectionGroup('handoffs', 'initiatorId', uid, { initiatorId: deletedUser, initiatorName: 'Deleted user' });
        await anonymizeCollectionGroup('handoffs', 'receiverId', uid, { receiverId: deletedUser, receiverName: 'Deleted user' });
        await anonymizeCollectionGroup('invitations', 'createdBy', uid, { createdBy: deletedUser, createdByName: 'Deleted user' });
        // Keep chat text for team continuity while removing all direct sender identity.
        await anonymizeCollectionGroup('messages', 'senderId', uid, {
            ...(0, accountDeletionPolicy_1.anonymizeChatMessagePatch)(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        await removeUidFromArray('meetings', 'participantIds', uid);
        await anonymizeCollectionGroup('meetings', 'organizerId', uid, { organizerId: deletedUser, organizerName: 'Deleted user' });
        const userRef = db.collection('users').doc(uid);
        const userChildren = await userRef.listCollections();
        for (const child of userChildren)
            await db.recursiveDelete(child);
        await db.recursiveDelete(userRef);
        await Promise.all([
            db.collection('cvAccess').doc(uid).delete(),
            db.collection('notificationPreferences').doc(uid).delete(),
        ]);
        const bucket = admin.storage().bucket();
        await Promise.all([
            bucket.deleteFiles({ prefix: `users/${uid}/` }),
            bucket.deleteFiles({ prefix: `verifications/${uid}/` }),
            bucket.deleteFiles({ prefix: `profileCvs/${uid}/` }),
        ]);
        await admin.auth().deleteUser(uid);
        await jobRef.set({ status: 'complete', completedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
        return { deleted: true };
    }
    catch (error) {
        const code = error instanceof https_1.HttpsError ? error.message : 'CLEANUP_FAILED';
        await jobRef.set({ status: 'failed', lastError: code, updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
        throw error;
    }
}
async function removeChatReads(uid, actions) {
    const [memberships, ownedProjects] = await Promise.all([
        db.collectionGroup('members').where('userId', '==', uid).get(),
        db.collection('projects').where('createdByUserId', '==', uid).get(),
    ]);
    const projectIds = new Set();
    for (const membership of memberships.docs) {
        const projectRef = membership.ref.parent.parent;
        if (projectRef)
            projectIds.add(projectRef.id);
    }
    for (const project of ownedProjects.docs)
        projectIds.add(project.id);
    for (const action of actions)
        projectIds.add(action.projectId);
    const refs = [...projectIds].map((id) => db.collection('projects').doc(id).collection('chatReads').doc(uid));
    for (let offset = 0; offset < refs.length; offset += 400) {
        const batch = db.batch();
        refs.slice(offset, offset + 400).forEach((ref) => batch.delete(ref));
        await batch.commit();
    }
}
//# sourceMappingURL=accountDeletion.js.map
"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.acceptProjectInvitation = acceptProjectInvitation;
const firestore_1 = require("firebase-admin/firestore");
function clean(value) {
    return String(value ?? '').trim();
}
function normalized(value) {
    return clean(value).toLowerCase();
}
function activeMember(data) {
    const status = normalized(data.status);
    return data.isActive !== false && !['removed', 'left', 'inactive'].includes(status);
}
function memberHasRole(data, roleId, roleTitle) {
    const storedId = clean(data.roleId);
    if (roleId && storedId)
        return storedId === roleId;
    return roleTitle.length > 0 && normalized(data.role ?? data.roleTitle) === roleTitle;
}
/**
 * Accepts a project invitation as the authenticated recipient. Membership,
 * project/role capacity, invitation usage, and the per-user acceptance marker
 * commit together. The marker makes retries safe after a lost HTTP response.
 */
async function acceptProjectInvitation(db, input) {
    const projectId = clean(input.projectId);
    const inviteId = clean(input.inviteId);
    const actorUid = clean(input.actorUid);
    if (!projectId || !inviteId || !actorUid)
        throw new Error('INVALID_INVITATION_REQUEST');
    const projectRef = db.collection('projects').doc(projectId);
    const invitationRef = projectRef.collection('invitations').doc(inviteId);
    const memberRef = projectRef.collection('members').doc(actorUid);
    const acceptanceRef = invitationRef.collection('acceptances').doc(actorUid);
    const membersQuery = projectRef.collection('members');
    return db.runTransaction(async (tx) => {
        const [projectSnap, invitationSnap, memberSnap, acceptanceSnap] = await Promise.all([
            tx.get(projectRef), tx.get(invitationRef), tx.get(memberRef), tx.get(acceptanceRef),
        ]);
        if (!projectSnap.exists)
            throw new Error('PROJECT_NOT_FOUND');
        if (!invitationSnap.exists)
            throw new Error('INVITATION_NOT_FOUND');
        const project = projectSnap.data() ?? {};
        const invitation = invitationSnap.data() ?? {};
        if (acceptanceSnap.exists) {
            // A receipt confirms the earlier operation only while that membership
            // remains active. If a leader later removed the member, replaying a lost
            // response must not tell them that they still belong to the project.
            if (memberSnap.exists && activeMember(memberSnap.data() ?? {})) {
                return { accepted: true, alreadyAccepted: true };
            }
            throw new Error('INVITATION_MEMBERSHIP_INACTIVE');
        }
        // Compatibility for invitations accepted before acceptance markers existed.
        if (memberSnap.exists && invitation.acceptedBy === actorUid &&
            activeMember(memberSnap.data() ?? {}) &&
            ['accepted', 'exhausted'].includes(normalized(invitation.status))) {
            return { accepted: true, alreadyAccepted: true };
        }
        const status = normalized(project.status);
        if (status === 'completed' || status === 'archived' || project.allowFriendInvites === false) {
            throw new Error('PROJECT_NOT_ACCEPTING_INVITATIONS');
        }
        if (memberSnap.exists)
            throw new Error('ALREADY_PROJECT_MEMBER');
        if (normalized(invitation.status) !== 'pending')
            throw new Error('INVITATION_NOT_ACTIVE');
        const maxUsesRaw = invitation.maxUses;
        const maxUses = typeof maxUsesRaw === 'number' && Number.isInteger(maxUsesRaw) && maxUsesRaw > 0
            ? maxUsesRaw
            : 1;
        const usedCountRaw = invitation.usedCount;
        const usedCount = typeof usedCountRaw === 'number' && Number.isInteger(usedCountRaw) && usedCountRaw >= 0
            ? usedCountRaw
            : 0;
        if (usedCount >= maxUses)
            throw new Error('INVITATION_EXHAUSTED');
        const expiresAt = invitation.expiresAt;
        if (expiresAt?.toMillis && Date.now() >= expiresAt.toMillis()) {
            throw new Error('INVITATION_EXPIRED');
        }
        const invitationType = normalized(invitation.invitationType);
        const inviteRoleId = clean(invitation.roleId);
        const roleTitle = clean(invitation.roleTitle) || 'Member';
        let roleRef = inviteRoleId ? projectRef.collection('requiredRoles').doc(inviteRoleId) : null;
        let roleSnap = roleRef ? await tx.get(roleRef) : null;
        if (!roleRef && roleTitle.toLowerCase() !== 'member') {
            const matchingRoles = await tx.get(projectRef.collection('requiredRoles').where('title', '==', roleTitle).limit(1));
            if (!matchingRoles.empty) {
                roleSnap = matchingRoles.docs[0];
                roleRef = roleSnap.ref;
            }
        }
        if ((invitationType === 'rolespecific' || inviteRoleId) && (!roleSnap?.exists || !roleRef)) {
            throw new Error('INVITED_ROLE_UNAVAILABLE');
        }
        const membersSnap = await tx.get(membersQuery);
        const activeMembers = membersSnap.docs.filter((snapshot) => activeMember(snapshot.data()));
        const hasOpenSeats = typeof project.totalOpenSeats === 'number';
        const currentOpenSeats = hasOpenSeats ? Math.trunc(project.totalOpenSeats) : 0;
        if (hasOpenSeats && currentOpenSeats <= 0)
            throw new Error('PROJECT_FULL');
        if (roleSnap?.exists && roleRef) {
            const role = roleSnap.data() ?? {};
            const totalSeats = typeof role.totalSeats === 'number'
                ? Math.trunc(role.totalSeats)
                : typeof role.count === 'number' ? Math.trunc(role.count) : 0;
            const storedFilled = typeof role.filledSeats === 'number' ? Math.trunc(role.filledSeats) : 0;
            const assigned = activeMembers.filter((snapshot) => memberHasRole(snapshot.data(), inviteRoleId || roleRef.id, normalized(role.title ?? roleTitle))).length;
            const effectiveFilled = Math.max(storedFilled, assigned);
            if (totalSeats > 0 && effectiveFilled >= totalSeats)
                throw new Error('ROLE_FULL');
            const nextFilled = effectiveFilled + 1;
            tx.update(roleRef, {
                filledSeats: nextFilled,
                filled: totalSeats > 0 && nextFilled >= totalSeats,
            });
        }
        const activeCount = Math.max(typeof project.activeMembers === 'number' ? Math.trunc(project.activeMembers) : 1, activeMembers.length);
        tx.set(memberRef, {
            userId: actorUid,
            role: roleTitle,
            ...(roleRef ? { roleId: roleRef.id } : {}),
            leadershipRole: 'member',
            permissions: {},
            joinedAt: firestore_1.FieldValue.serverTimestamp(),
        });
        tx.update(projectRef, {
            activeMembers: activeCount + 1,
            ...(hasOpenSeats ? { totalOpenSeats: Math.max(0, currentOpenSeats - 1) } : {}),
            updatedAt: firestore_1.FieldValue.serverTimestamp(),
        });
        const nextUsed = usedCount + 1;
        tx.update(invitationRef, {
            status: nextUsed >= maxUses ? (maxUses === 1 ? 'accepted' : 'exhausted') : 'pending',
            usedCount: nextUsed,
            acceptedBy: actorUid,
            acceptedAt: firestore_1.FieldValue.serverTimestamp(),
        });
        tx.create(acceptanceRef, {
            uid: actorUid,
            acceptedAt: firestore_1.FieldValue.serverTimestamp(),
        });
        return { accepted: true, alreadyAccepted: false };
    });
}
//# sourceMappingURL=invitationAcceptance.js.map
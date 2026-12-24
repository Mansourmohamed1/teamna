import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';

export type DeleteProjectRoleInput = {
  projectId: string;
  roleId: string;
  actorUid: string;
};

export type UpsertProjectRoleInput = {
  projectId: string;
  roleId: string;
  actorUid: string;
  title: string;
  subtitle: string;
  category: string;
  totalSeats: number;
  trackId?: string;
  templateId?: string;
  sourceSpecializationIds?: string[];
  isManuallyModified?: boolean;
  skills?: unknown[];
};

function normalized(value: unknown): string {
  return String(value ?? '').trim().toLowerCase();
}

function leadershipRole(data: Record<string, unknown>): string {
  const explicit = normalized(data.leadershipRole).replace(/[ _-]/g, '');
  if (explicit) return explicit;
  return normalized(data.role) === 'leader' ? 'leader' : 'member';
}

function activeMember(data: Record<string, unknown> | undefined): boolean {
  const status = normalized(data?.status);
  return data != null && data.isActive !== false &&
    !['removed', 'left', 'inactive'].includes(status);
}

function roleTitle(data: Record<string, unknown>): string {
  return normalized(data.title ?? data.roleName ?? data.role ?? data.name);
}

function referencesRole(
  data: Record<string, unknown>,
  roleId: string,
  title: string,
  titleFields: string[],
): boolean {
  const storedId = String(data.roleId ?? '').trim();
  if (storedId) return storedId === roleId;
  return title.length > 0 && titleFields.some((field) => normalized(data[field]) === title);
}

function hasManageRolesPermission(data: Record<string, unknown>): boolean {
  const permissions = data.permissions;
  if (!permissions || typeof permissions !== 'object' || Array.isArray(permissions)) {
    return false;
  }
  const permissionMap = permissions as Record<string, unknown>;
  return Object.prototype.hasOwnProperty.call(permissionMap, 'manageRoles')
    ? permissionMap.manageRoles === true
    : permissionMap.editProject === true;
}

function canManageRoles(project: Record<string, unknown>, member: Record<string, unknown> | undefined, actorUid: string): boolean {
  if (String(project.createdByUserId ?? '') === actorUid) return true;
  if (!activeMember(member) || leadershipRole(member as Record<string, unknown>) !== 'coleader') return false;
  return hasManageRolesPermission(member as Record<string, unknown>);
}

function validRoleSkills(skills: unknown[]): boolean {
  return skills.length <= 100 && skills.every((skill) => {
    if (!skill || typeof skill !== 'object' || Array.isArray(skill)) return false;
    const item = skill as Record<string, unknown>;
    return typeof item.name === 'string' && item.name.trim().length > 0;
  });
}

/**
 * Updates a role and project seat totals atomically. Pending applications and
 * active memberships are read in the transaction so concurrent submissions
 * cannot be omitted from a capacity reduction check.
 */
export async function upsertProjectRole(db: Firestore, input: UpsertProjectRoleInput) {
  const projectId = input.projectId.trim();
  const roleId = input.roleId.trim();
  const actorUid = input.actorUid.trim();
  const title = input.title.trim();
  const subtitle = input.subtitle.trim();
  const category = input.category.trim() || 'custom';
  const trackId = input.trackId?.trim() ?? '';
  const skills = input.skills ?? [];
  if (!projectId || !roleId || !actorUid || !title) {
    throw new HttpsError('invalid-argument', 'INVALID_ROLE_UPSERT_REQUEST');
  }
  if (!Number.isInteger(input.totalSeats) || input.totalSeats < 0) {
    throw new HttpsError('invalid-argument', 'INVALID_ROLE_CAPACITY');
  }
  if (!Array.isArray(skills) || !validRoleSkills(skills)) {
    throw new HttpsError('invalid-argument', 'INVALID_ROLE_SKILLS');
  }

  const projectRef = db.collection('projects').doc(projectId);
  const roleRef = projectRef.collection('requiredRoles').doc(roleId);
  const actorRef = projectRef.collection('members').doc(actorUid);
  const memberQuery = projectRef.collection('members');
  const applicationQuery = db.collection('applications').where('projectId', '==', projectId);

  return db.runTransaction(async (tx) => {
    const [projectSnap, roleSnap, actorSnap, membersSnap, applicationsSnap] = await Promise.all([
      tx.get(projectRef), tx.get(roleRef), tx.get(actorRef), tx.get(memberQuery), tx.get(applicationQuery),
    ]);
    if (!projectSnap.exists) throw new HttpsError('not-found', 'PROJECT_NOT_FOUND');
    const project = projectSnap.data() ?? {};
    const actor = actorSnap.data();
    if (!canManageRoles(project, actor, actorUid)) {
      throw new HttpsError('permission-denied', 'ROLE_MANAGEMENT_NOT_ALLOWED');
    }

    const existing = roleSnap.data() ?? {};
    const oldTitle = roleTitle(existing);
    let occupiedByMembership = 0;
    for (const memberSnap of membersSnap.docs) {
      if (activeMember(memberSnap.data()) && referencesRole(
        memberSnap.data(), roleId, oldTitle, ['role', 'roleTitle'],
      )) occupiedByMembership++;
    }
    const occupied = Math.max(Number(existing.filledSeats ?? 0), occupiedByMembership);
    let pending = 0;
    for (const applicationSnap of applicationsSnap.docs) {
      const application = applicationSnap.data();
      if (normalized(application.status || 'pending') === 'pending' && referencesRole(
        application, roleId, oldTitle, ['roleTitle', 'role'],
      )) pending++;
    }
    if (oldTitle && oldTitle !== normalized(title)) {
      if (occupied > 0) {
        throw new HttpsError('failed-precondition', 'ROLE_HAS_MEMBERS');
      }
      if (pending > 0) {
        throw new HttpsError('failed-precondition', 'ROLE_HAS_PENDING_APPLICATIONS');
      }
    }
    if (input.totalSeats < occupied + pending) {
      throw new HttpsError('failed-precondition', 'ROLE_CAPACITY_BELOW_OCCUPANCY');
    }

    const oldTotalSeats = Number(existing.totalSeats ?? existing.count ?? 0);
    const oldOpenSeats = Math.max(0, oldTotalSeats - occupied);
    const newOpenSeats = Math.max(0, input.totalSeats - occupied);
    const roleUpdates: Record<string, unknown> = {
      id: roleId,
      title,
      subtitle,
      category,
      totalSeats: input.totalSeats,
      filledSeats: occupied,
      filled: input.totalSeats > 0 && occupied >= input.totalSeats,
      skills,
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (trackId) roleUpdates.trackId = trackId;
    if (input.templateId?.trim()) roleUpdates.templateId = input.templateId.trim();
    if (Array.isArray(input.sourceSpecializationIds)) {
      roleUpdates.sourceSpecializationIds = input.sourceSpecializationIds
        .map((value) => value.trim()).filter(Boolean);
    }
    if (typeof input.isManuallyModified === 'boolean') {
      roleUpdates.isManuallyModified = input.isManuallyModified;
    }
    tx.set(roleRef, roleUpdates, { merge: true });

    const projectUpdates: Record<string, unknown> = {
      totalOpenSeats: Math.max(0, Number(project.totalOpenSeats ?? 0) + newOpenSeats - oldOpenSeats),
      updatedAt: FieldValue.serverTimestamp(),
    };
    const embeddedRole: Record<string, unknown> = { ...existing, ...roleUpdates };
    delete embeddedRole.updatedAt;
    if (project.requiredRoles && typeof project.requiredRoles === 'object' && !Array.isArray(project.requiredRoles)) {
      projectUpdates.requiredRoles = { ...(project.requiredRoles as Record<string, unknown>), [roleId]: embeddedRole };
    }
    if (Array.isArray(project.roles)) {
      const roles = [...project.roles] as unknown[];
      let found = false;
      for (let index = 0; index < roles.length; index++) {
        const item = roles[index];
        if (!item || typeof item !== 'object' || Array.isArray(item)) continue;
        const candidate = item as Record<string, unknown>;
        if (!referencesRole({ roleId: candidate.id ?? candidate.roleId, role: candidate.title ?? candidate.roleName ?? candidate.role }, roleId, oldTitle, ['role'])) continue;
        roles[index] = { ...candidate, ...embeddedRole };
        found = true;
        break;
      }
      if (!found) roles.push(embeddedRole);
      projectUpdates.roles = roles;
    }
    tx.update(projectRef, projectUpdates);
    return { projectId, roleId, pendingApplications: pending, occupiedSeats: occupied };
  });
}

/**
 * Deletes only an unoccupied role with no pending applications. The role,
 * project capacity, and legacy embedded role fields change in one transaction.
 * Reading the project application query in the transaction closes the race
 * between a UI precheck and an application being submitted concurrently.
 */
export async function deleteProjectRole(
  db: Firestore,
  input: DeleteProjectRoleInput,
) {
  const projectId = input.projectId.trim();
  const roleId = input.roleId.trim();
  const actorUid = input.actorUid.trim();
  if (!projectId || !roleId || !actorUid) {
    throw new HttpsError('invalid-argument', 'INVALID_ROLE_DELETE_REQUEST');
  }

  const projectRef = db.collection('projects').doc(projectId);
  const roleRef = projectRef.collection('requiredRoles').doc(roleId);
  const actorRef = projectRef.collection('members').doc(actorUid);
  const membersQuery = projectRef.collection('members');
  const applicationsQuery = db.collection('applications')
    .where('projectId', '==', projectId);

  return db.runTransaction(async (tx) => {
    const [projectSnap, roleSnap, actorSnap, membersSnap, applicationsSnap] =
      await Promise.all([
        tx.get(projectRef),
        tx.get(roleRef),
        tx.get(actorRef),
        tx.get(membersQuery),
        tx.get(applicationsQuery),
      ]);

    if (!projectSnap.exists) {
      throw new HttpsError('not-found', 'PROJECT_NOT_FOUND');
    }
    if (!roleSnap.exists) {
      throw new HttpsError('not-found', 'ROLE_NOT_FOUND');
    }

    const project = projectSnap.data() ?? {};
    const actor = actorSnap.data() ?? {};
    const ownerUid = String(project.createdByUserId ?? '');
    const isOwner = ownerUid === actorUid;
    const isAuthorizedCoLeader = actorSnap.exists && activeMember(actor) &&
      leadershipRole(actor) === 'coleader' && hasManageRolesPermission(actor);
    if (!isOwner && !isAuthorizedCoLeader) {
      throw new HttpsError('permission-denied', 'ROLE_MANAGEMENT_NOT_ALLOWED');
    }

    const role = roleSnap.data() ?? {};
    const title = roleTitle(role);
    const filledSeats = Number(role.filledSeats ?? 0);
    const assignedMembers = membersSnap.docs.some((memberSnap) => {
      const member = memberSnap.data();
      return activeMember(member) && referencesRole(
        member,
        roleId,
        title,
        ['role', 'roleTitle'],
      );
    });
    if (filledSeats > 0 || assignedMembers) {
      throw new HttpsError('failed-precondition', 'ROLE_HAS_MEMBERS');
    }

    const pendingApplication = applicationsSnap.docs.some((applicationSnap) => {
      const application = applicationSnap.data();
      return normalized(application.status || 'pending') === 'pending' &&
        referencesRole(application, roleId, title, ['roleTitle', 'role']);
    });
    if (pendingApplication) {
      throw new HttpsError('failed-precondition', 'ROLE_HAS_PENDING_APPLICATIONS');
    }

    const totalSeats = Number(role.totalSeats ?? role.count ?? 0);
    const openSeats = Number(project.totalOpenSeats ?? 0);
    const updates: Record<string, unknown> = {
      totalOpenSeats: Math.max(0, openSeats - totalSeats),
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (project.requiredRoles && typeof project.requiredRoles === 'object' &&
        !Array.isArray(project.requiredRoles)) {
      const embedded = { ...(project.requiredRoles as Record<string, unknown>) };
      delete embedded[roleId];
      updates.requiredRoles = embedded;
    }
    if (Array.isArray(project.roles)) {
      updates.roles = project.roles.filter((item) => {
        if (!item || typeof item !== 'object' || Array.isArray(item)) return true;
        const embeddedRole = item as Record<string, unknown>;
        return !referencesRole(
          {
            roleId: embeddedRole.id ?? embeddedRole.roleId,
            role: embeddedRole.title ?? embeddedRole.roleName ?? embeddedRole.role,
          },
          roleId,
          title,
          ['role'],
        );
      });
    }

    tx.delete(roleRef);
    tx.update(projectRef, updates);
    return { deleted: true, projectId, roleId };
  });
}

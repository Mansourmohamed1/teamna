import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import admin from 'firebase-admin';
import { deleteProjectRole, upsertProjectRole } from '../lib/projectRoleManagement.js';

const app = admin.initializeApp(
  { projectId: process.env.GCLOUD_PROJECT ?? 'demo-t2mna-role-delete' },
  'role-delete-tests',
);
const db = admin.firestore(app);
const suffix = `${Date.now()}-${Math.random().toString(16).slice(2)}`;

after(async () => { await app.delete(); });

test('owner deletes an empty role and synchronizes project role fields and seats', async () => {
  const project = db.collection('projects').doc(`owner-${suffix}`);
  await project.set({
    createdByUserId: 'owner', totalOpenSeats: 4,
    requiredRoles: { role: { title: 'Designer' } },
    roles: [
      { id: 'role', title: 'Designer' },
      { id: 'other', title: 'Engineer' },
    ],
  });
  await project.collection('requiredRoles').doc('role').set({
    id: 'role', title: 'Designer', totalSeats: 2, filledSeats: 0,
  });

  const result = await deleteProjectRole(db, {
    projectId: project.id, roleId: 'role', actorUid: 'owner',
  });

  assert.equal(result.deleted, true);
  assert.equal((await project.collection('requiredRoles').doc('role').get()).exists, false);
  const updated = (await project.get()).data();
  assert.equal(updated.totalOpenSeats, 2);
  assert.deepEqual(updated.requiredRoles, {});
  assert.deepEqual(updated.roles, [{ id: 'other', title: 'Engineer' }]);
});

test('co-leader requires an explicit or legacy role-management grant', async () => {
  const project = db.collection('projects').doc(`co-leader-${suffix}`);
  await project.set({ createdByUserId: 'owner', totalOpenSeats: 1 });
  await project.collection('members').doc('co-leader').set({
    leadershipRole: 'coLeader', permissions: { manageRoles: true },
  });
  await project.collection('members').doc('denied').set({
    leadershipRole: 'coLeader', permissions: { manageRoles: false, editProject: true },
  });
  await project.collection('requiredRoles').doc('allowed').set({ title: 'Allowed', totalSeats: 1 });
  await project.collection('requiredRoles').doc('denied').set({ title: 'Denied', totalSeats: 0 });

  await assert.rejects(
    deleteProjectRole(db, { projectId: project.id, roleId: 'denied', actorUid: 'denied' }),
    (error) => error.code === 'permission-denied',
  );
  const result = await deleteProjectRole(db, {
    projectId: project.id, roleId: 'allowed', actorUid: 'co-leader',
  });
  assert.equal(result.deleted, true);
});

test('role deletion rejects current members and pending role applications', async () => {
  const project = db.collection('projects').doc(`occupied-${suffix}`);
  await project.set({ createdByUserId: 'owner', totalOpenSeats: 2 });
  await project.collection('requiredRoles').doc('assigned').set({
    title: 'Flutter Engineer', totalSeats: 1, filledSeats: 0,
  });
  await project.collection('members').doc('developer').set({
    role: 'Flutter Engineer', // Legacy title-only membership.
  });
  await project.collection('requiredRoles').doc('pending').set({
    title: 'Product Designer', totalSeats: 1, filledSeats: 0,
  });
  await db.collection('applications').doc(`pending-${suffix}`).set({
    projectId: project.id,
    roleTitle: 'Product Designer', // Legacy title-only application.
    status: 'pending',
  });

  await assert.rejects(
    deleteProjectRole(db, { projectId: project.id, roleId: 'assigned', actorUid: 'owner' }),
    (error) => error.code === 'failed-precondition' && error.message === 'ROLE_HAS_MEMBERS',
  );
  await assert.rejects(
    deleteProjectRole(db, { projectId: project.id, roleId: 'pending', actorUid: 'owner' }),
    (error) => error.code === 'failed-precondition' && error.message === 'ROLE_HAS_PENDING_APPLICATIONS',
  );
  assert.equal((await project.collection('requiredRoles').doc('assigned').get()).exists, true);
  assert.equal((await project.collection('requiredRoles').doc('pending').get()).exists, true);
});

test('role updates preserve capacity when active members and pending applications occupy seats', async () => {
  const project = db.collection('projects').doc(`capacity-${suffix}`);
  await project.set({
    createdByUserId: 'owner', totalOpenSeats: 4,
    requiredRoles: { flutter: { id: 'flutter', title: 'Flutter Engineer' } },
    roles: [{ id: 'flutter', title: 'Flutter Engineer' }],
  });
  await project.collection('requiredRoles').doc('flutter').set({
    id: 'flutter', title: 'Flutter Engineer', totalSeats: 4, filledSeats: 1,
  });
  await project.collection('members').doc('member').set({
    userId: 'member', roleId: 'flutter', leadershipRole: 'member', status: 'active',
  });
  await db.collection('applications').doc(`capacity-pending-${suffix}`).set({
    projectId: project.id, applicantId: 'applicant', roleId: 'flutter',
    roleTitle: 'Flutter Engineer', status: 'pending',
  });

  await assert.rejects(
    upsertProjectRole(db, {
      projectId: project.id, roleId: 'flutter', actorUid: 'owner',
      title: 'Flutter Engineer', subtitle: '', category: 'custom', totalSeats: 1,
    }),
    (error) => error.code === 'failed-precondition' &&
      error.message === 'ROLE_CAPACITY_BELOW_OCCUPANCY',
  );
  await assert.rejects(
    upsertProjectRole(db, {
      projectId: project.id, roleId: 'flutter', actorUid: 'owner',
      title: 'Flutter Developer', subtitle: '', category: 'custom', totalSeats: 4,
    }),
    (error) => error.code === 'failed-precondition' &&
      error.message === 'ROLE_HAS_MEMBERS',
  );

  const result = await upsertProjectRole(db, {
    projectId: project.id, roleId: 'flutter', actorUid: 'owner',
    title: 'Flutter Engineer', subtitle: 'Build the app', category: 'mobile', totalSeats: 2,
  });
  assert.equal(result.occupiedSeats, 1);
  assert.equal(result.pendingApplications, 1);
  assert.equal((await project.collection('requiredRoles').doc('flutter').get()).data().totalSeats, 2);
  const updated = (await project.get()).data();
  assert.equal(updated.totalOpenSeats, 2);
  assert.equal(updated.requiredRoles.flutter.subtitle, 'Build the app');
  assert.equal(updated.roles[0].subtitle, 'Build the app');
});

test('role rename is blocked by pending applications even when the role is unoccupied', async () => {
  const project = db.collection('projects').doc(`pending-rename-${suffix}`);
  await project.set({ createdByUserId: 'owner', totalOpenSeats: 2 });
  await project.collection('requiredRoles').doc('designer').set({
    id: 'designer', title: 'Designer', totalSeats: 2, filledSeats: 0,
  });
  await db.collection('applications').doc(`pending-rename-${suffix}`).set({
    projectId: project.id, applicantId: 'applicant', roleId: 'designer',
    roleTitle: 'Designer', status: 'pending',
  });

  await assert.rejects(
    upsertProjectRole(db, {
      projectId: project.id, roleId: 'designer', actorUid: 'owner',
      title: 'Product Designer', subtitle: '', category: 'custom', totalSeats: 2,
    }),
    (error) => error.code === 'failed-precondition' &&
      error.message === 'ROLE_HAS_PENDING_APPLICATIONS',
  );
});

test('role updates require owner or permitted active co-leader', async () => {
  const project = db.collection('projects').doc(`upsert-auth-${suffix}`);
  await project.set({ createdByUserId: 'owner', totalOpenSeats: 1 });
  await project.collection('members').doc('allowed').set({
    leadershipRole: 'coLeader', status: 'active', permissions: { manageRoles: true },
  });
  await project.collection('members').doc('denied').set({
    leadershipRole: 'coLeader', status: 'active', permissions: { manageRoles: false },
  });
  await assert.rejects(
    upsertProjectRole(db, {
      projectId: project.id, roleId: 'role', actorUid: 'denied',
      title: 'Denied', subtitle: '', category: 'custom', totalSeats: 1,
    }),
    (error) => error.code === 'permission-denied',
  );
  await upsertProjectRole(db, {
    projectId: project.id, roleId: 'role', actorUid: 'allowed',
    title: 'Allowed', subtitle: '', category: 'custom', totalSeats: 1,
  });
  assert.equal((await project.collection('requiredRoles').doc('role').get()).exists, true);
});

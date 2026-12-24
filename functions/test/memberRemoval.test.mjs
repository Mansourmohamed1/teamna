import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import admin from 'firebase-admin';
import { removeProjectMember } from '../lib/memberRemoval.js';

const app = admin.initializeApp(
  { projectId: process.env.GCLOUD_PROJECT ?? 'demo-t2mna-member-removal' },
  'member-removal-tests',
);
const db = admin.firestore(app);
const suffix = `${Date.now()}-${Math.random().toString(16).slice(2)}`;

after(async () => { await app.delete(); });

test('permitted co-leader atomically removes a regular member and adjusts seats', async () => {
  const project = db.collection('projects').doc(`remove-${suffix}`);
  await project.set({
    projectName: 'Member removal test',
    createdByUserId: 'owner',
    activeMembers: 3,
    totalOpenSeats: 0,
  });
  await project.collection('members').doc('co-leader').set({
    leadershipRole: 'coLeader', permissions: { manageMembers: true },
  });
  await project.collection('members').doc('developer').set({
    userId: 'developer', role: 'Flutter Developer', roleId: 'flutter',
  });
  await project.collection('requiredRoles').doc('flutter').set({
    title: 'Flutter Developer', totalSeats: 2, filledSeats: 2, filled: true,
  });

  const result = await removeProjectMember(db, {
    projectId: project.id, actorUid: 'co-leader', memberUid: 'developer',
  });

  assert.equal(result.removed, true);
  assert.equal((await project.collection('members').doc('developer').get()).exists, false);
  assert.equal((await project.get()).data().activeMembers, 2);
  assert.equal((await project.get()).data().totalOpenSeats, 1);
  assert.equal((await project.collection('requiredRoles').doc('flutter').get()).data().filledSeats, 1);
  const notifications = await db.collection('users').doc('developer').collection('notifications').get();
  assert.equal(notifications.size, 1);
  assert.equal(notifications.docs[0].data().eventId, notifications.docs[0].id);
});

test('permission denial, self-removal, and leadership removal are rejected', async () => {
  const project = db.collection('projects').doc(`deny-${suffix}`);
  await project.set({ projectName: 'Permission test', createdByUserId: 'owner', activeMembers: 3 });
  await project.collection('members').doc('co-leader').set({
    leadershipRole: 'coLeader', permissions: { manageMembers: false },
  });
  await project.collection('members').doc('ordinary').set({ leadershipRole: 'member' });
  await project.collection('members').doc('other-co-leader').set({ leadershipRole: 'coLeader' });

  await assert.rejects(
    removeProjectMember(db, { projectId: project.id, actorUid: 'co-leader', memberUid: 'ordinary' }),
    (error) => error.code === 'permission-denied',
  );
  await project.collection('members').doc('co-leader').update({
    permissions: { manageMembers: true },
  });
  await assert.rejects(
    removeProjectMember(db, { projectId: project.id, actorUid: 'co-leader', memberUid: 'other-co-leader' }),
    (error) => error.code === 'failed-precondition',
  );
  await assert.rejects(
    removeProjectMember(db, { projectId: project.id, actorUid: 'co-leader', memberUid: 'co-leader' }),
    (error) => error.code === 'failed-precondition',
  );
  assert.equal((await project.collection('members').doc('ordinary').get()).exists, true);
});

test('the primary owner retains removal authority', async () => {
  const project = db.collection('projects').doc(`owner-${suffix}`);
  await project.set({ projectName: 'Owner test', createdByUserId: 'owner', activeMembers: 2 });
  await project.collection('members').doc('developer').set({ leadershipRole: 'member' });
  const result = await removeProjectMember(db, {
    projectId: project.id, actorUid: 'owner', memberUid: 'developer',
  });
  assert.equal(result.removed, true);
  assert.equal((await project.collection('members').doc('developer').get()).exists, false);
});

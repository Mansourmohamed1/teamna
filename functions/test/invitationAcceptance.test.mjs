import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import admin from 'firebase-admin';
import { acceptProjectInvitation } from '../lib/invitationAcceptance.js';

const app = admin.initializeApp(
  { projectId: process.env.GCLOUD_PROJECT ?? 'demo-t2mna-invitation-acceptance' },
  'invitation-acceptance-tests',
);
const db = admin.firestore(app);
const suffix = `${Date.now()}-${Math.random().toString(16).slice(2)}`;

after(async () => { await app.delete(); });

test('acceptance atomically assigns the invited role and retry is idempotent', async () => {
  const project = db.collection('projects').doc(`role-${suffix}`);
  const invitation = project.collection('invitations').doc('invite');
  await project.set({ status: 'published', allowFriendInvites: true, activeMembers: 1, totalOpenSeats: 1 });
  await project.collection('requiredRoles').doc('designer').set({
    title: 'Designer', totalSeats: 1, filledSeats: 0,
  });
  await invitation.set({
    status: 'pending', invitationType: 'roleSpecific', roleId: 'designer',
    roleTitle: 'Designer', maxUses: 1, usedCount: 0,
  });

  const first = await acceptProjectInvitation(db, {
    projectId: project.id, inviteId: invitation.id, actorUid: 'developer',
  });
  const retry = await acceptProjectInvitation(db, {
    projectId: project.id, inviteId: invitation.id, actorUid: 'developer',
  });

  assert.equal(first.alreadyAccepted, false);
  assert.equal(retry.alreadyAccepted, true);
  assert.equal((await project.collection('members').doc('developer').get()).get('roleId'), 'designer');
  assert.equal((await project.collection('requiredRoles').doc('designer').get()).get('filledSeats'), 1);
  assert.equal((await project.get()).get('activeMembers'), 2);
  assert.equal((await project.get()).get('totalOpenSeats'), 0);
  assert.equal((await invitation.get()).get('usedCount'), 1);

  // A retry remains successful only while this user's accepted membership is
  // still active. A later removal must not be reported as an active join.
  await project.collection('members').doc('developer').delete();
  await assert.rejects(
    acceptProjectInvitation(db, {
      projectId: project.id, inviteId: invitation.id, actorUid: 'developer',
    }),
    /INVITATION_MEMBERSHIP_INACTIVE/,
  );
});

test('concurrent acceptance cannot exceed a single project seat', async () => {
  const project = db.collection('projects').doc(`concurrent-${suffix}`);
  const invitation = project.collection('invitations').doc('invite');
  await project.set({ status: 'published', allowFriendInvites: true, activeMembers: 1, totalOpenSeats: 1 });
  await invitation.set({ status: 'pending', maxUses: 2, usedCount: 0, roleTitle: 'Member' });

  const results = await Promise.allSettled([
    acceptProjectInvitation(db, { projectId: project.id, inviteId: invitation.id, actorUid: 'first' }),
    acceptProjectInvitation(db, { projectId: project.id, inviteId: invitation.id, actorUid: 'second' }),
  ]);

  assert.equal(results.filter((result) => result.status === 'fulfilled').length, 1);
  assert.equal((await project.collection('members').get()).size, 1);
  assert.equal((await invitation.get()).get('usedCount'), 1);
  assert.equal((await project.get()).get('totalOpenSeats'), 0);
});

test('expired and unavailable invitations do not create membership', async () => {
  const expiredProject = db.collection('projects').doc(`expired-${suffix}`);
  await expiredProject.set({ status: 'published', allowFriendInvites: true });
  await expiredProject.collection('invitations').doc('invite').set({
    status: 'pending', maxUses: 1, usedCount: 0,
    expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() - 1000),
  });

  await assert.rejects(
    acceptProjectInvitation(db, {
      projectId: expiredProject.id, inviteId: 'invite', actorUid: 'developer',
    }),
    /INVITATION_EXPIRED/,
  );
  assert.equal((await expiredProject.collection('members').doc('developer').get()).exists, false);

  const completedProject = db.collection('projects').doc(`completed-${suffix}`);
  await completedProject.set({ status: 'completed', allowFriendInvites: true });
  await completedProject.collection('invitations').doc('invite').set({
    status: 'pending', maxUses: 1, usedCount: 0,
  });
  await assert.rejects(
    acceptProjectInvitation(db, {
      projectId: completedProject.id, inviteId: 'invite', actorUid: 'developer',
    }),
    /PROJECT_NOT_ACCEPTING_INVITATIONS/,
  );
});

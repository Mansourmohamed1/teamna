import test, { after } from 'node:test';
import assert from 'node:assert/strict';
import admin from 'firebase-admin';
import { transferProjectOwnership } from '../lib/ownershipTransfer.js';

const app = admin.initializeApp(
  { projectId: process.env.GCLOUD_PROJECT ?? 'demo-t2mna-ownership' },
  'ownership-transfer-tests',
);
const db = admin.firestore(app);
const suffix = `${Date.now()}-${Math.random().toString(16).slice(2)}`;
const project = (name) => db.collection('projects').doc(`${name}-${suffix}`);

after(async () => { await app.delete(); });

test('transfer is atomic, keeps both memberships/history and notifies both users', async () => {
  const ref = project('transfer');
  await ref.set({
    projectName: 'River Map', createdByUserId: 'owner-a', ownerId: 'owner-a',
    activeMembers: 2, members: {
      'owner-a': { userId: 'owner-a', role: 'Product Lead', leadershipRole: 'leader' },
      'member-b': { userId: 'member-b', role: 'Flutter Developer', leadershipRole: 'coLeader', permissions: { manageTasks: true } },
    },
  });
  await ref.collection('members').doc('owner-a').set({ userId: 'owner-a', role: 'Product Lead', leadershipRole: 'leader' });
  await ref.collection('members').doc('member-b').set({ userId: 'member-b', role: 'Flutter Developer', leadershipRole: 'coLeader', permissions: { manageTasks: true } });
  await ref.collection('tasks').doc('history').set({ title: 'Keep me' });

  const input = { projectId: ref.id, actorUid: 'owner-a', targetUid: 'member-b', idempotencyKey: `transfer-${suffix}-first` };
  const result = await transferProjectOwnership(db, input);
  assert.equal(result.transferred, true);
  assert.equal(result.alreadyApplied, false);

  const [updated, formerOwner, newOwner, history, oldNotice, newNotice] = await Promise.all([
    ref.get(), ref.collection('members').doc('owner-a').get(), ref.collection('members').doc('member-b').get(),
    ref.collection('tasks').doc('history').get(),
    db.collection('users').doc('owner-a').collection('notifications').get(),
    db.collection('users').doc('member-b').collection('notifications').get(),
  ]);
  assert.equal(updated.data().createdByUserId, 'member-b');
  assert.equal(updated.data().ownerId, 'member-b');
  assert.equal(updated.data().activeMembers, 2);
  assert.equal(formerOwner.exists, true);
  assert.equal(formerOwner.data().leadershipRole, 'member');
  assert.deepEqual(formerOwner.data().permissions, {});
  assert.equal(newOwner.data().leadershipRole, 'leader');
  assert.deepEqual(newOwner.data().permissions, {});
  assert.equal(history.data().title, 'Keep me');
  assert.equal(oldNotice.size, 1);
  assert.equal(newNotice.size, 1);
});

test('retry with same operation is idempotent and does not duplicate notices', async () => {
  const ref = project('retry');
  await ref.set({ projectName: 'Retry project', createdByUserId: 'owner-r', members: {} });
  await ref.collection('members').doc('owner-r').set({ userId: 'owner-r', role: 'leader' });
  await ref.collection('members').doc('member-r').set({ userId: 'member-r', role: 'member' });
  const input = { projectId: ref.id, actorUid: 'owner-r', targetUid: 'member-r', idempotencyKey: `transfer-${suffix}-retry` };
  await transferProjectOwnership(db, input);
  const retried = await transferProjectOwnership(db, input);
  assert.equal(retried.alreadyApplied, true);
  assert.equal((await ref.collection('ownershipTransfers').get()).size, 1);
  assert.equal((await db.collection('users').doc('owner-r').collection('notifications').get()).size, 1);
  assert.equal((await db.collection('users').doc('member-r').collection('notifications').get()).size, 1);
});

test('non-owner and inactive target are rejected without changing ownership', async () => {
  const ref = project('reject');
  await ref.set({ projectName: 'Reject project', createdByUserId: 'owner-x' });
  await ref.collection('members').doc('owner-x').set({ userId: 'owner-x', role: 'leader' });
  await ref.collection('members').doc('member-x').set({ userId: 'member-x', status: 'removed' });
  await assert.rejects(
    transferProjectOwnership(db, { projectId: ref.id, actorUid: 'member-x', targetUid: 'owner-x', idempotencyKey: `transfer-${suffix}-not-owner` }),
    /NOT_CURRENT_PROJECT_OWNER/,
  );
  await assert.rejects(
    transferProjectOwnership(db, { projectId: ref.id, actorUid: 'owner-x', targetUid: 'member-x', idempotencyKey: `transfer-${suffix}-inactive` }),
    /TRANSFER_TARGET_NOT_ACTIVE_MEMBER/,
  );
  assert.equal((await ref.get()).data().createdByUserId, 'owner-x');
});

test('legacy embedded memberships remain active without changing seat count', async () => {
  const ref = project('legacy');
  await ref.set({
    projectName: 'Legacy membership project',
    createdByUserId: 'owner-l',
    activeMembers: 3,
    members: {
      'owner-l': { userId: 'owner-l', role: 'Owner', leadershipRole: 'leader' },
      'member-l': { userId: 'member-l', role: 'Designer', leadershipRole: 'member' },
      'member-history': { userId: 'member-history', role: 'Developer', status: 'left' },
    },
  });

  await transferProjectOwnership(db, {
    projectId: ref.id,
    actorUid: 'owner-l',
    targetUid: 'member-l',
    idempotencyKey: `transfer-${suffix}-legacy`,
  });

  const updated = await ref.get();
  assert.equal(updated.data().createdByUserId, 'member-l');
  assert.equal(updated.data().activeMembers, 3);
  assert.equal((await ref.collection('members').doc('owner-l').get()).data().leadershipRole, 'member');
  assert.equal((await ref.collection('members').doc('member-l').get()).data().leadershipRole, 'leader');
});

test('concurrent conflicting transfers permit only one current owner change', async () => {
  const ref = project('concurrent');
  await ref.set({ projectName: 'Concurrent project', createdByUserId: 'owner-c' });
  for (const uid of ['owner-c', 'member-c1', 'member-c2']) {
    await ref.collection('members').doc(uid).set({ userId: uid, role: uid === 'owner-c' ? 'leader' : 'member' });
  }
  const outcomes = await Promise.allSettled([
    transferProjectOwnership(db, { projectId: ref.id, actorUid: 'owner-c', targetUid: 'member-c1', idempotencyKey: `transfer-${suffix}-c1` }),
    transferProjectOwnership(db, { projectId: ref.id, actorUid: 'owner-c', targetUid: 'member-c2', idempotencyKey: `transfer-${suffix}-c2` }),
  ]);
  assert.equal(outcomes.filter((item) => item.status === 'fulfilled').length, 1);
  assert.equal(outcomes.filter((item) => item.status === 'rejected').length, 1);
  assert.notEqual((await ref.get()).data().createdByUserId, 'owner-c');
  assert.equal((await ref.collection('ownershipTransfers').get()).size, 1);
});

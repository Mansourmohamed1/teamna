import test from 'node:test';
import assert from 'node:assert/strict';
import { HttpsError } from 'firebase-functions/v2/https';
import { anonymizeChatMessagePatch, assertRecentAuth, validateProjectDeletionChoice } from '../lib/accountDeletionPolicy.js';

test('recent auth accepts a token created within five minutes', () => {
  const request = { auth: { uid: 'u1', token: { auth_time: 980 } } };
  assert.equal(assertRecentAuth(request, 1000), 'u1');
});

test('recent auth rejects missing auth and stale or future auth_time', () => {
  for (const request of [
    { auth: null },
    { auth: { uid: 'u1', token: { auth_time: 600 } } },
    { auth: { uid: 'u1', token: { auth_time: 1100 } } },
  ]) {
    assert.throws(() => assertRecentAuth(request, 1000), HttpsError);
  }
});

test('shared project needs explicit transfer or delete and transfer target must be active', () => {
  const activeTargets = new Set(['member-a']);
  assert.throws(() => validateProjectDeletionChoice(true, undefined, activeTargets), /OWNED_PROJECTS_NEED_ACTION/);
  assert.throws(() => validateProjectDeletionChoice(true, { action: 'transfer', targetUid: 'removed-member' }, activeTargets), /INVALID_TRANSFER_TARGET/);
  assert.doesNotThrow(() => validateProjectDeletionChoice(true, { action: 'transfer', targetUid: 'member-a' }, activeTargets));
  assert.doesNotThrow(() => validateProjectDeletionChoice(true, { action: 'delete' }, activeTargets));
  assert.doesNotThrow(() => validateProjectDeletionChoice(false, undefined, activeTargets));
});

test('chat deletion anonymizes author fields and retains the message text', () => {
  assert.deepEqual(anonymizeChatMessagePatch(), {
    senderId: 'deleted-user', senderName: 'Deleted user', senderPhotoUrl: null,
  });
});


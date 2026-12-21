import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { after, before, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc, serverTimestamp, Timestamp, updateDoc } from 'firebase/firestore';

const projectId = 'demo-t2mna-rules';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules: readFileSync(resolve('..', 'firestore.rules'), 'utf8'),
    },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'projects/p1'), {
      createdByUserId: 'owner', status: 'published',
    });
    await setDoc(doc(db, 'projects/p1/members/owner'), { userId: 'owner' });
    await setDoc(doc(db, 'projects/p1/members/member'), { userId: 'member' });
    await setDoc(doc(db, 'projects/p1/messages/m1'), {
      id: 'm1', projectId: 'p1', senderId: 'member', senderName: 'Member',
      senderPhotoUrl: null, text: 'Hello team', type: 'text',
      createdAt: Timestamp.now(), deleted: false, deletedAt: null, replyToId: null,
    });
    await setDoc(doc(db, 'projects/p1/tasks/t1'), {
      projectId: 'p1', title: 'Task', description: '', type: 'task', priority: 'medium',
      status: 'todo', reporterId: 'owner', assigneeId: 'member', archivedAt: null,
    });
    await setDoc(doc(db, 'projects/p1/handoffs/h1'), {
      projectId: 'p1', initiatorId: 'member', receiverId: 'owner', type: 'leaveProject',
      title: 'Leave', description: 'Context', status: 'pending', relatedTaskIds: [],
      reason: null, respondedAt: null,
    });
    await setDoc(doc(db, 'projects/p2'), {
      createdByUserId: 'other-owner', status: 'published',
    });
    await setDoc(doc(db, 'projects/p1/meetings/m1'), {
      id: 'm1', projectId: 'p1', title: 'Planning', organizerId: 'owner',
      scheduledAt: Timestamp.fromDate(new Date(Date.now() + 3600_000)),
      durationMinutes: 30, participantIds: ['owner', 'member'],
      status: 'scheduled', meetingUrl: 'https://meet.google.com/abc-defg-hij',
      calendarEventId: 't2mna' + 'a'.repeat(40),
    });
  });
});

after(async () => env?.cleanup());

test('members can read project meetings; outsiders and signed-out users cannot', async () => {
  await assertSucceeds(getDoc(doc(env.authenticatedContext('member').firestore(), 'projects/p1/meetings/m1')));
  await assertFails(getDoc(doc(env.authenticatedContext('outsider').firestore(), 'projects/p1/meetings/m1')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'projects/p1/meetings/m1')));
  await assertFails(getDoc(doc(env.authenticatedContext('member').firestore(), 'projects/p2/meetings/m1')));
});

test('meeting creation is restricted to the authorized Cloud Function', async () => {
  const db = env.authenticatedContext('owner').firestore();
  await assertFails(setDoc(doc(db, 'projects/p1/meetings/forged'), {
    projectId: 'p1', title: 'Forged', organizerId: 'owner', status: 'scheduled',
    scheduledAt: Timestamp.fromDate(new Date(Date.now() + 3600_000)), durationMinutes: 30,
  }));
});

test('status updates are authorized and Google fields remain protected', async () => {
  const ownerDb = env.authenticatedContext('owner').firestore();
  const meeting = doc(ownerDb, 'projects/p1/meetings/m1');
  await assertSucceeds(updateDoc(meeting, { status: 'ongoing' }));
  await assertFails(updateDoc(meeting, { meetingUrl: 'https://attacker.example' }));
  await assertFails(updateDoc(meeting, { organizerId: 'attacker' }));
  await assertFails(updateDoc(meeting, { status: 'cancelled', googleCalendarEventId: 'forged' }));
});

test('organizer can update participants, terminal status cannot be rolled back', async () => {
  const organizerDb = env.authenticatedContext('owner').firestore();
  const meeting = doc(organizerDb, 'projects/p1/meetings/m1');
  await assertSucceeds(updateDoc(meeting, { participantIds: ['owner', 'member'] }));
  await assertSucceeds(updateDoc(meeting, { status: 'completed' }));
  await assertFails(updateDoc(meeting, { status: 'scheduled' }));
});

test('project members can read and create chat messages while outsiders cannot', async () => {
  const memberDb = env.authenticatedContext('member').firestore();
  await assertSucceeds(getDoc(doc(memberDb, 'projects/p1/messages/m1')));
  await assertFails(getDoc(doc(env.authenticatedContext('outsider').firestore(), 'projects/p1/messages/m1')));
  await assertSucceeds(setDoc(doc(memberDb, 'projects/p1/messages/m2'), {
    id: 'm2', projectId: 'p1', senderId: 'member', senderName: 'Member',
    senderPhotoUrl: null, text: 'A valid message', type: 'text',
    createdAt: serverTimestamp(), deleted: false, deletedAt: null, replyToId: null,
  }));
  await assertFails(setDoc(doc(env.authenticatedContext('outsider').firestore(), 'projects/p1/messages/outside'), {
    id: 'outside', projectId: 'p1', senderId: 'outsider', senderName: 'Outside',
    senderPhotoUrl: null, text: 'Not a member', type: 'text',
    createdAt: Timestamp.now(), deleted: false, deletedAt: null, replyToId: null,
  }));
});

test('chat rejects sender spoofing and invalid text lengths', async () => {
  const db = env.authenticatedContext('member').firestore();
  const payload = { id: 'm3', projectId: 'p1', senderId: 'owner', senderName: 'Forged', senderPhotoUrl: null, text: 'x', type: 'text', createdAt: Timestamp.now(), deleted: false, deletedAt: null, replyToId: null };
  await assertFails(setDoc(doc(db, 'projects/p1/messages/m3'), payload));
  await assertFails(setDoc(doc(db, 'projects/p1/messages/m4'), { ...payload, id: 'm4', senderId: 'member', text: '' }));
  await assertFails(setDoc(doc(db, 'projects/p1/messages/m5'), { ...payload, id: 'm5', senderId: 'member', text: 'x'.repeat(2001) }));
});

test('senders may soft-delete their messages; other members cannot, primary leader can moderate', async () => {
  const memberDb = env.authenticatedContext('member').firestore();
  await assertSucceeds(updateDoc(doc(memberDb, 'projects/p1/messages/m1'), { deleted: true, deletedAt: serverTimestamp(), text: '' }));
  await env.withSecurityRulesDisabled(async (context) => setDoc(doc(context.firestore(), 'projects/p1/messages/m6'), {
    id: 'm6', projectId: 'p1', senderId: 'owner', senderName: 'Owner', senderPhotoUrl: null, text: 'Owner message', type: 'text', createdAt: Timestamp.now(), deleted: false, deletedAt: null, replyToId: null,
  }));
  await assertFails(updateDoc(doc(memberDb, 'projects/p1/messages/m6'), { deleted: true, deletedAt: serverTimestamp(), text: '' }));
  await assertSucceeds(updateDoc(doc(env.authenticatedContext('owner').firestore(), 'projects/p1/messages/m6'), { deleted: true, deletedAt: serverTimestamp(), text: '' }));
  await assertFails(deleteDoc(doc(env.authenticatedContext('owner').firestore(), 'projects/p1/messages/m6')));
});

test('chat read state is isolated to the signed-in project member', async () => {
  const memberDb = env.authenticatedContext('member').firestore();
  await assertSucceeds(setDoc(doc(memberDb, 'projects/p1/chatReads/member'), { lastReadAt: serverTimestamp() }));
  await assertFails(setDoc(doc(memberDb, 'projects/p1/chatReads/owner'), { lastReadAt: serverTimestamp() }));
  await assertFails(setDoc(doc(env.authenticatedContext('outsider').firestore(), 'projects/p1/chatReads/outsider'), { lastReadAt: serverTimestamp() }));
  await assertFails(deleteDoc(doc(memberDb, 'projects/p1/chatReads/member')));
});

test('task manager can edit task content but cannot rewrite protected identity or status values', async () => {
  const db = env.authenticatedContext('owner').firestore();
  const task = doc(db, 'projects/p1/tasks/t1');
  await assertSucceeds(updateDoc(task, { title: 'Updated task' }));
  await assertFails(updateDoc(task, { reporterId: 'member' }));
  await assertFails(updateDoc(task, { projectId: 'p2' }));
  await assertFails(updateDoc(task, { status: 'invented' }));
});

test('task assignee cannot mutate identity fields and nonmember cannot be assigned', async () => {
  const memberDb = env.authenticatedContext('member').firestore();
  const task = doc(memberDb, 'projects/p1/tasks/t1');
  await assertFails(updateDoc(task, { reporterId: 'member' }));
  await assertFails(updateDoc(task, { status: 'done' }));
  const ownerDb = env.authenticatedContext('owner').firestore();
  await assertFails(setDoc(doc(ownerDb, 'projects/p1/tasks/t2'), {
    projectId: 'p1', title: 'Bad assignment', description: '', type: 'task', priority: 'medium',
    status: 'todo', reporterId: 'owner', assigneeId: 'outsider', dueDate: null,
    parentTaskId: null, archivedAt: null,
  }));
});

test('handoff response cannot change participants or task linkage', async () => {
  const ownerDb = env.authenticatedContext('owner').firestore();
  const handoff = doc(ownerDb, 'projects/p1/handoffs/h1');
  await assertFails(updateDoc(handoff, { status: 'accepted', receiverId: 'outsider' }));
  await assertSucceeds(updateDoc(handoff, { status: 'accepted' }));
  await assertFails(updateDoc(handoff, { status: 'rejected' }));
});

test('client cannot delete user records, projects, memberships, or authored tasks', async () => {
  const ownerDb = env.authenticatedContext('owner').firestore();
  await assertFails(deleteDoc(doc(ownerDb, 'users/owner')));
  await assertFails(deleteDoc(doc(ownerDb, 'projects/p1')));
  await assertFails(deleteDoc(doc(ownerDb, 'projects/p1/members/owner')));
  await assertFails(deleteDoc(doc(ownerDb, 'projects/p1/tasks/t1')));
  const memberDb = env.authenticatedContext('member').firestore();
  await assertFails(deleteDoc(doc(memberDb, 'projects/p1/members/member')));
});

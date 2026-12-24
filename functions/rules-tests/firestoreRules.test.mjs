import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { after, before, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, increment, query, setDoc, serverTimestamp, Timestamp, updateDoc, where, writeBatch } from 'firebase/firestore';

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
    await setDoc(doc(db, 'projects/p1/members/removed-member'), {
      userId: 'removed-member', status: 'removed',
    });
    await setDoc(doc(db, 'projects/p1/members/inactive-co-leader'), {
      userId: 'inactive-co-leader', status: 'left', leadershipRole: 'coLeader',
      permissions: { manageTasks: true, manageRecruitment: true },
    });
    await setDoc(doc(db, 'projects/p1/members/co-creator'), {
      userId: 'co-creator', leadershipRole: 'coLeader',
      permissions: { createMeetings: true },
    });
    await setDoc(doc(db, 'projects/p1/members/co-manager'), {
      userId: 'co-manager', leadershipRole: 'coLeader',
      permissions: { manageMeetings: true },
    });
    await setDoc(doc(db, 'projects/p1/members/co-task-assigner'), {
      userId: 'co-task-assigner', leadershipRole: 'coLeader',
      permissions: { assignTasks: true },
    });
    await setDoc(doc(db, 'projects/p1/members/co-no-meeting-permission'), {
      userId: 'co-no-meeting-permission', leadershipRole: 'coLeader',
      permissions: {},
    });
    await setDoc(doc(db, 'projects/p1/members/co-workspace-manager'), {
      userId: 'co-workspace-manager', leadershipRole: 'coLeader',
      permissions: {
        manageRoles: true, manageRecruitment: true, inviteMembers: true,
      },
    });
    await setDoc(doc(db, 'projects/p1/members/co-legacy-editor'), {
      userId: 'co-legacy-editor', leadershipRole: 'coLeader',
      permissions: { editProject: true, manageApplications: true },
    });
    await setDoc(doc(db, 'projects/p1/members/co-explicit-denial'), {
      userId: 'co-explicit-denial', leadershipRole: 'coLeader',
      permissions: {
        editProject: true, manageApplications: true,
        manageRoles: false, manageRecruitment: false, inviteMembers: false,
      },
    });
    await setDoc(doc(db, 'conversations/dm_alice_bob'), {
      id: 'dm_alice_bob', type: 'direct', participantIds: ['alice', 'bob'],
      participantNames: { alice: 'Alice', bob: 'Bob' }, participantPhotos: {},
      lastMessage: '', lastMessageSenderId: '', unreadCounts: { alice: 0, bob: 0 },
      createdAt: Timestamp.now(), updatedAt: Timestamp.now(),
    });
    await setDoc(doc(db, 'projects/p1/requiredRoles/flutter'), {
      id: 'flutter', title: 'Flutter Developer', totalSeats: 2,
      filledSeats: 0, filled: false,
    });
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
    await setDoc(doc(db, 'projects/active-public'), {
      createdByUserId: 'owner', status: 'active',
    });
    await setDoc(doc(db, 'projects/active-public/requiredRoles/flutter'), {
      title: 'Flutter Developer', totalSeats: 2, filledSeats: 0,
    });
    await setDoc(doc(db, 'projects/private-draft'), {
      createdByUserId: 'owner', status: 'draft',
    });
    await setDoc(doc(db, 'projects/private-draft/requiredRoles/flutter'), {
      title: 'Private role', totalSeats: 1, filledSeats: 0,
    });
    await setDoc(doc(db, 'projects/recruitment-legacy'), {
      createdByUserId: 'owner', status: 'published',
      recruitmentStatus: 'open', acceptingApplications: false,
    });
    await setDoc(doc(db, 'projects/recruitment-legacy/members/co-recruitment-toggle'), {
      userId: 'co-recruitment-toggle', leadershipRole: 'coLeader',
      permissions: { manageRecruitment: true },
    });
    await setDoc(doc(db, 'projects/completed-recruitment'), {
      createdByUserId: 'owner', status: 'completed',
      recruitmentStatus: 'closed', acceptingApplications: false,
    });
    await setDoc(doc(db, 'projects/lifecycle-enforcement'), {
      createdByUserId: 'owner', status: 'published',
      recruitmentStatus: 'open', acceptingApplications: true,
    });
    await setDoc(doc(db, 'projects/lifecycle-enforcement/members/owner'), {
      userId: 'owner', leadershipRole: 'leader',
    });
    await setDoc(doc(db, 'projects/archive-enforcement'), {
      createdByUserId: 'owner', status: 'published',
      recruitmentStatus: 'reopened', acceptingApplications: true,
    });
    await setDoc(doc(db, 'projects/archive-enforcement/members/owner'), {
      userId: 'owner', leadershipRole: 'leader',
    });
    await setDoc(doc(db, 'projects/completed-recruitment/members/co-recruitment-toggle'), {
      userId: 'co-recruitment-toggle', leadershipRole: 'coLeader',
      permissions: { manageRecruitment: true },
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

test('active projects are publicly discoverable while drafts remain private', async () => {
  const db = env.authenticatedContext('outsider').firestore();
  await assertSucceeds(getDoc(doc(db, 'projects/active-public')));
  await assertFails(getDoc(doc(db, 'projects/private-draft')));
  await assertSucceeds(getDoc(doc(db, 'projects/active-public/requiredRoles/flutter')));
  await assertFails(getDoc(doc(db, 'projects/private-draft/requiredRoles/flutter')));

  const discoverable = await assertSucceeds(getDocs(query(
    collection(db, 'projects'), where('status', 'in', ['published', 'active']),
  )));
  if (!discoverable.docs.some((project) => project.id === 'active-public')) {
    throw new Error('active project was not included in the public discovery query');
  }
});

test('direct conversations are readable and listable only by their two participants', async () => {
  const alice = env.authenticatedContext('alice').firestore();
  await assertSucceeds(getDoc(doc(alice, 'conversations/dm_alice_bob')));
  const rows = await assertSucceeds(getDocs(query(
    collection(alice, 'conversations'), where('participantIds', 'array-contains', 'alice'),
  )));
  if (rows.size !== 1) throw new Error(`expected one direct conversation, got ${rows.size}`);
  await assertFails(getDoc(doc(env.authenticatedContext('mallory').firestore(), 'conversations/dm_alice_bob')));
  // An own-UID query with no matching documents may safely return an empty
  // result. Querying a participant's conversation as an outsider must fail.
  const mallory = env.authenticatedContext('mallory').firestore();
  const emptyRows = await assertSucceeds(getDocs(query(
    collection(mallory, 'conversations'), where('participantIds', 'array-contains', 'mallory'),
  )));
  if (emptyRows.size !== 0) throw new Error('outsider unexpectedly matched a conversation');
  await assertFails(getDocs(query(
    collection(mallory, 'conversations'), where('participantIds', 'array-contains', 'alice'),
  )));
});

test('direct conversation creation requires two distinct deterministic participants', async () => {
  const db = env.authenticatedContext('carol').firestore();
  const valid = (id, participants) => ({
    id, type: 'direct', participantIds: participants,
    participantNames: { [participants[0]]: participants[0], [participants[1]]: participants[1] },
    participantPhotos: {}, lastMessage: '', lastMessageSenderId: '',
    unreadCounts: { [participants[0]]: 0, [participants[1]]: 0 },
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  await assertSucceeds(setDoc(doc(db, 'conversations/dm_carol_dan'), valid('dm_carol_dan', ['carol', 'dan'])));
  await assertFails(setDoc(doc(db, 'conversations/not-deterministic'), valid('not-deterministic', ['carol', 'dan'])));
  await assertFails(setDoc(doc(db, 'conversations/dm_carol_carol'), valid('dm_carol_carol', ['carol', 'carol'])));
  await assertFails(setDoc(doc(db, 'conversations/dm_carol_dan_extra'), valid('dm_carol_dan_extra', ['carol', 'dan', 'erin'])));
  await assertFails(setDoc(doc(env.authenticatedContext('outsider').firestore(), 'conversations/dm_carol_dan'), valid('dm_carol_dan', ['carol', 'dan'])));
});

test('direct messages validate sender and atomically advance unread metadata', async () => {
  const db = env.authenticatedContext('alice').firestore();
  const batch = writeBatch(db);
  batch.set(doc(db, 'conversations/dm_alice_bob/messages/msg-1'), {
    id: 'msg-1', conversationId: 'dm_alice_bob', senderId: 'alice',
    senderName: 'Alice', text: 'Hello', messageType: 'text', createdAt: serverTimestamp(),
  });
  batch.update(doc(db, 'conversations/dm_alice_bob'), {
    lastMessage: 'Hello', lastMessageSenderId: 'alice',
    lastMessageAt: serverTimestamp(), updatedAt: serverTimestamp(),
    'unreadCounts.bob': increment(1),
  });
  await assertSucceeds(batch.commit());
  await assertFails(setDoc(doc(db, 'conversations/dm_alice_bob/messages/spoofed'), {
    id: 'spoofed', conversationId: 'dm_alice_bob', senderId: 'bob',
    senderName: 'Bob', text: 'Forged sender', messageType: 'text', createdAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(db, 'conversations/dm_alice_bob/messages/outsider'), {
    id: 'outsider', conversationId: 'dm_alice_bob', senderId: 'mallory',
    senderName: 'Mallory', text: 'Unauthorized', messageType: 'text', createdAt: serverTimestamp(),
  }));
});

test('direct message history is immutable and read counts are participant-specific', async () => {
  const alice = env.authenticatedContext('alice').firestore();
  const message = doc(alice, 'conversations/dm_alice_bob/messages/msg-1');
  await assertFails(updateDoc(message, { text: 'edited' }));
  await assertFails(deleteDoc(message));
  await assertSucceeds(updateDoc(doc(alice, 'conversations/dm_alice_bob'), {
    'unreadCounts.alice': 0,
  }));
  await assertFails(updateDoc(doc(alice, 'conversations/dm_alice_bob'), {
    'unreadCounts.bob': 0,
  }));
  await assertSucceeds(setDoc(doc(alice, 'conversations/dm_alice_bob/participants/alice'), {
    unreadCount: 0, lastReadAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(alice, 'conversations/dm_alice_bob/participants/bob'), {
    unreadCount: 0, lastReadAt: serverTimestamp(),
  }));
});

test('applications enforce deterministic identity and the recruitment window for create and reapply', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const now = Date.now();
    await setDoc(doc(db, 'projects/window-open'), {
      createdByUserId: 'window-owner', status: 'published', totalOpenSeats: 2,
      recruitmentStatus: 'open',
      recruitmentOpensAt: Timestamp.fromDate(new Date(now - 60_000)),
      recruitmentDeadline: Timestamp.fromDate(new Date(now + 3_600_000)),
    });
    await setDoc(doc(db, 'projects/window-upcoming'), {
      createdByUserId: 'window-owner', status: 'published', totalOpenSeats: 2,
      recruitmentStatus: 'open',
      recruitmentOpensAt: Timestamp.fromDate(new Date(now + 3_600_000)),
      recruitmentDeadline: Timestamp.fromDate(new Date(now + 7_200_000)),
    });
    await setDoc(doc(db, 'projects/window-expired'), {
      createdByUserId: 'window-owner', status: 'published', totalOpenSeats: 2,
      recruitmentStatus: 'open',
      recruitmentOpensAt: Timestamp.fromDate(new Date(now - 7_200_000)),
      recruitmentDeadline: Timestamp.fromDate(new Date(now - 60_000)),
    });
    await setDoc(doc(db, 'projects/window-closed'), {
      createdByUserId: 'window-owner', status: 'published', totalOpenSeats: 2,
      recruitmentStatus: 'closed',
    });
    await setDoc(doc(db, 'projects/window-role'), {
      createdByUserId: 'window-owner', status: 'published', totalOpenSeats: 3,
      recruitmentStatus: 'open',
    });
    await setDoc(doc(db, 'projects/window-role/requiredRoles/flutter'), {
      title: 'Flutter Developer', totalSeats: 2, filledSeats: 0,
    });
    await setDoc(doc(db, 'projects/window-role/requiredRoles/full'), {
      title: 'QA Engineer', totalSeats: 1, filledSeats: 1,
    });
    await setDoc(doc(db, 'applications/window-closed_applicant'), {
      projectId: 'window-closed', applicantId: 'applicant', status: 'rejected',
    });
  });

  const applicantDb = env.authenticatedContext('applicant').firestore();
  await assertSucceeds(setDoc(doc(applicantDb, 'applications/window-open_applicant'), {
    projectId: 'window-open', applicantId: 'applicant', status: 'pending',
  }));
  await assertFails(setDoc(doc(applicantDb, 'applications/arbitrary-id'), {
    projectId: 'window-open', applicantId: 'applicant', status: 'pending',
  }));
  await assertFails(setDoc(doc(applicantDb, 'applications/window-upcoming_applicant'), {
    projectId: 'window-upcoming', applicantId: 'applicant', status: 'pending',
  }));
  await assertFails(setDoc(doc(applicantDb, 'applications/window-expired_applicant'), {
    projectId: 'window-expired', applicantId: 'applicant', status: 'pending',
  }));
  await assertFails(updateDoc(doc(applicantDb, 'applications/window-closed_applicant'), {
    status: 'pending',
  }));
  await assertSucceeds(setDoc(doc(applicantDb, 'applications/window-role_applicant'), {
    projectId: 'window-role', applicantId: 'applicant', status: 'pending',
    roleId: 'flutter', roleTitle: 'Flutter Developer',
  }));
  const fullRoleApplicantDb = env.authenticatedContext('applicant-full').firestore();
  await assertFails(setDoc(doc(fullRoleApplicantDb, 'applications/window-role_applicant-full'), {
    projectId: 'window-role', applicantId: 'applicant-full', status: 'pending',
    roleId: 'full', roleTitle: 'QA Engineer',
  }));
  const missingRoleApplicantDb = env.authenticatedContext('applicant-missing').firestore();
  await assertFails(setDoc(doc(missingRoleApplicantDb, 'applications/window-role_applicant-missing'), {
    projectId: 'window-role', applicantId: 'applicant-missing', status: 'pending',
    roleId: 'missing', roleTitle: 'Flutter Developer',
  }));
  const mismatchedRoleApplicantDb = env.authenticatedContext('applicant-mismatch').firestore();
  await assertFails(setDoc(doc(mismatchedRoleApplicantDb, 'applications/window-role_applicant-mismatch'), {
    projectId: 'window-role', applicantId: 'applicant-mismatch', status: 'pending',
    roleId: 'flutter', roleTitle: 'QA Engineer',
  }));
});

test('application review is one-way, limited to accepted or rejected, and restricted to reviewers', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'applications/review-applicant'), {
      projectId: 'p1', applicantId: 'review-applicant', status: 'pending',
      roleId: 'flutter', roleTitle: 'Flutter Developer',
    });
  });

  const ownerDb = env.authenticatedContext('owner').firestore();
  const application = doc(ownerDb, 'applications/review-applicant');
  await assertFails(updateDoc(application, { status: 'approved', reviewedAt: serverTimestamp() }));
  await assertFails(updateDoc(application, { status: 'accepted' }));
  await assertFails(updateDoc(application, { status: 'accepted', reviewedAt: serverTimestamp(), applicantId: 'owner' }));
  // Acceptance without its membership, project counter, and role counter must
  // fail, even when the caller has permission to review applications.
  await assertFails(updateDoc(application, { status: 'accepted', reviewedAt: serverTimestamp() }));
  const acceptance = writeBatch(ownerDb);
  acceptance.set(doc(ownerDb, 'projects/p1/members/review-applicant'), {
    userId: 'review-applicant', role: 'Flutter Developer', roleId: 'flutter',
    leadershipRole: 'member', permissions: {}, joinedAt: serverTimestamp(),
  });
  acceptance.update(doc(ownerDb, 'projects/p1/requiredRoles/flutter'), {
    filledSeats: 1, filled: false,
  });
  acceptance.update(doc(ownerDb, 'projects/p1'), {
    activeMembers: 2, updatedAt: serverTimestamp(),
  });
  acceptance.update(application, { status: 'accepted', reviewedAt: serverTimestamp() });
  await assertSucceeds(acceptance.commit());
  await assertFails(updateDoc(application, { status: 'rejected', reviewedAt: serverTimestamp() }));

  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'projects/p1/requiredRoles/full'), {
      id: 'full', title: 'QA Engineer', totalSeats: 1, filledSeats: 1,
    });
    await setDoc(doc(db, 'applications/review-full-role'), {
      projectId: 'p1', applicantId: 'review-full-role', status: 'pending',
      roleId: 'full', roleTitle: 'QA Engineer',
    });
  });
  const fullRoleAcceptance = writeBatch(ownerDb);
  fullRoleAcceptance.set(doc(ownerDb, 'projects/p1/members/review-full-role'), {
    userId: 'review-full-role', role: 'QA Engineer', roleId: 'full',
    leadershipRole: 'member', permissions: {}, joinedAt: serverTimestamp(),
  });
  fullRoleAcceptance.update(doc(ownerDb, 'projects/p1/requiredRoles/full'), {
    filledSeats: 2, filled: true,
  });
  fullRoleAcceptance.update(doc(ownerDb, 'projects/p1'), { activeMembers: 3 });
  fullRoleAcceptance.update(doc(ownerDb, 'applications/review-full-role'), {
    status: 'accepted', reviewedAt: serverTimestamp(),
  });
  await assertFails(fullRoleAcceptance.commit());

  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'projects/p1/members/already-member'), {
      userId: 'already-member', role: 'Member',
    });
    await setDoc(doc(context.firestore(), 'applications/review-existing-member'), {
      projectId: 'p1', applicantId: 'already-member', status: 'pending',
      roleId: 'flutter', roleTitle: 'Flutter Developer',
    });
  });
  const existingMemberAcceptance = writeBatch(ownerDb);
  existingMemberAcceptance.set(doc(ownerDb, 'projects/p1/members/already-member'), {
    userId: 'already-member', role: 'Flutter Developer', roleId: 'flutter',
    leadershipRole: 'member', permissions: {}, joinedAt: serverTimestamp(),
  });
  existingMemberAcceptance.update(doc(ownerDb, 'projects/p1/requiredRoles/flutter'), {
    filledSeats: 2, filled: true,
  });
  existingMemberAcceptance.update(doc(ownerDb, 'projects/p1'), { activeMembers: 3 });
  existingMemberAcceptance.update(doc(ownerDb, 'applications/review-existing-member'), {
    status: 'accepted', reviewedAt: serverTimestamp(),
  });
  await assertFails(existingMemberAcceptance.commit());

  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'projects/p-no-seats'), {
      createdByUserId: 'owner', status: 'published', activeMembers: 1,
      totalOpenSeats: 0,
    });
    await setDoc(doc(db, 'projects/p-no-seats/members/owner'), { userId: 'owner' });
    await setDoc(doc(db, 'applications/review-no-seats'), {
      projectId: 'p-no-seats', applicantId: 'review-no-seats', status: 'pending',
      roleTitle: 'Member',
    });
  });
  const noSeatsAcceptance = writeBatch(ownerDb);
  noSeatsAcceptance.set(doc(ownerDb, 'projects/p-no-seats/members/review-no-seats'), {
    userId: 'review-no-seats', role: 'Member', leadershipRole: 'member',
    permissions: {}, joinedAt: serverTimestamp(),
  });
  noSeatsAcceptance.update(doc(ownerDb, 'projects/p-no-seats'), { activeMembers: 2 });
  noSeatsAcceptance.update(doc(ownerDb, 'applications/review-no-seats'), {
    status: 'accepted', reviewedAt: serverTimestamp(),
  });
  await assertFails(noSeatsAcceptance.commit());

  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'applications/review-co-leader'), {
      projectId: 'p1', applicantId: 'review-co-leader', status: 'pending',
      roleId: 'flutter', roleTitle: 'Flutter Developer',
    });
  });
  const permittedCoLeaderDb = env.authenticatedContext('co-legacy-editor').firestore();
  await assertSucceeds(updateDoc(doc(permittedCoLeaderDb, 'applications/review-co-leader'), {
    status: 'rejected', reviewedAt: serverTimestamp(),
  }));

  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'applications/review-outsider'), {
      projectId: 'p1', applicantId: 'review-outsider', status: 'pending',
      roleId: 'flutter', roleTitle: 'Flutter Developer',
    });
  });
  const outsiderDb = env.authenticatedContext('member').firestore();
  await assertFails(updateDoc(doc(outsiderDb, 'applications/review-outsider'), {
    status: 'accepted', reviewedAt: serverTimestamp(),
  }));
});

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

test('co-leader meeting creation and management require their explicit permissions', async () => {
  const validMeeting = (id, organizerId) => ({
    id, projectId: 'p1', title: 'Planning', agenda: '',
    scheduledAt: Timestamp.fromDate(new Date(Date.now() + 3600_000)),
    durationMinutes: 30, organizerId, organizerName: 'Co-leader',
    meetingType: 'general', meetingUrl: '', participantIds: [organizerId],
    status: 'scheduled', calendarEventId: 't2mna' + 'b'.repeat(40),
    googleCalendarId: 'primary', organizerGoogleEmail: 'co@example.com',
    conferenceStatus: 'pending', calendarSyncStatus: 'creating',
    operationLeaseOwner: 'lease', operationLeaseUntil: Timestamp.fromDate(new Date(Date.now() + 60_000)),
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  const allowedDb = env.authenticatedContext('co-creator').firestore();
  await assertSucceeds(setDoc(
    doc(allowedDb, 'projects/p1/meetings/co-created'),
    validMeeting('co-created', 'co-creator'),
  ));
  const deniedDb = env.authenticatedContext('co-no-meeting-permission').firestore();
  await assertFails(setDoc(
    doc(deniedDb, 'projects/p1/meetings/co-denied'),
    validMeeting('co-denied', 'co-no-meeting-permission'),
  ));

  const managerDb = env.authenticatedContext('co-manager').firestore();
  const meeting = doc(managerDb, 'projects/p1/meetings/m1');
  await assertSucceeds(updateDoc(meeting, { status: 'ongoing' }));
  await assertFails(updateDoc(meeting, { meetingUrl: 'https://meet.google.com/forged' }));
});

test('workspace role, recruitment, and invite permissions are isolated', async () => {
  const authorized = env.authenticatedContext('co-workspace-manager').firestore();
  await assertSucceeds(updateDoc(doc(authorized, 'projects/p1'), {
    recruitmentStatus: 'paused', acceptingApplications: false,
    recruitmentDeadline: Timestamp.fromDate(new Date(Date.now() + 86_400_000)),
    updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(authorized, 'projects/p1/requiredRoles/backend'), {
    id: 'backend', title: 'Backend Developer', totalSeats: 1,
    filledSeats: 0, filled: false,
  }));
  // Role create, edits, and deletion use trusted transactions so seat totals,
  // pending applications, and active memberships participate atomically.
  await assertFails(updateDoc(doc(authorized, 'projects/p1/requiredRoles/backend'), {
    title: 'Renamed Backend Role', totalSeats: 0,
  }));
  await assertFails(deleteDoc(doc(authorized, 'projects/p1/requiredRoles/backend')));
  await assertFails(updateDoc(doc(authorized, 'projects/p1'), {
    totalOpenSeats: 1, updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(setDoc(doc(authorized, 'projects/p1/invitations/invite-1'), {
    projectId: 'p1', createdBy: 'co-workspace-manager', status: 'pending',
    usedCount: 0,
  }));
  await assertSucceeds(updateDoc(doc(authorized, 'projects/p1/invitations/invite-1'), {
    status: 'revoked', revokedAt: serverTimestamp(), revokedBy: 'co-workspace-manager',
  }));

  const denied = env.authenticatedContext('co-no-meeting-permission').firestore();
  await assertFails(updateDoc(doc(denied, 'projects/p1'), {
    recruitmentStatus: 'closed', updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(denied, 'projects/p1/requiredRoles/forged'), {
    id: 'forged', title: 'Forged Role', totalSeats: 1, filledSeats: 0,
  }));
  await assertFails(setDoc(doc(denied, 'projects/p1/invitations/forged'), {
    projectId: 'p1', createdBy: 'co-no-meeting-permission', status: 'pending',
    usedCount: 0,
  }));

  const explicitDenied = env.authenticatedContext('co-explicit-denial').firestore();
  await assertFails(updateDoc(doc(explicitDenied, 'projects/p1'), {
    recruitmentStatus: 'closed', updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(explicitDenied, 'projects/p1/requiredRoles/denied'), {
    id: 'denied', title: 'Denied Role', totalSeats: 1, filledSeats: 0,
  }));
  await assertFails(setDoc(doc(explicitDenied, 'projects/p1/invitations/denied'), {
    projectId: 'p1', createdBy: 'co-explicit-denial', status: 'pending',
    usedCount: 0,
  }));

  // Legacy grants remain effective only when the corresponding new grant is
  // absent; an explicitly stored false is an intentional denial.
  const legacy = env.authenticatedContext('co-legacy-editor').firestore();
  await assertSucceeds(updateDoc(doc(legacy, 'projects/p1'), {
    recruitmentStatus: 'open', acceptingApplications: true,
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(setDoc(doc(legacy, 'projects/p1/invitations/legacy'), {
    projectId: 'p1', createdBy: 'co-legacy-editor', status: 'pending',
    usedCount: 0,
  }));
  await assertFails(setDoc(doc(legacy, 'projects/p1/requiredRoles/legacy'), {
    id: 'legacy', title: 'Legacy Role', totalSeats: 1, filledSeats: 0,
  }));
});

test('initial project creation can atomically create its owner and role documents', async () => {
  const db = env.authenticatedContext('new-owner').firestore();
  const batch = writeBatch(db);
  batch.set(doc(db, 'projects/new-project'), {
    createdByUserId: 'new-owner', status: 'draft', totalOpenSeats: 1,
  });
  batch.set(doc(db, 'projects/new-project/members/new-owner'), {
    userId: 'new-owner', role: 'leader', leadershipRole: 'leader',
    permissions: {},
  });
  batch.set(doc(db, 'projects/new-project/requiredRoles/flutter'), {
    id: 'flutter', title: 'Flutter Developer', totalSeats: 1,
    filledSeats: 0, filled: false,
  });
  await assertSucceeds(batch.commit());

  await assertFails(setDoc(doc(db, 'projects/new-project/requiredRoles/backend'), {
    id: 'backend', title: 'Backend Developer', totalSeats: 1,
    filledSeats: 0, filled: false,
  }));
});

test('recruitment status and legacy accepting flag must change together', async () => {
  const db = env.authenticatedContext('co-recruitment-toggle').firestore();
  const project = doc(db, 'projects/recruitment-legacy');

  await assertFails(updateDoc(project, {
    recruitmentStatus: 'open', acceptingApplications: false,
    updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(project, {
    recruitmentStatus: 'paused', acceptingApplications: true,
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(project, {
    recruitmentStatus: 'open', acceptingApplications: true,
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(project, {
    recruitmentStatus: 'paused', acceptingApplications: false,
    updatedAt: serverTimestamp(),
  }));

  const completedProject = doc(db, 'projects/completed-recruitment');
  await assertFails(updateDoc(completedProject, {
    recruitmentStatus: 'open', acceptingApplications: true,
    updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(completedProject, {
    recruitmentStatus: 'closed', acceptingApplications: false,
    updatedAt: serverTimestamp(),
  }));
});

test('completion and archiving atomically close recruitment at the Firestore boundary', async () => {
  const ownerDb = env.authenticatedContext('owner').firestore();
  const project = doc(ownerDb, 'projects/lifecycle-enforcement');

  // A direct status-only update must not leave the original open recruitment
  // fields in place. The app datasource writes all three fields atomically.
  await assertFails(updateDoc(project, { status: 'completed' }));
  await assertSucceeds(updateDoc(project, {
    status: 'completed', recruitmentStatus: 'closed', acceptingApplications: false,
  }));
  await assertFails(updateDoc(project, {
    recruitmentStatus: 'open', acceptingApplications: true,
  }));
  await assertSucceeds(updateDoc(project, { status: 'archived' }));
  await assertFails(updateDoc(project, {
    recruitmentStatus: 'reopened', acceptingApplications: true,
  }));

  const archiveProject = doc(ownerDb, 'projects/archive-enforcement');
  await assertFails(updateDoc(archiveProject, { status: 'archived' }));
  await assertSucceeds(updateDoc(archiveProject, {
    status: 'archived', recruitmentStatus: 'closed', acceptingApplications: false,
  }));
});

test('completed projects cannot return to an active lifecycle state', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'projects/terminal-completion'), {
      createdByUserId: 'owner', status: 'completed',
      recruitmentStatus: 'closed', acceptingApplications: false,
    });
    await setDoc(doc(db, 'projects/terminal-completion/members/owner'), {
      userId: 'owner', leadershipRole: 'leader',
    });
  });

  const ownerDb = env.authenticatedContext('owner').firestore();
  const project = doc(ownerDb, 'projects/terminal-completion');
  await assertFails(updateDoc(project, {
    status: 'active', recruitmentStatus: 'closed', acceptingApplications: false,
  }));
  await assertFails(updateDoc(project, {
    status: 'published', recruitmentStatus: 'open', acceptingApplications: true,
  }));
  await assertSucceeds(updateDoc(project, {
    projectName: 'Archived history remains editable',
  }));
  await assertSucceeds(updateDoc(project, {
    status: 'archived', recruitmentStatus: 'closed', acceptingApplications: false,
  }));
});

test('non-members cannot change project role or recruitment data', async () => {
  const outsider = env.authenticatedContext('outsider').firestore();
  await assertFails(updateDoc(doc(outsider, 'projects/p1'), {
    recruitmentStatus: 'paused', updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(outsider, 'projects/p1/requiredRoles/outsider'), {
    id: 'outsider', title: 'Outsider Role', totalSeats: 1,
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

test('removed and left memberships do not grant ongoing project access or co-leader permissions', async () => {
  const removedDb = env.authenticatedContext('removed-member').firestore();
  await assertFails(getDoc(doc(removedDb, 'projects/p1/tasks/t1')));
  await assertFails(getDocs(collection(removedDb, 'projects/p1/tasks')));
  await assertFails(setDoc(doc(removedDb, 'projects/p1/messages/removed-message'), {
    id: 'removed-message', projectId: 'p1', senderId: 'removed-member',
    senderName: 'Removed', text: 'No longer a member', type: 'text',
    createdAt: Timestamp.now(), deleted: false, deletedAt: null, replyToId: null,
  }));

  const leftCoLeader = env.authenticatedContext('inactive-co-leader').firestore();
  await assertFails(updateDoc(doc(leftCoLeader, 'projects/p1'), {
    recruitmentStatus: 'paused', acceptingApplications: false,
  }));
  await assertFails(setDoc(doc(leftCoLeader, 'projects/p1/tasks/unauthorized-task'), {
    projectId: 'p1', title: 'Unauthorized task', description: '', type: 'task',
    priority: 'medium', status: 'todo', reporterId: 'inactive-co-leader',
    assigneeId: 'member', dueDate: null, parentTaskId: null, archivedAt: null,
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

  await assertFails(setDoc(doc(ownerDb, 'projects/p1/tasks/t3'), {
    projectId: 'p1', title: 'Removed assignee', description: '', type: 'task', priority: 'medium',
    status: 'todo', reporterId: 'owner', assigneeId: 'removed-member', dueDate: null,
    parentTaskId: null, archivedAt: null,
  }));
  await assertFails(setDoc(doc(ownerDb, 'projects/p1/tasks/t4'), {
    projectId: 'p1', title: 'Former co-leader assignee', description: '', type: 'task', priority: 'medium',
    status: 'todo', reporterId: 'owner', assigneeId: 'inactive-co-leader', dueDate: null,
    parentTaskId: null, archivedAt: null,
  }));
});

test('task assignee cannot reopen an approved completed task', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'projects/p1/tasks/completed-task'), {
      projectId: 'p1', title: 'Completed task', description: '', type: 'task',
      priority: 'medium', status: 'done', reporterId: 'owner',
      assigneeId: 'member', archivedAt: null,
    });
  });

  const memberDb = env.authenticatedContext('member').firestore();
  const task = doc(memberDb, 'projects/p1/tasks/completed-task');
  await assertFails(updateDoc(task, { status: 'inProgress', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(task, { status: 'todo', updatedAt: serverTimestamp() }));
});

test('assignTasks permission allows reassignment only, and only to active members', async () => {
  const taskId = 'assignment-only-task';
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), `projects/p1/tasks/${taskId}`), {
      projectId: 'p1', title: 'Assignment-only task', description: '', type: 'task',
      priority: 'medium', status: 'todo', reporterId: 'owner',
      assigneeId: 'member', archivedAt: null,
    });
  });
  const assignerDb = env.authenticatedContext('co-task-assigner').firestore();
  const task = doc(assignerDb, `projects/p1/tasks/${taskId}`);
  await assertSucceeds(updateDoc(task, {
    assigneeId: 'owner', updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(task, {
    title: 'Changed by assignment-only co-leader',
  }));
  await assertFails(updateDoc(task, {
    assigneeId: 'removed-member', updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(task, {
    assigneeId: 'outsider', updatedAt: serverTimestamp(),
  }));
});

test('task assignee can enter review only with an atomic pending evidence submission', async () => {
  const memberDb = env.authenticatedContext('member').firestore();
  const task = doc(memberDb, 'projects/p1/tasks/t1');
  const submissionId = 'submission-valid-request-001';
  const submission = doc(memberDb, `projects/p1/tasks/t1/submissions/${submissionId}`);

  // A status-only transition must not strand a task in review without evidence.
  await assertFails(updateDoc(task, {
    status: 'inReview', latestSubmissionId: submissionId,
  }));

  // Creating a pending record without moving the task atomically is also denied.
  await assertFails(setDoc(submission, {
    submittedBy: 'member', notes: 'Completed', attachments: [], status: 'pending',
  }));

  const batch = writeBatch(memberDb);
  batch.set(submission, {
    submittedBy: 'member', notes: 'Completed', attachments: [], status: 'pending',
  });
  batch.update(task, {
    status: 'inReview', latestSubmissionId: submissionId, updatedAt: serverTimestamp(),
  });
  await assertSucceeds(batch.commit());

  const spoofBatch = writeBatch(memberDb);
  spoofBatch.set(doc(memberDb, 'projects/p1/tasks/t1/submissions/spoofed-submission'), {
    submittedBy: 'outsider', notes: 'Completed', attachments: [], status: 'pending',
  });
  spoofBatch.update(task, {
    status: 'inReview', latestSubmissionId: 'spoofed-submission', updatedAt: serverTimestamp(),
  });
  await assertFails(spoofBatch.commit());
});

test('task review result and task lifecycle must be committed atomically', async () => {
  const taskId = 'review-approval-task';
  const submissionId = 'review-approval-submission';
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, `projects/p1/tasks/${taskId}`), {
      projectId: 'p1', title: 'Review task', description: '', type: 'task',
      priority: 'medium', status: 'inReview', reporterId: 'owner',
      assigneeId: 'member', archivedAt: null, latestSubmissionId: submissionId,
    });
    await setDoc(doc(db, `projects/p1/tasks/${taskId}/submissions/${submissionId}`), {
      submittedBy: 'member', notes: 'Evidence attached', attachments: [], status: 'pending',
    });
  });

  const ownerDb = env.authenticatedContext('owner').firestore();
  const task = doc(ownerDb, `projects/p1/tasks/${taskId}`);
  const submission = doc(ownerDb, `projects/p1/tasks/${taskId}/submissions/${submissionId}`);
  const update = {
    status: 'approved', reviewedBy: 'owner', reviewedAt: serverTimestamp(),
    reviewComment: null,
  };

  // The result cannot be written on its own while the task remains in review.
  await assertFails(updateDoc(submission, update));

  const approvalBatch = writeBatch(ownerDb);
  approvalBatch.update(submission, update);
  approvalBatch.update(task, { status: 'done', updatedAt: serverTimestamp() });
  await assertSucceeds(approvalBatch.commit());

  const changesTaskId = 'review-changes-task';
  const changesSubmissionId = 'review-changes-submission';
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, `projects/p1/tasks/${changesTaskId}`), {
      projectId: 'p1', title: 'Changes task', description: '', type: 'task',
      priority: 'medium', status: 'inReview', reporterId: 'owner',
      assigneeId: 'member', archivedAt: null, latestSubmissionId: changesSubmissionId,
    });
    await setDoc(doc(db, `projects/p1/tasks/${changesTaskId}/submissions/${changesSubmissionId}`), {
      submittedBy: 'member', notes: 'Evidence attached', attachments: [], status: 'pending',
    });
  });

  const changesTask = doc(ownerDb, `projects/p1/tasks/${changesTaskId}`);
  const changesSubmission = doc(ownerDb, `projects/p1/tasks/${changesTaskId}/submissions/${changesSubmissionId}`);
  const changesBatch = writeBatch(ownerDb);
  changesBatch.update(changesSubmission, {
    status: 'changesRequested', reviewedBy: 'owner', reviewedAt: serverTimestamp(),
    reviewComment: 'Please add the test output.',
  });
  changesBatch.update(changesTask, { status: 'inProgress', updatedAt: serverTimestamp() });
  await assertSucceeds(changesBatch.commit());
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

test('CV metadata is private by default and controlled only by its owner', async () => {
  const owner = env.authenticatedContext('cv-owner').firestore();
  const visitor = env.authenticatedContext('cv-visitor').firestore();
  const ref = doc(owner, 'cvAccess/cv-owner');
  const data = { fileId: 'file_1', name: 'resume.pdf', visibility: 'private', updatedAt: serverTimestamp() };
  await assertSucceeds(setDoc(ref, data));
  await assertSucceeds(getDoc(ref));
  await assertFails(getDoc(doc(visitor, 'cvAccess/cv-owner')));
  await assertFails(setDoc(doc(visitor, 'cvAccess/cv-owner'), { ...data, visibility: 'members' }));
  await assertFails(updateDoc(ref, { visibility: 'public', updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, { visibility: 'members', updatedAt: serverTimestamp() }));
  await assertSucceeds(getDoc(doc(visitor, 'cvAccess/cv-owner')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'cvAccess/cv-owner')));
});

test('notification preferences reject other users and invalid values', async () => {
  const owner = env.authenticatedContext('pref-owner').firestore();
  const other = env.authenticatedContext('pref-other').firestore();
  const data = { pushEnabled: true, applicants: true, tasks: false, meetings: true, team: true, updatedAt: serverTimestamp() };
  await assertSucceeds(setDoc(doc(owner, 'notificationPreferences/pref-owner'), data));
  await assertFails(getDoc(doc(other, 'notificationPreferences/pref-owner')));
  await assertFails(setDoc(doc(other, 'notificationPreferences/pref-owner'), data));
  await assertFails(updateDoc(doc(owner, 'notificationPreferences/pref-owner'), { tasks: 'false', updatedAt: serverTimestamp() }));
});

import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const projectId = process.env.GCLOUD_PROJECT ?? process.env.FIREBASE_PROJECT_ID ?? '';
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST ?? '';
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST ?? '';
const allowedHost = (value) => /^(localhost|127\.0\.0\.1|\[::1\]):\d+$/.test(value);

if (!projectId.startsWith('demo-') || !allowedHost(authHost) || !allowedHost(firestoreHost)) {
  throw new Error('Refusing to seed: use a demo-* project and local Auth/Firestore emulator endpoints only.');
}

const app = initializeApp({ projectId }, 'teamna-emulator-seed');
const auth = getAuth(app);
const db = getFirestore(app);
const accounts = [
  { email: 'leader@teamna.test', password: 'TeamnaDemo!123', displayName: 'Mariam Hassan', role: 'leader' },
  { email: 'member@teamna.test', password: 'TeamnaDemo!123', displayName: 'Omar Adel', role: 'member' },
];

async function account(spec) {
  try {
    return await auth.getUserByEmail(spec.email);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
    return auth.createUser({ email: spec.email, password: spec.password, displayName: spec.displayName, emailVerified: true });
  }
}

try {
  const [leader, member] = await Promise.all(accounts.map(account));
  const now = Timestamp.now();
  const projects = [
    ['p-solar', 'SolarShare', 'Help neighborhoods coordinate rooftop solar.', ['Flutter', 'Firebase'], 'active'],
    ['p-clinic', 'ClinicFlow', 'Make clinic intake easier for patients and staff.', ['React', 'Node.js'], 'published'],
    ['p-campus', 'CampusCart', 'A campus marketplace with trusted student sellers.', ['Flutter', 'Firestore'], 'published'],
    ['p-greens', 'GreenRoute', 'Plan low-carbon routes around the city.', ['Maps', 'TypeScript'], 'published'],
    ['p-study', 'StudyCircle', 'Match learners into small accountability groups.', ['Flutter', 'Python'], 'published'],
  ];
  const batch = db.batch();
  for (const spec of accounts) {
    const user = spec.role === 'leader' ? leader : member;
    batch.set(db.collection('users').doc(user.uid), {
      uid: user.uid, id: user.uid, email: spec.email, name: spec.displayName,
      displayName: spec.displayName, firstName: spec.displayName.split(' ')[0],
      lastName: spec.displayName.split(' ').slice(1).join(' '), bio: 'Demo Teamna collaborator',
      skills: ['Product thinking', 'Communication'], track: 'Software Development',
      createdAt: now, updatedAt: now,
    }, { merge: true });
  }

  for (let i = 0; i < projects.length; i++) {
    const [id, name, problemStatement, techStack, status] = projects[i];
    const ref = db.collection('projects').doc(id);
    const owner = i === 1 || i === 3 ? member : leader;
    const collaborator = owner.uid === leader.uid ? member : leader;
    batch.set(ref, {
      id, projectName: name, projectUrl: `https://example.test/${id}`,
      problemStatement, domainId: ['climate', 'health', 'education', 'civic', 'education'][i],
      status, recruitmentStatus: status === 'active' ? 'paused' : 'open',
      allowFriendInvites: true, createdByUserId: owner.uid, createdAt: now,
      updatedAt: now, techStack, selectedTrackIds: ['software'], activeMembers: 2,
      totalOpenSeats: 2, commitment: { durationType: 'weeks', durationWeeks: 12,
        requireExitHandoff: true, term: 'Fall 2026', weeklyHours: 5 },
    });
    batch.set(ref.collection('members').doc(owner.uid), {
      userId: owner.uid, role: 'Project Lead', leadershipRole: 'leader', joinedAt: now,
      permissions: { manageTasks: true, assignTasks: true, manageApplications: true, editProject: true, manageMembers: true },
    });
    batch.set(ref.collection('members').doc(collaborator.uid), {
      userId: collaborator.uid, role: 'Developer', leadershipRole: 'member', joinedAt: now,
      permissions: {},
    });
    batch.set(ref.collection('requiredRoles').doc('role-developer'), {
      title: 'Frontend Developer', subtitle: 'Build accessible product experiences',
      category: 'engineering', totalSeats: 3, filledSeats: 2,
    });
    const applicant = i % 2 ? leader : member;
    batch.set(db.collection('applications').doc(`app-${id}`), {
      id: `app-${id}`, projectId: id, applicantId: applicant.uid,
      applicantName: applicant.displayName, roleId: 'role-developer',
      roleTitle: 'Frontend Developer', status: i % 2 ? 'pending' : 'accepted',
      createdAt: now, updatedAt: now,
    });
  }
  await batch.commit();

  for (const [projectId, title, status, assignee] of [
    ['p-solar', 'Map the pilot rooftops', 'todo', member],
    ['p-solar', 'Review the onboarding flow', 'inProgress', leader],
    ['p-solar', 'Confirm utility data access', 'blocked', member],
    ['p-solar', 'Prepare the first demo', 'done', leader],
    ['p-campus', 'Draft seller verification rules', 'inReview', member],
  ]) {
    const reporter = leader;
    await db.collection('projects').doc(projectId).collection('tasks').add({
      projectId, title, description: 'Seeded emulator task for UI review.', status,
      assigneeId: assignee.uid, assigneeIds: [assignee.uid], assigneeName: assignee.displayName,
      reporterId: reporter.uid, createdBy: reporter.uid, updatedBy: reporter.uid,
      updatedByName: reporter.displayName, category: 'Product', blockerReason: '',
      archivedAt: null, isArchived: false, dueDate: Timestamp.fromDate(new Date(Date.now() + 7 * 86400000)),
      createdAt: now, updatedAt: now,
    });
  }
  const chat = db.collection('projects').doc('p-solar').collection('messages');
  for (const [sender, text] of [[leader, 'Welcome! Let’s review the pilot plan.'], [member, 'I have the first map draft ready.'], [leader, 'Great, I added a task for the rooftop review.']]) {
    await chat.add({ id: `seed-${sender.uid}-${text.length}`, projectId: 'p-solar', senderId: sender.uid,
      senderName: sender.displayName, senderPhotoUrl: null, text, type: 'text',
      createdAt: Timestamp.fromDate(new Date(Date.now() - (3 - text.length % 3) * 60000)), deleted: false, deletedAt: null });
  }
  await db.collection('projects').doc('p-solar').collection('meetings').doc('seed-weekly-sync').set({
    id: 'seed-weekly-sync', projectId: 'p-solar', title: 'SolarShare weekly sync',
    agenda: 'Pilot map, blockers, and next steps', scheduledAt: Timestamp.fromDate(new Date(Date.now() + 86400000)),
    durationMinutes: 30, organizerId: leader.uid, organizerName: leader.displayName,
    meetingType: 'planning', meetingUrl: '', participantIds: [leader.uid, member.uid],
    status: 'scheduled', calendarEventId: '', calendarSyncStatus: 'notSynced',
    createdAt: now, updatedAt: now,
  });

  console.log('Seeded local Firebase emulators only.');
  console.log(`Leader: ${accounts[0].email} / ${accounts[0].password} (${leader.uid})`);
  console.log(`Member: ${accounts[1].email} / ${accounts[1].password} (${member.uid})`);
  console.log('Projects: 5; tasks: 5; chat messages: 3; meetings: 1.');
} finally {
  await deleteApp(app);
}

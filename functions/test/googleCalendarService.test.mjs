import test from 'node:test';
import assert from 'node:assert/strict';
import { GoogleCalendarService } from '../lib/googleCalendarService.js';

function makeMockDb(initial = {}) {
  const store = new Map();
  for (const [k, v] of Object.entries(initial)) {
    store.set(k, structuredClone(v));
  }
  function docRef(path) {
    return {
      id: path.split('/').pop(),
      async get() {
        const val = store.get(path);
        return {
          exists: val !== undefined,
          data: () => (val === undefined ? undefined : structuredClone(val)),
        };
      },
      async set(data, opts) {
        if (opts?.merge && store.has(path)) {
          store.set(path, { ...store.get(path), ...structuredClone(data) });
        } else {
          store.set(path, structuredClone(data));
        }
      },
      async update(data) {
        if (!store.has(path)) throw new Error('NOT_FOUND');
        store.set(path, { ...store.get(path), ...structuredClone(data) });
      },
      async delete() {
        store.delete(path);
      },
      collection(name) {
        return colRef(`${path}/${name}`);
      },
    };
  }
  let autoId = 1;
  function colRef(path) {
    return {
      doc(id) {
        const docId = id || `auto_${autoId++}`;
        return docRef(`${path}/${docId}`);
      },
    };
  }
  return {
    store,
    collection: (name) => colRef(name),
    async runTransaction(fn) {
      const tx = {
        get: (ref) => ref.get(),
        delete: (ref) => ref.delete(),
        set: (ref, data, opts) => ref.set(data, opts),
        update: (ref, data) => ref.update(data),
      };
      return fn(tx);
    },
  };
}

test('OAuth state creation and single-use consumption', async () => {
  const db = makeMockDb();
  const svc = new GoogleCalendarService(db, () => {
    throw new Error('not needed');
  });
  const state = await svc.createOAuthState('u1');
  const uid = await svc.consumeOAuthState(state);
  assert.equal(uid, 'u1');
  await assert.rejects(() => svc.consumeOAuthState(state), /INVALID_OAUTH_STATE/);
});

test('Rejects unauthenticated or non-member meeting creation', async () => {
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'google_oauth_tokens/outsider': { refreshToken: 'rt', googleEmail: 'o@test.com', scope: 's', updatedAtMs: 1 },
  });
  const svc = new GoogleCalendarService(db, () => ({}));
  await assert.rejects(
    () =>
      svc.createMeetingWithGoogleMeet({
        projectId: 'p1',
        actorId: '',
        title: 'Sync',
        scheduledAtIso: new Date(Date.now() + 3600_000).toISOString(),
        durationMinutes: 30,
      }),
    /UNAUTHENTICATED/,
  );
  await assert.rejects(
    () =>
      svc.createMeetingWithGoogleMeet({
        projectId: 'p1',
        actorId: 'outsider',
        title: 'Sync',
        scheduledAtIso: new Date(Date.now() + 3600_000).toISOString(),
        durationMinutes: 30,
      }),
    /FORBIDDEN_NOT_PROJECT_MEMBER/,
  );
});

test('Meeting creation requires the explicit co-leader permission at the service boundary', async () => {
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'owner' },
    'projects/p1/members/co_leader': {
      userId: 'co_leader', leadershipRole: 'coLeader', permissions: {},
    },
    'projects/p1/members/authorized_co_leader': {
      userId: 'authorized_co_leader', leadershipRole: 'coLeader',
      permissions: { createMeetings: true },
    },
  });
  const svc = new GoogleCalendarService(db, () => ({}));
  const meeting = {
    projectId: 'p1', title: 'Sync',
    scheduledAtIso: new Date(Date.now() + 3600_000).toISOString(),
    durationMinutes: 30,
  };

  await assert.rejects(
    () => svc.createMeetingWithGoogleMeet({ ...meeting, actorId: 'co_leader' }),
    /FORBIDDEN_CREATE_MEETINGS/,
  );
  await assert.rejects(
    () => svc.createMeetingWithGoogleMeet({ ...meeting, actorId: 'authorized_co_leader' }),
    /GOOGLE_NOT_CONNECTED/,
  );
});

test('Inactive co-leaders cannot create meetings using retained permissions', async () => {
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'owner' },
    'projects/p1/members/removed_co_leader': {
      userId: 'removed_co_leader',
      leadershipRole: 'coLeader',
      permissions: { createMeetings: true, manageMeetings: true },
      status: 'removed',
      isActive: false,
    },
  });
  const svc = new GoogleCalendarService(db, () => ({}));

  await assert.rejects(
    () => svc.createMeetingWithGoogleMeet({
      projectId: 'p1',
      actorId: 'removed_co_leader',
      title: 'Sync',
      scheduledAtIso: new Date(Date.now() + 3600_000).toISOString(),
      durationMinutes: 30,
    }),
    /FORBIDDEN_NOT_PROJECT_MEMBER/,
  );
});

test('Inactive members cannot manage meetings or be added as attendees', async () => {
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'owner' },
    'projects/p1/members/removed_co_leader': {
      userId: 'removed_co_leader',
      leadershipRole: 'coLeader',
      permissions: { manageMeetings: true },
      status: 'left',
    },
    'projects/p1/members/removed_member': {
      userId: 'removed_member',
      status: 'removed',
    },
    'google_oauth_tokens/owner': {
      refreshToken: 'owner-refresh-token', googleEmail: 'owner@test.com', scope: 's', updatedAtMs: 1,
    },
    'projects/p1/meetings/m1': {
      projectId: 'p1', organizerId: 'removed_co_leader', status: 'scheduled',
    },
  });
  const svc = new GoogleCalendarService(db, () => ({}));

  await assert.rejects(
    () => svc.updateMeetingWithGoogleCalendar({
      projectId: 'p1', meetingId: 'm1', actorId: 'removed_co_leader', title: 'Changed',
    }),
    /FORBIDDEN_NOT_PROJECT_MEMBER/,
  );
  await assert.rejects(
    () => svc.createMeetingWithGoogleMeet({
      projectId: 'p1',
      actorId: 'owner',
      title: 'Sync',
      scheduledAtIso: new Date(Date.now() + 3600_000).toISOString(),
      durationMinutes: 30,
      participantIds: ['removed_member'],
    }),
    /INVALID_PARTICIPANT:removed_member/,
  );
});

test('Rejects invalid attendee email and non-member participant', async () => {
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'users/leader_1': { email: 'not-an-email' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'l@test.com', scope: 's', updatedAtMs: 1 },
  });
  const svc = new GoogleCalendarService(db, () => ({}));
  await assert.rejects(
    () =>
      svc.createMeetingWithGoogleMeet({
        projectId: 'p1',
        actorId: 'leader_1',
        title: 'Sync',
        scheduledAtIso: new Date(Date.now() + 3600_000).toISOString(),
        durationMinutes: 30,
      }),
    /INVALID_ATTENDEE_EMAIL/,
  );
});

test('Creates Google Meet event, handles async getEvent fallback, and supports idempotent retry', async () => {
  const scheduledAtIso = new Date(Date.now() + 3600_000).toISOString();
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'users/leader_1': { email: 'leader@test.com' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'leader@gmail.com', scope: 's', updatedAtMs: 1 },
  });
  let insertCalls = 0;
  let insertedYet = false;
  const svc = new GoogleCalendarService(db, () => ({
    async insertEvent() {
      insertCalls++;
      insertedYet = true;
      return { id: 'evt_1', hangoutLink: null, conferenceData: {} };
    },
    async getEvent() {
      if (!insertedYet) throw new Error('NOT_FOUND');
      return {
        id: 'evt_1',
        hangoutLink: 'https://meet.google.com/abc-defg-hij',
      };
    },
    async patchEvent() {},
    async cancelEvent() {},
  }));

  const first = await svc.createMeetingWithGoogleMeet({
    projectId: 'p1',
    actorId: 'leader_1',
    meetingId: 'm1',
    title: 'Sprint Planning',
    scheduledAtIso,
    durationMinutes: 45,
  });
  assert.equal(first.calendarResult.meetUrl, 'https://meet.google.com/abc-defg-hij');
  assert.equal(insertCalls, 1);

  const retry = await svc.createMeetingWithGoogleMeet({
    projectId: 'p1',
    actorId: 'leader_1',
    meetingId: 'm1',
    title: 'Sprint Planning',
    scheduledAtIso,
    durationMinutes: 45,
  });
  assert.equal(retry.calendarResult.eventId, first.calendarResult.eventId);
  assert.equal(insertCalls, 1);
});

test('Rejects a reused meeting identity with a changed payload or idempotency key', async () => {
  const scheduledAtIso = new Date(Date.now() + 3600_000).toISOString();
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'users/leader_1': { email: 'leader@test.com' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'leader@gmail.com', scope: 's', updatedAtMs: 1 },
  });
  const svc = new GoogleCalendarService(db, () => ({
    async insertEvent({ requestBody }) {
      return { id: requestBody.id, hangoutLink: 'https://meet.google.com/idem-pot-123' };
    },
    async getEvent({ eventId }) {
      return { id: eventId, hangoutLink: 'https://meet.google.com/idem-pot-123' };
    },
    async patchEvent() {},
    async cancelEvent() {},
  }));
  const input = {
    projectId: 'p1', actorId: 'leader_1', meetingId: 'm_idem',
    idempotencyKey: 'stable-key-001', title: 'Planning', agenda: 'Initial agenda',
    scheduledAtIso, durationMinutes: 30,
  };
  await svc.createMeetingWithGoogleMeet(input);
  await assert.rejects(() => svc.createMeetingWithGoogleMeet({
    ...input, agenda: 'Changed agenda',
  }), /IDEMPOTENCY_CONFLICT/);
  await assert.rejects(() => svc.createMeetingWithGoogleMeet({
    ...input, idempotencyKey: 'different-key-002',
  }), /IDEMPOTENCY_CONFLICT/);
});

test('Fails safely when Meet URL is missing and cancels Google Calendar event on cancel', async () => {
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'users/leader_1': { email: 'leader@test.com' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'leader@gmail.com', scope: 's', updatedAtMs: 1 },
  });
  let cancelled = false;
  const svc = new GoogleCalendarService(db, () => ({
    async insertEvent() {
      return { id: 'evt_2', hangoutLink: null, conferenceData: {} };
    },
    async getEvent() {
      return { id: 'evt_2', hangoutLink: null, conferenceData: {} };
    },
    async patchEvent() {},
    async cancelEvent() {
      cancelled = true;
    },
  }));

  await assert.rejects(
    () =>
      svc.createMeetingWithGoogleMeet({
        projectId: 'p1',
        actorId: 'leader_1',
        meetingId: 'm2',
        title: 'Review',
        scheduledAtIso: new Date(Date.now() + 3600_000).toISOString(),
        durationMinutes: 30,
      }),
    /MEET_URL_NOT_READY/,
  );

  await svc.cancelMeetingWithGoogleCalendar({
    projectId: 'p1',
    meetingId: 'm2',
    actorId: 'leader_1',
  });
  assert.equal(cancelled, true);
  assert.equal(db.store.get('projects/p1/meetings/m2').status, 'cancelled');
});

test('Recovers event after lost response using deterministic event ID without duplicate insert', async () => {
  const scheduledAtIso = new Date(Date.now() + 3600_000).toISOString();
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'users/leader_1': { email: 'leader@test.com' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'leader@gmail.com', scope: 's', updatedAtMs: 1 },
  });
  let insertCount = 0;
  let remoteCreated = false;
  let capturedEventId = '';
  const svc = new GoogleCalendarService(db, () => ({
    async getEvent({ eventId }) {
      if (!remoteCreated) throw new Error('NOT_FOUND');
      return { id: eventId, hangoutLink: 'https://meet.google.com/rec-over-y12' };
    },
    async insertEvent({ requestBody }) {
      insertCount++;
      capturedEventId = String(requestBody.id);
      remoteCreated = true;
      throw new Error('NETWORK_TIMEOUT_AFTER_CREATE');
    },
    async patchEvent() {},
    async cancelEvent() {},
  }));

  await assert.rejects(
    () =>
      svc.createMeetingWithGoogleMeet({
        projectId: 'p1',
        actorId: 'leader_1',
        meetingId: 'm_lost',
        title: 'Lost Response Sync',
        scheduledAtIso,
        durationMinutes: 30,
      }),
    /NETWORK_TIMEOUT_AFTER_CREATE/,
  );

  const recovered = await svc.createMeetingWithGoogleMeet({
    projectId: 'p1',
    actorId: 'leader_1',
    meetingId: 'm_lost',
    title: 'Lost Response Sync',
    scheduledAtIso,
    durationMinutes: 30,
  });
  assert.equal(insertCount, 1);
  assert.equal(recovered.calendarResult.eventId, capturedEventId);
  assert.equal(recovered.calendarResult.meetUrl, 'https://meet.google.com/rec-over-y12');
});

test('Blocks concurrent creation while lease is active and allows retry after lease expires', async () => {
  const scheduledAtIso = new Date(Date.now() + 3600_000).toISOString();
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'users/leader_1': { email: 'leader@test.com' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'leader@gmail.com', scope: 's', updatedAtMs: 1 },
    'projects/p1/meetings/m_lock': {
      projectId: 'p1',
      organizerId: 'leader_1',
      title: 'Locked Meeting',
      scheduledAt: new Date(scheduledAtIso),
      durationMinutes: 30,
      calendarSyncStatus: 'creating',
      calendarLockExpiresAtMs: Date.now() + 30_000,
    },
  });
  const svc = new GoogleCalendarService(db, () => ({
    async getEvent() {
      throw new Error('NOT_FOUND');
    },
    async insertEvent({ requestBody }) {
      return { id: requestBody.id, hangoutLink: 'https://meet.google.com/loc-kexp-123' };
    },
    async patchEvent() {},
    async cancelEvent() {},
  }));

  await assert.rejects(
    () =>
      svc.createMeetingWithGoogleMeet({
        projectId: 'p1',
        actorId: 'leader_1',
        meetingId: 'm_lock',
        title: 'Locked Meeting',
        scheduledAtIso,
        durationMinutes: 30,
      }),
    /CREATION_IN_PROGRESS/,
  );

  db.store.get('projects/p1/meetings/m_lock').calendarLockExpiresAtMs = Date.now() - 1000;
  const res = await svc.createMeetingWithGoogleMeet({
    projectId: 'p1',
    actorId: 'leader_1',
    meetingId: 'm_lock',
    title: 'Locked Meeting',
    scheduledAtIso,
    durationMinutes: 30,
  });
  assert.equal(res.calendarResult.meetUrl, 'https://meet.google.com/loc-kexp-123');
});

test('Handles pending conference state and updates existing Calendar event via patchEvent', async () => {
  const scheduledAtIso = new Date(Date.now() + 3600_000).toISOString();
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'users/leader_1': { email: 'leader@test.com' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'leader@gmail.com', scope: 's', updatedAtMs: 1 },
  });
  let phase = 'pending';
  let patchedTitle = '';
  const svc = new GoogleCalendarService(db, () => ({
    async getEvent({ eventId }) {
      if (phase === 'pending') {
        return {
          id: eventId,
          conferenceData: { createRequest: { status: { statusCode: 'pending' } } },
        };
      }
      return { id: eventId, hangoutLink: 'https://meet.google.com/pen-ding-456' };
    },
    async insertEvent({ requestBody }) {
      return {
        id: requestBody.id,
        conferenceData: { createRequest: { status: { statusCode: 'pending' } } },
      };
    },
    async patchEvent({ requestBody }) {
      patchedTitle = String(requestBody.summary);
    },
    async cancelEvent() {},
  }));

  await assert.rejects(
    () =>
      svc.createMeetingWithGoogleMeet({
        projectId: 'p1',
        actorId: 'leader_1',
        meetingId: 'm_pend',
        title: 'Pending Sync',
        scheduledAtIso,
        durationMinutes: 30,
      }),
    /CONFERENCE_PENDING/,
  );

  phase = 'ready';
  const ready = await svc.createMeetingWithGoogleMeet({
    projectId: 'p1',
    actorId: 'leader_1',
    meetingId: 'm_pend',
    title: 'Pending Sync',
    scheduledAtIso,
    durationMinutes: 30,
  });
  assert.equal(ready.calendarResult.meetUrl, 'https://meet.google.com/pen-ding-456');

  await svc.updateMeetingWithGoogleCalendar({
    projectId: 'p1',
    meetingId: 'm_pend',
    actorId: 'leader_1',
    title: 'Updated Sync',
  });
  assert.equal(patchedTitle, 'Updated Sync');
  assert.equal(db.store.get('projects/p1/meetings/m_pend').title, 'Updated Sync');
});

test('dispatchMeetingNotifications persists sent and retryable fcmStatus', async () => {
  const db = makeMockDb({
    'users/u2/fcmTokens/tok1': { token: 'fcm_tok_1' },
  });
  // Add minimal collection.get() support for fcmTokens
  const origCollection = db.collection;
  db.collection = (name) => {
    const col = origCollection(name);
    const origDoc = col.doc;
    col.doc = (id) => {
      const d = origDoc(id);
      const origSubCol = d.collection;
      d.collection = (subName) => {
        const sc = origSubCol(subName);
        sc.get = async () => {
          const prefix = `${name}/${id}/${subName}/`;
          const docs = [];
          for (const [k, v] of db.store.entries()) {
            if (k.startsWith(prefix)) {
              docs.push({ id: k.slice(prefix.length), data: () => v });
            }
          }
          return { docs };
        };
        return sc;
      };
      return d;
    };
    return col;
  };

  let shouldFail = true;
  const svc = new GoogleCalendarService(
    db,
    () => ({}),
    {
      async sendEachForMulticast({ tokens }) {
        return {
          responses: tokens.map(() =>
            shouldFail
              ? { success: false, error: { code: 'messaging/internal-error' } }
              : { success: true },
          ),
        };
      },
    },
  );

  const first = await svc.dispatchMeetingNotifications({
    projectId: 'p1',
    meetingId: 'm_notif',
    actorId: 'u1',
    participantIds: ['u1', 'u2'],
    eventType: 'meeting_created',
    scheduleVersion: 1,
    title: 'New Team Meeting',
    body: 'Body',
  });
  assert.equal(first.retryableFailed, 1);
  assert.equal(
    db.store.get('users/u2/notifications/m_notif_meeting_created_v1').fcmStatus,
    'retryable',
  );

  shouldFail = false;
  const second = await svc.dispatchMeetingNotifications({
    projectId: 'p1',
    meetingId: 'm_notif',
    actorId: 'u1',
    participantIds: ['u1', 'u2'],
    eventType: 'meeting_created',
    scheduleVersion: 1,
    title: 'New Team Meeting',
    body: 'Body',
  });
  assert.equal(second.succeeded, 1);
  assert.equal(
    db.store.get('users/u2/notifications/m_notif_meeting_created_v1').fcmStatus,
    'sent',
  );
});

test('cancelMeetingWithGoogleCalendar throws on Google API failure and records cancel_sync_failed', async () => {
  const db = makeMockDb({
    'projects/p1': { createdByUserId: 'leader_1' },
    'google_oauth_tokens/leader_1': { refreshToken: 'rt', googleEmail: 'l@gmail.com', scope: 's', updatedAtMs: 1 },
    'projects/p1/meetings/m_cancel_err': {
      projectId: 'p1',
      organizerId: 'leader_1',
      googleCalendarEventId: 'evt_err',
      status: 'scheduled',
    },
  });
  const svc = new GoogleCalendarService(db, () => ({
    async cancelEvent() {
      throw new Error('GOOGLE_503');
    },
  }));

  await assert.rejects(
    () =>
      svc.cancelMeetingWithGoogleCalendar({
        projectId: 'p1',
        meetingId: 'm_cancel_err',
        actorId: 'leader_1',
      }),
    /GOOGLE_503/,
  );
  assert.equal(
    db.store.get('projects/p1/meetings/m_cancel_err').calendarSyncStatus,
    'cancel_sync_failed',
  );
});

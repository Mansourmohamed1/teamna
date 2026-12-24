import { pushAllowed } from './notificationPreferences';
/**
 * T2MNA push worker (Cloudflare Free plan).
 *
 * v2 changes:
 *  - handles EVERY app event (meetings, tasks, review, applications, handoffs,
 *    members), not only meetings;
 *  - the recipients are always computed on the server from Firestore, never
 *    taken from the client;
 *  - every meeting member is notified (not only the organizer's invitees);
 *  - a cron trigger sends "meeting starts soon / starting now" reminders;
 *  - everything is logged (see `npx wrangler tail`) with per-recipient token
 *    counts and FCM error codes, so a missing push can always be explained.
 */

interface Env {
  FIREBASE_PROJECT_ID: string;
  FIREBASE_WEB_API_KEY?: string; // no longer used
  FIREBASE_SERVICE_ACCOUNT_JSON: string;
  ALLOWED_ORIGIN?: string;
  APP_TIME_ZONE?: string;
}

type Json = Record<string, any>;

const EVENT_TYPES = [
  'meeting_created',
  'meeting_rescheduled',
  'meeting_cancelled',
  'task_created',
  'task_assigned',
  'task_updated',
  'task_status_changed',
  'task_comment_created',
  'task_submitted_for_review',
  'task_review_result',
  'application_created',
  'application_accepted',
  'application_rejected',
  'handoff_created',
  'handoff_updated',
  'member_added',
  'member_role_changed',
  'member_removed',
] as const;
type EventType = (typeof EVENT_TYPES)[number];

const ANDROID_CHANNEL_ID = 't2mna_high_importance';
const SUBREQUEST_LIMIT = 48; // Free plan: 50 subrequests per invocation.
const REMINDER_WINDOW_MIN = 15;

class HttpError extends Error {
  constructor(
    public status: number,
    public code: string,
  ) {
    super(code);
  }
}

class Budget {
  used = 0;
  left(): number {
    return SUBREQUEST_LIMIT - this.used;
  }
  fetch(input: string, init?: RequestInit): Promise<Response> {
    if (this.used >= SUBREQUEST_LIMIT) throw new Error('SUBREQUEST_BUDGET_EXHAUSTED');
    this.used++;
    return fetch(input, init);
  }
}

interface Ctx {
  env: Env;
  budget: Budget;
  access: string;
  base: string;
}

// ---------------------------------------------------------------- helpers

const b64url = (value: ArrayBuffer | Uint8Array | string): string => {
  const bytes =
    typeof value === 'string'
      ? new TextEncoder().encode(value)
      : value instanceof Uint8Array
        ? value
        : new Uint8Array(value);
  let binary = '';
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
};

const parseValue = (v: any): any => {
  if (!v || typeof v !== 'object') return null;
  if ('stringValue' in v) return v.stringValue;
  if ('integerValue' in v) return Number(v.integerValue);
  if ('doubleValue' in v) return v.doubleValue;
  if ('booleanValue' in v) return v.booleanValue;
  if ('timestampValue' in v) return v.timestampValue;
  if ('arrayValue' in v) return (v.arrayValue?.values ?? []).map(parseValue);
  if ('mapValue' in v) return parseFields(v.mapValue?.fields ?? {});
  return null;
};

const parseFields = (fields: Json = {}): Json =>
  Object.fromEntries(Object.entries(fields).map(([k, v]) => [k, parseValue(v)]));

const str = (value: string) => ({ stringValue: value });
const seg = (value: string) => encodeURIComponent(value);
const safeId = (value: unknown, max = 80): string =>
  String(value ?? '')
    .replace(/[^0-9A-Za-z_-]/g, '')
    .slice(0, max);
const idOf = (doc: any): string => String(doc?.name ?? '').split('/').pop() ?? '';

const formatWhen = (iso: unknown, tz: string): string => {
  const d = new Date(String(iso));
  if (Number.isNaN(d.getTime())) return '';
  try {
    return new Intl.DateTimeFormat('en-GB', {
      weekday: 'short',
      day: 'numeric',
      month: 'short',
      hour: '2-digit',
      minute: '2-digit',
      hour12: false,
      timeZone: tz,
    }).format(d);
  } catch {
    return d.toISOString();
  }
};

// ----------------------------------------------------------- Google auth

const SECURETOKEN_JWKS_URL =
  'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';
let jwksCache: { keys: any[]; fetchedAt: number } | null = null;

const b64urlToBytes = (value: string): Uint8Array<ArrayBuffer> => {
  let s = value.replace(/-/g, '+').replace(/_/g, '/');
  while (s.length % 4) s += '=';
  const binary = atob(s);
  const bytes = new Uint8Array(new ArrayBuffer(binary.length));
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
};

async function findSigningKey(kid: string, budget: Budget): Promise<any | null> {
  const fresh = jwksCache && Date.now() - jwksCache.fetchedAt < 3_600_000;
  const cached = fresh ? jwksCache!.keys.find((k) => k.kid === kid) : null;
  if (cached) return cached;
  const r = await budget.fetch(SECURETOKEN_JWKS_URL);
  if (!r.ok) throw new HttpError(500, 'JWKS_FETCH_FAILED');
  const data: any = await r.json();
  jwksCache = { keys: data.keys ?? [], fetchedAt: Date.now() };
  return jwksCache.keys.find((k) => k.kid === kid) ?? null;
}

/**
 * Verifies the Firebase ID token locally (RS256 + Google's public keys).
 * No Web API key is needed, so API-key restrictions can no longer break it.
 * The rejection reason is logged (never the token itself).
 */
async function verifyFirebaseUser(idToken: string, env: Env, budget: Budget): Promise<string> {
  const reject = (reason: string): never => {
    console.log(JSON.stringify({ auth: 'REJECTED', reason }));
    throw new HttpError(401, 'INVALID_FIREBASE_ID_TOKEN');
  };
  const parts = idToken.split('.');
  if (parts.length !== 3) return reject('not_a_jwt');
  let header: Json;
  let payload: Json;
  try {
    header = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[0])));
    payload = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[1])));
  } catch {
    return reject('unparsable');
  }
  const now = Math.floor(Date.now() / 1000);
  const projectId = env.FIREBASE_PROJECT_ID;
  if (header.alg !== 'RS256' || !header.kid) return reject(`alg_or_kid:${header.alg}`);
  // An emulator token or a token from another Firebase project fails here.
  if (payload.aud !== projectId) return reject(`aud_mismatch:${payload.aud}`);
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) return reject(`iss_mismatch:${payload.iss}`);
  if (!payload.sub || typeof payload.sub !== 'string') return reject('no_sub');
  if (typeof payload.exp !== 'number' || payload.exp <= now) return reject('expired');
  if (typeof payload.iat === 'number' && payload.iat > now + 300) return reject('iat_in_future');

  const jwk = await findSigningKey(String(header.kid), budget);
  if (!jwk) return reject('unknown_kid');
  const key = await crypto.subtle.importKey('jwk', jwk, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
  const valid = await crypto.subtle.verify(
    'RSASSA-PKCS1-v1_5',
    key,
    b64urlToBytes(parts[2]),
    new TextEncoder().encode(`${parts[0]}.${parts[1]}`),
  );
  if (!valid) return reject('bad_signature');
  return payload.sub;
}

async function serviceAccessToken(env: Env, budget: Budget): Promise<string> {
  let sa: any;
  try {
    sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
    if (typeof sa === 'string') sa = JSON.parse(sa); // secret stored double-encoded
  } catch {
    throw new HttpError(500, 'SERVICE_ACCOUNT_JSON_INVALID');
  }
  if (!sa?.client_email || !sa?.private_key) throw new HttpError(500, 'SERVICE_ACCOUNT_FIELDS_MISSING');
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = b64url(
    JSON.stringify({
      iss: sa.client_email,
      sub: sa.client_email,
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3500,
      scope: 'https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging',
    }),
  );
  const unsigned = `${header}.${claim}`;
  // Tolerate literal "\\n" sequences, CRLF, stray quotes and PEM header/footer lines.
  const pem = String(sa.private_key)
    .replace(/\\n/g, '\n')
    .replace(/-----[^-]+-----/g, '')
    .replace(/[^A-Za-z0-9+/=]/g, '');
  let key: CryptoKey;
  try {
    const raw = atob(pem);
    const binary = new Uint8Array(new ArrayBuffer(raw.length));
    for (let i = 0; i < raw.length; i++) binary[i] = raw.charCodeAt(i);
    key = await crypto.subtle.importKey('pkcs8', binary, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, [
      'sign',
    ]);
  } catch (e) {
    console.log(JSON.stringify({ auth: 'SERVICE_ACCOUNT_KEY_INVALID', detail: String((e as Error)?.message ?? e).slice(0, 120) }));
    throw new HttpError(500, 'SERVICE_ACCOUNT_KEY_INVALID');
  }
  const signature = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(unsigned));
  const tokenResponse = await budget.fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${unsigned}.${b64url(signature)}`,
    }),
  });
  if (!tokenResponse.ok) throw new HttpError(500, 'SERVICE_ACCOUNT_TOKEN_FAILED');
  return String(((await tokenResponse.json()) as any).access_token);
}

async function makeCtx(env: Env, budget: Budget): Promise<Ctx> {
  const access = await serviceAccessToken(env, budget);
  return {
    env,
    budget,
    access,
    base: `https://firestore.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents`,
  };
}

// -------------------------------------------------------------- Firestore

async function rawGet(ctx: Ctx, url: string): Promise<any | null> {
  const r = await ctx.budget.fetch(url, { headers: { authorization: `Bearer ${ctx.access}` } });
  if (r.status === 404) {
    await r.body?.cancel();
    return null;
  }
  if (!r.ok) throw new HttpError(500, `FIRESTORE_READ_${r.status}`);
  return await r.json();
}

async function getDoc(ctx: Ctx, rel: string): Promise<Json | null> {
  const d = await rawGet(ctx, `${ctx.base}/${rel}`);
  return d ? { __id: idOf(d), __name: d.name, ...parseFields(d.fields) } : null;
}

interface ProjectInfo {
  project: Json;
  ownerId: string;
  roles: Map<string, string>; // uid -> leadershipRole ('' if unknown)
  everyone: Set<string>;
}

async function loadProject(ctx: Ctx, projectId: string): Promise<ProjectInfo> {
  const [project, members] = await Promise.all([
    getDoc(ctx, `projects/${seg(projectId)}`),
    rawGet(ctx, `${ctx.base}/projects/${seg(projectId)}/members?pageSize=300`),
  ]);
  if (!project) throw new HttpError(404, 'PROJECT_NOT_FOUND');
  const roles = new Map<string, string>();
  for (const d of members?.documents ?? []) {
    const id = idOf(d);
    if (id) roles.set(id, String(parseFields(d.fields).leadershipRole ?? ''));
  }
  const ownerId = String(project.createdByUserId ?? '');
  const everyone = new Set<string>(roles.keys());
  if (ownerId) everyone.add(ownerId); // legacy projects may lack the owner's member doc
  return { project, ownerId, roles, everyone };
}

const isLeader = (p: ProjectInfo, uid: string): boolean =>
  uid === p.ownerId || ['leader', 'coLeader'].includes(p.roles.get(uid) ?? '');

const leaders = (p: ProjectInfo): string[] => [...p.everyone].filter((id) => isLeader(p, id));

// ------------------------------------------------------------------- FCM

interface SendResult {
  ok: boolean;
  status: number;
  errorCode: string;
  unregistered: boolean;
  transient: boolean;
}

async function sendPush(
  ctx: Ctx,
  token: string,
  title: string,
  body: string,
  data: Record<string, string>,
  ttl: string,
): Promise<SendResult> {
  const r = await ctx.budget.fetch(`https://fcm.googleapis.com/v1/projects/${ctx.env.FIREBASE_PROJECT_ID}/messages:send`, {
    method: 'POST',
    headers: { authorization: `Bearer ${ctx.access}`, 'content-type': 'application/json' },
    body: JSON.stringify({
      message: {
        token,
        notification: { title, body },
        data,
        android: { priority: 'HIGH', ttl, notification: { channel_id: ANDROID_CHANNEL_ID } },
        apns: { headers: { 'apns-priority': '10' }, payload: { aps: { sound: 'default' } } },
      },
    }),
  });
  if (r.ok) {
    await r.body?.cancel();
    return { ok: true, status: r.status, errorCode: '', unregistered: false, transient: false };
  }
  let errorCode = '';
  let message = '';
  try {
    const err: any = await r.json();
    message = String(err?.error?.message ?? '');
    const details: any[] = err?.error?.details ?? [];
    errorCode = String(details.find((d) => d?.errorCode)?.errorCode ?? err?.error?.status ?? '');
  } catch {
    /* non-JSON error body */
  }
  return {
    ok: false,
    status: r.status,
    errorCode: errorCode || String(r.status),
    unregistered: r.status === 404 || errorCode === 'UNREGISTERED' || (r.status === 400 && /registration token/i.test(message)),
    transient: r.status === 429 || r.status >= 500,
  };
}

// ---------------------------------------------------------------- delivery

interface Plan {
  recipients: string[];
  type: string;
  category: 'projects' | 'tasks' | 'team';
  title: string;
  body: string;
  navigationTarget: string;
  notificationId: string;
  actorId: string;
  entity?: { type: string; id: string };
  ids: Record<string, string>; // projectId / taskId / meetingId / applicationId / handoffId
  ttl?: string;
}

interface DeliveryStats {
  recipients: number;
  notified: number;
  alreadyNotified: number;
  pushesSent: number;
  pushesFailed: number;
  recipientsWithoutDevice: number;
  fcmErrors: string[];
  skippedForBudget: number;
}

async function deliver(ctx: Ctx, plan: Plan): Promise<DeliveryStats> {
  const stats: DeliveryStats = {
    recipients: plan.recipients.length,
    notified: 0,
    alreadyNotified: 0,
    pushesSent: 0,
    pushesFailed: 0,
    recipientsWithoutDevice: 0,
    fcmErrors: [],
    skippedForBudget: 0,
  };
  const createdAt = new Date().toISOString();
  const data: Record<string, string> = {
    type: plan.type,
    navigationTarget: plan.navigationTarget,
    notificationId: plan.notificationId,
    ...plan.ids,
  };

  for (const recipientId of plan.recipients) {
    if (ctx.budget.left() < 4) {
      stats.skippedForBudget++;
      continue;
    }
    const userPath = `${ctx.base}/users/${seg(recipientId)}`;

    const preferences = await getDoc(ctx, `notificationPreferences/${seg(recipientId)}`);

    // 1) In-app notification doc (also the idempotency claim).
    const fields: Json = {
      id: str(plan.notificationId),
      eventId: str(plan.notificationId),
      recipientId: str(recipientId),
      type: str(plan.type),
      category: str(plan.category),
      title: str(plan.title),
      body: str(plan.body),
      actorId: str(plan.actorId),
      navigationTarget: str(plan.navigationTarget),
      isRead: { booleanValue: false },
      createdAt: { timestampValue: createdAt },
    };
    for (const [k, v] of Object.entries(plan.ids)) if (v) fields[k] = str(v);
    if (plan.entity) {
      fields.relatedEntityType = str(plan.entity.type);
      fields.relatedEntityId = str(plan.entity.id);
    }
    const claim = await ctx.budget.fetch(`${userPath}/notifications?documentId=${seg(plan.notificationId)}`, {
      method: 'POST',
      headers: { authorization: `Bearer ${ctx.access}`, 'content-type': 'application/json' },
      body: JSON.stringify({ fields }),
    });
    const claimed = claim.ok;
    if (claim.status === 409) {
      stats.alreadyNotified++;
      await claim.body?.cancel();
      continue;
    }
    if (!claim.ok) {
      throw new HttpError(500, `NOTIFICATION_CLAIM_${claim.status}`);
    } else {
      await claim.body?.cancel();
    }

    if (!pushAllowed(preferences, plan.type)) {
      stats.notified++;
      continue;
    }

    // 2) Push to every device of this member.
    const tokens = await rawGet(ctx, `${userPath}/fcmTokens?pageSize=20`);
    let delivered = 0;
    let transientFailures = 0;
    let tokenCount = 0;
    for (const tokenDoc of tokens?.documents ?? []) {
      const token = String(tokenDoc.fields?.token?.stringValue ?? '');
      if (!token) continue;
      tokenCount++;
      if (ctx.budget.left() < 1) {
        stats.skippedForBudget++;
        break;
      }
      const res = await sendPush(ctx, token, plan.title, plan.body, data, plan.ttl ?? '86400s');
      if (res.ok) {
        delivered++;
        stats.pushesSent++;
      } else {
        stats.pushesFailed++;
        stats.fcmErrors.push(`${res.status}:${res.errorCode}`);
        if (res.transient) transientFailures++;
        if (res.unregistered && ctx.budget.left() > 0) {
          const del = await ctx.budget.fetch(`https://firestore.googleapis.com/v1/${tokenDoc.name}`, {
            method: 'DELETE',
            headers: { authorization: `Bearer ${ctx.access}` },
          });
          await del.body?.cancel();
        }
      }
    }
    if (tokenCount === 0) stats.recipientsWithoutDevice++;

    // FCM itself was down: release the claim so the client's retry can notify again.
    if (claimed && delivered === 0 && transientFailures > 0 && ctx.budget.left() > 0) {
      const rel = await ctx.budget.fetch(`${userPath}/notifications/${seg(plan.notificationId)}`, {
        method: 'DELETE',
        headers: { authorization: `Bearer ${ctx.access}` },
      });
      await rel.body?.cancel();
    } else {
      stats.notified++;
    }
  }
  return stats;
}

// ------------------------------------------------------------- event plans

const uniq = (ids: Array<string | undefined | null>, exclude: string): string[] =>
  [...new Set(ids.map((i) => String(i ?? '').trim()).filter((i) => i && i !== exclude))];

async function buildPlan(ctx: Ctx, uid: string, eventType: EventType, body: Json): Promise<Plan> {
  const tz = ctx.env.APP_TIME_ZONE || 'Africa/Cairo';
  const eventKey = safeId(body?.eventKey);
  let projectId = String(body?.projectId ?? '').trim();

  // ---- applications: the applicant is not a project member yet ------------
  if (eventType.startsWith('application_')) {
    const applicationId = String(body?.applicationId ?? '').trim();
    if (!applicationId) throw new HttpError(400, 'INVALID_REQUEST');
    const app = await getDoc(ctx, `applications/${seg(applicationId)}`);
    if (!app) throw new HttpError(404, 'APPLICATION_NOT_FOUND');
    projectId = String(app.projectId ?? '');
    const info = await loadProject(ctx, projectId);
    const projectTitle = String(info.project.title ?? info.project.name ?? 'your project');
    const ids = { projectId, applicationId };
    if (eventType === 'application_created') {
      if (app.applicantId !== uid) throw new HttpError(403, 'FORBIDDEN');
      return {
        recipients: uniq(leaders(info), uid),
        type: eventType,
        category: 'projects',
        title: 'New application',
        body: `A developer applied to ${projectTitle}.`,
        navigationTarget: 'project_applications',
        notificationId: `application_created_${safeId(applicationId)}`,
        actorId: uid,
        entity: { type: 'application', id: applicationId },
        ids,
      };
    }
    const accepted = eventType === 'application_accepted';
    if (!isLeader(info, uid)) throw new HttpError(403, 'FORBIDDEN');
    if (app.status !== (accepted ? 'accepted' : 'rejected')) throw new HttpError(409, 'APPLICATION_STATUS_MISMATCH');
    return {
      recipients: uniq([app.applicantId], uid),
      type: eventType,
      category: 'projects',
      title: accepted ? 'Application accepted' : 'Application update',
      body: accepted ? `Your application to ${projectTitle} was accepted.` : `Your application to ${projectTitle} was not accepted.`,
      navigationTarget: 'application_details',
      notificationId: `${eventType}_${safeId(applicationId)}`,
      actorId: uid,
      entity: { type: 'application', id: applicationId },
      ids,
    };
  }

  // ---- everything else is project scoped ---------------------------------
  if (!projectId) throw new HttpError(400, 'INVALID_REQUEST');
  const info = await loadProject(ctx, projectId);
  if (!info.everyone.has(uid)) throw new HttpError(403, 'CALLER_NOT_PROJECT_MEMBER');
  const projectEntity = { type: 'project', id: projectId };

  // meetings -> the whole team
  if (eventType.startsWith('meeting_')) {
    const meetingId = String(body?.meetingId ?? '').trim();
    if (!meetingId) throw new HttpError(400, 'INVALID_REQUEST');
    const m = await getDoc(ctx, `projects/${seg(projectId)}/meetings/${seg(meetingId)}`);
    if (!m) throw new HttpError(404, 'MEETING_NOT_FOUND');
    if (m.organizerId !== uid) throw new HttpError(403, 'FORBIDDEN');
    if (eventType === 'meeting_created' && (m.calendarSyncStatus !== 'created' || !m.meetingUrl)) {
      throw new HttpError(409, 'MEETING_NOT_READY');
    }
    if (eventType === 'meeting_cancelled' && m.status !== 'cancelled') throw new HttpError(409, 'MEETING_NOT_CANCELLED');
    const name = String(m.title ?? 'Team meeting');
    const when = formatWhen(m.scheduledAt, tz);
    const version = eventType === 'meeting_rescheduled' ? safeId(m.updatedAt ?? 'v1') : 'v1';
    return {
      recipients: uniq([...info.everyone], uid),
      type: eventType,
      category: 'projects',
      title: eventType === 'meeting_created' ? 'New Team Meeting' : eventType === 'meeting_rescheduled' ? 'Meeting Updated' : 'Meeting Cancelled',
      body:
        eventType === 'meeting_created'
          ? `${name} is scheduled${when ? ` for ${when}` : ''}.`
          : eventType === 'meeting_rescheduled'
            ? `${name} was updated${when ? `: now ${when}` : ''}.`
            : `${name} has been cancelled.`,
      navigationTarget: 'project_meeting_room',
      notificationId: `${meetingId}_${eventType}_${version}`,
      actorId: uid,
      entity: { type: 'meeting', id: meetingId },
      ids: { projectId, meetingId },
    };
  }

  // tasks
  if (eventType.startsWith('task_')) {
    const taskId = String(body?.taskId ?? '').trim();
    if (!taskId) throw new HttpError(400, 'INVALID_REQUEST');
    const t = await getDoc(ctx, `projects/${seg(projectId)}/tasks/${seg(taskId)}`);
    if (!t) throw new HttpError(404, 'TASK_NOT_FOUND');
    const name = String(t.title ?? 'A task');
    const key = eventKey || safeId(t.updatedAt ?? 'v1');
    const base = { actorId: uid, entity: { type: 'task', id: taskId }, ids: { projectId, taskId }, navigationTarget: 'task_board', category: 'tasks' as const };
    const assigneeAndReporter = uniq([t.assigneeId, t.reporterId], uid);

    switch (eventType) {
      case 'task_created':
      case 'task_assigned':
        return { ...base, recipients: uniq([t.assigneeId], uid), type: 'task_assigned', title: 'New task assigned', body: `"${name}" was assigned to you.`, notificationId: `task_assigned_${taskId}_${safeId(t.assigneeId, 28)}_${key}` };
      case 'task_comment_created':
        return { ...base, recipients: assigneeAndReporter, type: 'task_comment_created', title: 'New task comment', body: `A comment was added to "${name}".`, notificationId: `task_comment_${taskId}_${key}` };
      case 'task_submitted_for_review':
        if (t.assigneeId !== uid) throw new HttpError(403, 'FORBIDDEN');
        return { ...base, recipients: uniq([...leaders(info), t.reporterId], uid), type: 'task_status_changed', title: 'Task ready for review', body: `"${name}" was submitted for your review.`, notificationId: `task_review_${taskId}_${key}` };
      case 'task_review_result': {
        const submissionId = String(body?.submissionId ?? '').trim();
        const s = submissionId ? await getDoc(ctx, `projects/${seg(projectId)}/tasks/${seg(taskId)}/submissions/${seg(submissionId)}`) : null;
        if (!s) throw new HttpError(404, 'SUBMISSION_NOT_FOUND');
        if (s.reviewedBy !== uid) throw new HttpError(403, 'FORBIDDEN');
        const approved = s.status === 'approved';
        return { ...base, recipients: uniq([s.submittedBy], uid), type: approved ? 'task_completed' : 'task_status_changed', title: approved ? 'Task approved' : 'Changes requested', body: approved ? `"${name}" was approved.` : `Changes were requested on "${name}".`, notificationId: `task_result_${safeId(submissionId)}_${safeId(s.status)}` };
      }
      case 'task_status_changed': {
        if (t.status === 'inReview') return { ...base, recipients: uniq([...leaders(info), t.reporterId], uid), type: 'task_status_changed', title: 'Task ready for review', body: `"${name}" is waiting for review.`, notificationId: `task_review_${taskId}_${key}` };
        const done = t.status === 'done';
        return { ...base, recipients: assigneeAndReporter, type: done ? 'task_completed' : 'task_status_changed', title: done ? 'Task completed' : 'Task status changed', body: `"${name}" is now ${String(t.status ?? 'updated')}.`, notificationId: `task_status_${taskId}_${key}` };
      }
      default:
        return { ...base, recipients: assigneeAndReporter, type: 'task_updated', title: 'Task updated', body: `"${name}" was updated.`, notificationId: `task_updated_${taskId}_${key}` };
    }
  }

  // handoffs
  if (eventType.startsWith('handoff_')) {
    const handoffId = String(body?.handoffId ?? '').trim();
    if (!handoffId) throw new HttpError(400, 'INVALID_REQUEST');
    const h = await getDoc(ctx, `projects/${seg(projectId)}/handoffs/${seg(handoffId)}`);
    if (!h) throw new HttpError(404, 'HANDOFF_NOT_FOUND');
    const created = eventType === 'handoff_created';
    return {
      recipients: created ? uniq([h.receiverId], uid) : uniq([h.receiverId, h.initiatorId], uid),
      type: eventType,
      category: 'projects',
      title: created ? 'New handoff' : 'Handoff updated',
      body: `${String(h.title ?? 'A handoff')} needs your attention.`,
      navigationTarget: 'project_workspace',
      notificationId: `${eventType}_${safeId(handoffId)}_${eventKey || safeId(h.updatedAt ?? 'v1')}`,
      actorId: uid,
      entity: { type: 'handoff', id: handoffId },
      ids: { projectId, handoffId },
    };
  }

  // member changes: only a leader may trigger them
  if (eventType.startsWith('member_')) {
    if (!isLeader(info, uid)) throw new HttpError(403, 'FORBIDDEN');
    const target = String(body?.targetUid ?? '').trim();
    if (!target || target === uid) throw new HttpError(400, 'INVALID_REQUEST');
    if (eventType !== 'member_removed' && !info.everyone.has(target)) throw new HttpError(409, 'TARGET_NOT_MEMBER');
    const text =
      eventType === 'member_added'
        ? { title: 'You joined a project', body: 'You were added to a project workspace.', target: 'project_workspace' }
        : eventType === 'member_role_changed'
          ? { title: 'Your project role changed', body: 'Your project permissions were updated.', target: 'project_workspace' }
          : { title: 'Project membership removed', body: 'You no longer have access to this project.', target: 'notifications' };
    return {
      recipients: [target],
      type: eventType,
      category: 'team',
      title: text.title,
      body: text.body,
      navigationTarget: text.target,
      notificationId: `${eventType}_${safeId(projectId, 28)}_${safeId(target, 28)}_${eventKey || Date.now()}`,
      actorId: uid,
      entity: projectEntity,
      ids: { projectId },
    };
  }

  throw new HttpError(400, 'INVALID_REQUEST');
}

// -------------------------------------------------------- meeting reminders

async function runReminders(env: Env): Promise<Json> {
  const budget = new Budget();
  const ctx = await makeCtx(env, budget);
  const tz = env.APP_TIME_ZONE || 'Africa/Cairo';
  const now = Date.now();
  const from = new Date(now - 3 * 60_000).toISOString();
  const to = new Date(now + REMINDER_WINDOW_MIN * 60_000).toISOString();

  const res = await budget.fetch(`${ctx.base}:runQuery`, {
    method: 'POST',
    headers: { authorization: `Bearer ${ctx.access}`, 'content-type': 'application/json' },
    body: JSON.stringify({
      structuredQuery: {
        from: [{ collectionId: 'meetings', allDescendants: true }],
        where: {
          compositeFilter: {
            op: 'AND',
            filters: [
              { fieldFilter: { field: { fieldPath: 'scheduledAt' }, op: 'GREATER_THAN', value: { timestampValue: from } } },
              { fieldFilter: { field: { fieldPath: 'scheduledAt' }, op: 'LESS_THAN_OR_EQUAL', value: { timestampValue: to } } },
            ],
          },
        },
        limit: 30,
      },
    }),
  });
  if (!res.ok) {
    // Most common cause: the collection-group index for meetings.scheduledAt is not deployed yet.
    const text = (await res.text()).slice(0, 500);
    console.log(JSON.stringify({ cron: 'reminders', error: `RUN_QUERY_${res.status}`, text }));
    return { error: res.status };
  }
  const rows = await res.json();
  if (!Array.isArray(rows)) throw new Error('Invalid meeting query response');
  const summary: Json[] = [];
  for (const row of rows) {
    if (!row.document) continue;
    const parts = String(row.document.name).split('/');
    const mid = parts[parts.length - 1];
    const pid = parts[parts.length - 3];
    const m = parseFields(row.document.fields);
    if (m.status === 'cancelled' || m.status === 'completed' || m.calendarSyncStatus !== 'created') continue;
    const startMs = new Date(String(m.scheduledAt)).getTime();
    const minsLeft = Math.ceil((startMs - now) / 60_000);
    const kind = minsLeft <= 2 ? 'starting' : 'soon';
    let recipients: string[] = Array.isArray(m.participantIds) ? m.participantIds.map(String) : [];
    if (m.organizerId) recipients.push(String(m.organizerId));
    if (recipients.length === 0 && budget.left() > 6) recipients = [...(await loadProject(ctx, pid)).everyone];
    const name = String(m.title ?? 'Team meeting');
    const plan: Plan = {
      recipients: uniq(recipients, ''),
      type: 'meeting_reminder',
      category: 'projects',
      title: kind === 'starting' ? 'Meeting starting now' : `Meeting in ${Math.max(minsLeft, 1)} min`,
      body: kind === 'starting' ? `${name} is starting now. Tap to join.` : `${name} starts at ${formatWhen(m.scheduledAt, tz)}.`,
      navigationTarget: 'project_meeting_room',
      notificationId: `${mid}_reminder_${kind}_${startMs}`,
      actorId: String(m.organizerId ?? ''),
      entity: { type: 'meeting', id: mid },
      ids: { projectId: pid, meetingId: mid },
      ttl: '900s',
    };
    const stats = await deliver(ctx, plan);
    summary.push({ meetingId: mid, kind, ...stats });
  }
  console.log(JSON.stringify({ cron: 'reminders', meetings: rows.length, summary, subrequests: budget.used }));
  return { meetings: rows.length, summary };
}

// ------------------------------------------------------------------ worker

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const origin = request.headers.get('Origin') ?? '';
    const cors = {
      'access-control-allow-origin': env.ALLOWED_ORIGIN || origin || '*',
      'access-control-allow-methods': 'POST, OPTIONS',
      'access-control-allow-headers': 'authorization, content-type',
    };
    const reply = (data: Json, status = 200) =>
      new Response(JSON.stringify(data), {
        status,
        headers: { ...cors, 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
      });

    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
    if (request.method !== 'POST') return reply({ error: 'METHOD_NOT_ALLOWED' }, 405);

    const budget = new Budget();
    let eventType = '';
    try {
      const auth = request.headers.get('Authorization') ?? '';
      if (!auth.startsWith('Bearer ')) throw new HttpError(401, 'UNAUTHENTICATED');
      let body: any;
      try {
        body = await request.json();
      } catch {
        throw new HttpError(400, 'INVALID_REQUEST');
      }
      eventType = String(body?.eventType ?? '').trim();
      if (!(EVENT_TYPES as readonly string[]).includes(eventType)) throw new HttpError(400, 'INVALID_REQUEST');

      const uid = await verifyFirebaseUser(auth.slice(7), env, budget);
      const ctx = await makeCtx(env, budget);
      const plan = await buildPlan(ctx, uid, eventType as EventType, body);
      const stats = await deliver(ctx, plan);
      const out = { ok: true, eventType, ...stats, truncated: stats.skippedForBudget > 0, subrequests: budget.used };
      console.log(JSON.stringify({ ...out, notificationId: plan.notificationId }));
      return reply(out);
    } catch (error) {
      const status = error instanceof HttpError ? error.status : 500;
      const code = error instanceof Error ? error.message : 'INTERNAL_ERROR';
      // wrangler tail shows "Ok" for any handled response, so log the real outcome.
      console.log(JSON.stringify({ ok: false, eventType, status, error: code }));
      return reply({ error: code }, status);
    }
  },

  async scheduled(_event: unknown, env: Env, ctx: { waitUntil(p: Promise<unknown>): void }): Promise<void> {
    ctx.waitUntil(
      runReminders(env).catch((e) => console.log(JSON.stringify({ cron: 'reminders', error: String(e?.message ?? e) }))),
    );
  },
};

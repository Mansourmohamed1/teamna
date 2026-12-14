export interface Env {
  FIREBASE_PROJECT_ID: string;
  FIREBASE_CLIENT_EMAIL: string;
  FIREBASE_PRIVATE_KEY: string;
}

type NotificationCategory = 'projects' | 'tasks' | 'team';

interface NotificationPayload {
  recipientId: string;
  eventId: string;
  type: string;
  category: NotificationCategory;
  title: string;
  body: string;
  actorId?: string;
  actorName?: string;
  projectId?: string;
  taskId?: string;
  applicationId?: string;
  handoffId?: string;
  relatedEntityType?: string;
  relatedEntityId?: string;
  navigationTarget: string;
}

interface JwkKey {
  kid: string;
  kty: string;
  alg: string;
  n: string;
  e: string;
}

const JWKS_URL =
  'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';

let cachedJwks: { keys: JwkKey[]; expiresAt: number } | null = null;
let cachedOAuth: { token: string; expiresAt: number } | null = null;

function base64UrlToUint8Array(input: string): Uint8Array {
  const pad = '='.repeat((4 - (input.length % 4)) % 4);
  const base64 = (input + pad).replace(/-/g, '+').replace(/_/g, '/');
  const raw = atob(base64);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

function uint8ArrayToBase64Url(bytes: Uint8Array): string {
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function getGoogleJwks(): Promise<JwkKey[]> {
  const now = Date.now();
  if (cachedJwks && cachedJwks.expiresAt > now) {
    return cachedJwks.keys;
  }
  const res = await fetch(JWKS_URL);
  if (!res.ok) throw new Error(`JWKS fetch failed: ${res.status}`);
  const data = (await res.json()) as { keys: JwkKey[] };
  cachedJwks = { keys: data.keys, expiresAt: now + 3600 * 1000 };
  return data.keys;
}

async function verifyFirebaseIdToken(
  token: string,
  projectId: string
): Promise<string> {
  const parts = token.split('.');
  if (parts.length !== 3) throw new Error('Malformed JWT');
  const [headerB64, payloadB64, sigB64] = parts;

  const header = JSON.parse(
    new TextDecoder().decode(base64UrlToUint8Array(headerB64))
  ) as { alg?: string; kid?: string };
  if (header.alg !== 'RS256' || !header.kid) {
    throw new Error('Invalid JWT header');
  }

  const payload = JSON.parse(
    new TextDecoder().decode(base64UrlToUint8Array(payloadB64))
  ) as {
    aud?: string;
    iss?: string;
    sub?: string;
    iat?: number;
    exp?: number;
  };

  const nowSec = Math.floor(Date.now() / 1000);
  if (payload.aud !== projectId) throw new Error('Invalid audience');
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) {
    throw new Error('Invalid issuer');
  }
  if (!payload.sub || payload.sub.trim() === '') throw new Error('Missing sub');
  if (!payload.iat || payload.iat > nowSec + 60) throw new Error('Invalid iat');
  if (!payload.exp || payload.exp <= nowSec) throw new Error('Token expired');

  const keys = await getGoogleJwks();
  const jwk = keys.find((k) => k.kid === header.kid);
  if (!jwk) throw new Error('Unknown kid');

  const cryptoKey = await crypto.subtle.importKey(
    'jwk',
    jwk,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['verify']
  );

  const valid = await crypto.subtle.verify(
    'RSASSA-PKCS1-v1_5',
    cryptoKey,
    base64UrlToUint8Array(sigB64),
    new TextEncoder().encode(`${headerB64}.${payloadB64}`)
  );
  if (!valid) throw new Error('Invalid JWT signature');
  return payload.sub;
}

async function getGoogleAccessToken(env: Env): Promise<string> {
  const now = Date.now();
  if (cachedOAuth && cachedOAuth.expiresAt > now + 60_000) {
    return cachedOAuth.token;
  }

  if (!env.FIREBASE_CLIENT_EMAIL?.trim() || !env.FIREBASE_PRIVATE_KEY?.trim()) {
    throw new Error('Missing Firebase service-account secrets');
  }

  const nowSec = Math.floor(now / 1000);
  const header = uint8ArrayToBase64Url(
    new TextEncoder().encode(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))
  );
  const claim = uint8ArrayToBase64Url(
    new TextEncoder().encode(
      JSON.stringify({
        iss: env.FIREBASE_CLIENT_EMAIL,
        scope:
          'https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging',
        aud: 'https://oauth2.googleapis.com/token',
        iat: nowSec,
        exp: nowSec + 3600,
      })
    )
  );

  const pemBody = env.FIREBASE_PRIVATE_KEY.trim()
    .replace(/^["']|["']$/g, '')
    .replace(/\\n/g, '\n')
    .replace('-----BEGIN PRIVATE KEY-----', '')
    .replace('-----END PRIVATE KEY-----', '')
    .replace(/[^A-Za-z0-9+/=]/g, '');
  const keyBytes = Uint8Array.from(atob(pemBody), (c) => c.charCodeAt(0));

  const privateKey = await crypto.subtle.importKey(
    'pkcs8',
    keyBytes,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign']
  );

  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    privateKey,
    new TextEncoder().encode(`${header}.${claim}`)
  );
  const assertion = `${header}.${claim}.${uint8ArrayToBase64Url(
    new Uint8Array(signature)
  )}`;

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${assertion}`,
  });
  if (!res.ok) throw new Error(`OAuth token error: ${res.status}`);
  const data = (await res.json()) as { access_token: string; expires_in: number };
  cachedOAuth = {
    token: data.access_token,
    expiresAt: now + data.expires_in * 1000,
  };
  return data.access_token;
}

function fsBase(projectId: string): string {
  return `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents`;
}

function strVal(fields: Record<string, any> | undefined, key: string): string {
  return fields?.[key]?.stringValue?.trim() ?? '';
}

function isValidId(value: string | undefined): value is string {
  return typeof value === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(value.trim());
}

async function getFirestoreDocWithMeta(
  env: Env,
  accessToken: string,
  path: string
): Promise<{ fields: Record<string, any>; updateTime?: string } | null> {
  const res = await fetch(`${fsBase(env.FIREBASE_PROJECT_ID)}/${path}`, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`Firestore read failed (${path}): ${res.status}`);
  const doc = (await res.json()) as {
    fields?: Record<string, any>;
    updateTime?: string;
  };
  return { fields: doc.fields ?? {}, updateTime: doc.updateTime };
}

async function getFirestoreDoc(
  env: Env,
  accessToken: string,
  path: string
): Promise<Record<string, any> | null> {
  const doc = await getFirestoreDocWithMeta(env, accessToken, path);
  return doc?.fields ?? null;
}

async function createNotificationIdempotent(
  env: Env,
  accessToken: string,
  input: NotificationPayload
): Promise<boolean> {
  if (!input.recipientId || input.recipientId === input.actorId) return false;

  const url = `${fsBase(env.FIREBASE_PROJECT_ID)}/users/${
    input.recipientId
  }/notifications?documentId=${encodeURIComponent(input.eventId)}`;

  const fields: Record<string, any> = {
    id: { stringValue: input.eventId },
    recipientId: { stringValue: input.recipientId },
    type: { stringValue: input.type },
    category: { stringValue: input.category },
    title: { stringValue: input.title },
    body: { stringValue: input.body },
    createdAt: { timestampValue: new Date().toISOString() },
    isRead: { booleanValue: false },
    pushStatus: { stringValue: 'pending' },
    navigationTarget: { stringValue: input.navigationTarget },
    eventId: { stringValue: input.eventId },
  };
  if (input.actorId) fields.actorId = { stringValue: input.actorId };
  if (input.actorName) fields.actorName = { stringValue: input.actorName };
  if (input.projectId) fields.projectId = { stringValue: input.projectId };
  if (input.taskId) fields.taskId = { stringValue: input.taskId };
  if (input.applicationId) {
    fields.applicationId = { stringValue: input.applicationId };
  }
  if (input.handoffId) fields.handoffId = { stringValue: input.handoffId };
  if (input.relatedEntityType) {
    fields.relatedEntityType = { stringValue: input.relatedEntityType };
  }
  if (input.relatedEntityId) {
    fields.relatedEntityId = { stringValue: input.relatedEntityId };
  }

  const res = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields }),
  });

  if (res.status === 409) return false; // Already exists -> idempotent no-op
  if (!res.ok) throw new Error(`Notification create failed: ${res.status}`);
  return true;
}

async function updatePushStatus(
  env: Env,
  accessToken: string,
  recipientId: string,
  eventId: string,
  pushStatus: 'sent' | 'failed'
): Promise<void> {
  const url = `${fsBase(env.FIREBASE_PROJECT_ID)}/users/${recipientId}/notifications/${encodeURIComponent(eventId)}?updateMask.fieldPaths=pushStatus`;
  const res = await fetch(url, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      fields: { pushStatus: { stringValue: pushStatus } },
    }),
  });
  if (!res.ok) {
    throw new Error(`Failed to update pushStatus: ${res.status}`);
  }
}

export async function sendFcmToUser(
  env: Env,
  accessToken: string,
  input: NotificationPayload
): Promise<'sent' | 'failed' | 'pending'> {
  const tokensUrl = `${fsBase(env.FIREBASE_PROJECT_ID)}/users/${
    input.recipientId
  }/fcmTokens`;
  const res = await fetch(tokensUrl, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  if (!res.ok) return 'failed';

  const data = (await res.json()) as {
    documents?: Array<{ name: string; fields?: Record<string, any> }>;
  };
  const docs = data.documents ?? [];
  if (docs.length === 0) return 'pending';

  const fcmUrl = `https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`;
  let anySuccess = false;

  await Promise.allSettled(
    docs.map(async (doc) => {
      const token = strVal(doc.fields, 'token');
      if (!token) return;
      const sendRes = await fetch(fcmUrl, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: input.title, body: input.body },
            data: {
              notificationId: input.eventId,
              type: input.type,
              category: input.category,
              navigationTarget: input.navigationTarget,
              projectId: input.projectId ?? '',
              taskId: input.taskId ?? '',
              applicationId: input.applicationId ?? '',
              handoffId: input.handoffId ?? '',
            },
            android: {
              priority: 'HIGH',
              notification: { channel_id: 't2mna_high_importance' },
            },
          },
        }),
      });
      if (sendRes.ok) {
        anySuccess = true;
        return;
      }
      // Delete token ONLY when FCM explicitly reports UNREGISTERED.
      if (sendRes.status === 404 || sendRes.status === 400) {
        const errBody = (await sendRes.json().catch(() => ({}))) as {
          error?: {
            status?: string;
            details?: Array<{ errorCode?: string }>;
          };
        };
        const isUnregistered =
          errBody.error?.status === 'UNREGISTERED' ||
          (errBody.error?.details ?? []).some(
            (d) => d.errorCode === 'UNREGISTERED'
          );
        if (isUnregistered) {
          await fetch(`https://firestore.googleapis.com/v1/${doc.name}`, {
            method: 'DELETE',
            headers: { Authorization: `Bearer ${accessToken}` },
          });
        }
      }
    })
  );

  return anySuccess ? 'sent' : 'failed';
}

async function tryAcquireRetryClaim(
  env: Env,
  accessToken: string,
  recipientId: string,
  eventId: string,
  updateTime: string
): Promise<boolean> {
  const url = `${fsBase(env.FIREBASE_PROJECT_ID)}/users/${recipientId}/notifications/${encodeURIComponent(eventId)}?updateMask.fieldPaths=pushStatus&updateMask.fieldPaths=createdAt&currentDocument.updateTime=${encodeURIComponent(updateTime)}`;
  const res = await fetch(url, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      fields: {
        pushStatus: { stringValue: 'pending' },
        createdAt: { timestampValue: new Date().toISOString() },
      },
    }),
  });
  if (res.status === 409 || res.status === 412) return false;
  if (!res.ok) throw new Error(`Failed to claim retry: ${res.status}`);
  return true;
}

export async function dispatchNotification(
  env: Env,
  accessToken: string,
  payload: NotificationPayload
): Promise<'sent' | 'failed' | 'pending' | 'skipped'> {
  const created = await createNotificationIdempotent(env, accessToken, payload);
  if (!created) {
    const existing = await getFirestoreDocWithMeta(
      env,
      accessToken,
      `users/${payload.recipientId}/notifications/${encodeURIComponent(payload.eventId)}`
    );
    if (!existing) return 'skipped';
    const existingStatus = strVal(existing.fields, 'pushStatus');
    if (existingStatus === 'sent') {
      return 'skipped';
    }
    if (existingStatus === 'pending') {
      const claimedAtStr = existing.fields.createdAt?.timestampValue as string | undefined;
      const claimedAtMs = claimedAtStr ? Date.parse(claimedAtStr) : 0;
      if (claimedAtMs > 0 && Date.now() - claimedAtMs < 30_000) {
        return 'skipped';
      }
    }
    if (!existing.updateTime) return 'skipped';
    const claimed = await tryAcquireRetryClaim(
      env,
      accessToken,
      payload.recipientId,
      payload.eventId,
      existing.updateTime
    );
    if (!claimed) return 'skipped';
  }
  const status = await sendFcmToUser(env, accessToken, payload);
  if (status === 'sent' || status === 'failed') {
    await updatePushStatus(env, accessToken, payload.recipientId, payload.eventId, status);
  }
  return status;
}

async function dispatch(
  env: Env,
  accessToken: string,
  payload: NotificationPayload
): Promise<'sent' | 'failed' | 'pending' | 'skipped'> {
  return dispatchNotification(env, accessToken, payload);
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method !== 'POST') {
      return new Response('Method Not Allowed', { status: 405 });
    }

    const authHeader = request.headers.get('Authorization') ?? '';
    const idToken = authHeader.startsWith('Bearer ')
      ? authHeader.slice(7).trim()
      : '';
    if (!idToken) return new Response('Unauthorized', { status: 401 });

    let callerUid: string;
    try {
      callerUid = await verifyFirebaseIdToken(idToken, env.FIREBASE_PROJECT_ID);
    } catch {
      return new Response('Invalid token', { status: 401 });
    }

    const url = new URL(request.url);
    const rawBody = await request.json().catch(() => null);
    if (!rawBody || typeof rawBody !== 'object' || Array.isArray(rawBody)) {
      return new Response('Invalid JSON payload', { status: 400 });
    }
    const body = rawBody as Record<string, string>;
    if (body.eventId !== undefined && !isValidId(body.eventId)) {
      return new Response('Invalid eventId', { status: 400 });
    }
    const accessToken = await getGoogleAccessToken(env);

    try {
      switch (url.pathname) {
        case '/events/application-created': {
          const appId = body.applicationId?.trim();
          if (!isValidId(appId)) return new Response('Invalid applicationId', { status: 400 });
          const app = await getFirestoreDoc(env, accessToken, `applications/${appId}`);
          if (!app || strVal(app, 'applicantId') !== callerUid) {
            return new Response('Forbidden', { status: 403 });
          }
          const projectId = strVal(app, 'projectId');
          const project = await getFirestoreDoc(env, accessToken, `projects/${projectId}`);
          const leaderId = strVal(project ?? undefined, 'createdByUserId');
          if (leaderId && leaderId !== callerUid) {
            await dispatch(env, accessToken, {
              recipientId: leaderId,
              eventId: body.eventId || `app_created_${appId}`,
              type: 'application_received',
              category: 'projects',
              title: 'New Project Application',
              body: `Someone applied to join ${strVal(project ?? undefined, 'projectName') || 'your project'}.`,
              actorId: callerUid,
              projectId,
              applicationId: appId,
              relatedEntityType: 'application',
              relatedEntityId: appId,
              navigationTarget: 'application_details',
            });
          }
          return Response.json({ ok: true });
        }

        case '/events/application-updated': {
          const appId = body.applicationId?.trim();
          if (!isValidId(appId)) return new Response('Invalid applicationId', { status: 400 });
          const app = await getFirestoreDoc(env, accessToken, `applications/${appId}`);
          if (!app) return new Response('Not found', { status: 404 });
          const projectId = strVal(app, 'projectId');
          const project = await getFirestoreDoc(env, accessToken, `projects/${projectId}`);
          const member = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/members/${callerUid}`
          );
          const isLeader = strVal(project ?? undefined, 'createdByUserId') === callerUid;
          const canManage =
            isLeader ||
            member?.permissions?.mapValue?.fields?.manageApplications?.booleanValue === true;
          if (!canManage) return new Response('Forbidden', { status: 403 });

          const status = strVal(app, 'status').toLowerCase();
          if (status !== 'accepted' && status !== 'rejected') {
            return Response.json({ ok: true, skipped: true });
          }
          const applicantId = strVal(app, 'applicantId');
          const projectName = strVal(project ?? undefined, 'projectName') || 'your project';
          await dispatch(env, accessToken, {
            recipientId: applicantId,
            eventId: body.eventId || `app_${status}_${appId}`,
            type: status === 'accepted' ? 'application_accepted' : 'application_rejected',
            category: 'projects',
            title: status === 'accepted' ? 'Application Accepted!' : 'Application Update',
            body:
              status === 'accepted'
                ? `Your application to ${projectName} was accepted.`
                : `Your application to ${projectName} was reviewed.`,
            actorId: callerUid,
            projectId,
            applicationId: appId,
            relatedEntityType: 'application',
            relatedEntityId: appId,
            navigationTarget:
              status === 'accepted' ? 'project_workspace' : 'application_details',
          });
          return Response.json({ ok: true });
        }

        case '/events/task-created':
        case '/events/task-updated': {
          const projectId = body.projectId?.trim();
          const taskId = body.taskId?.trim();
          if (!isValidId(projectId) || !isValidId(taskId)) {
            return new Response('Invalid projectId/taskId', { status: 400 });
          }
          const project = await getFirestoreDoc(env, accessToken, `projects/${projectId}`);
          if (!project) return new Response('Not found', { status: 404 });
          const member = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/members/${callerUid}`
          );
          if (!member) return new Response('Forbidden', { status: 403 });
          const task = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/tasks/${taskId}`
          );
          if (!task) return new Response('Not found', { status: 404 });
          const isLeader = strVal(project, 'createdByUserId') === callerUid;
          const perms = member.permissions?.mapValue?.fields;
          const canManageTasks =
            isLeader ||
            perms?.manageTasks?.booleanValue === true ||
            perms?.createTasks?.booleanValue === true ||
            perms?.assignTasks?.booleanValue === true;
          const isTaskParticipant =
            strVal(task, 'reporterId') === callerUid ||
            strVal(task, 'assigneeId') === callerUid;
          if (!canManageTasks && !isTaskParticipant) {
            return new Response('Forbidden', { status: 403 });
          }
          const assigneeId = strVal(task, 'assigneeId');
          if (assigneeId && assigneeId !== callerUid) {
            const title = strVal(task, 'title') || 'a task';
            const status = strVal(task, 'status').toLowerCase();
            const isDone = status === 'done' || status === 'completed';
            const isBlocked = status === 'blocked';
            await dispatch(env, accessToken, {
              recipientId: assigneeId,
              eventId: body.eventId || `task_${url.pathname.split('-')[1]}_${taskId}`,
              type: isDone
                ? 'task_completed'
                : isBlocked
                ? 'task_blocked'
                : 'task_assigned',
              category: 'tasks',
              title: isDone
                ? 'Task Completed'
                : isBlocked
                ? 'Task Blocked'
                : 'Task Update',
              body: `"${title}" was updated.`,
              actorId: callerUid,
              projectId,
              taskId,
              relatedEntityType: 'task',
              relatedEntityId: taskId,
              navigationTarget: 'task_board',
            });
          }
          return Response.json({ ok: true });
        }

        case '/events/task-comment-created': {
          const projectId = body.projectId?.trim();
          const taskId = body.taskId?.trim();
          const commentId = body.commentId?.trim();
          if (!isValidId(projectId) || !isValidId(taskId) || !isValidId(commentId)) {
            return new Response('Invalid parameters', { status: 400 });
          }
          const comment = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/tasks/${taskId}/comments/${commentId}`
          );
          if (!comment || strVal(comment, 'authorId') !== callerUid) {
            return new Response('Forbidden', { status: 403 });
          }
          const task = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/tasks/${taskId}`
          );
          if (!task) return new Response('Not found', { status: 404 });
          const recipients = new Set<string>();
          const assigneeId = strVal(task, 'assigneeId');
          const reporterId = strVal(task, 'reporterId');
          if (assigneeId && assigneeId !== callerUid) recipients.add(assigneeId);
          if (reporterId && reporterId !== callerUid) recipients.add(reporterId);
          for (const recipientId of recipients) {
            await dispatch(env, accessToken, {
              recipientId,
              eventId: `task_comment_${commentId}_${recipientId}`,
              type: 'task_comment',
              category: 'tasks',
              title: 'New Task Comment',
              body: `New comment on "${strVal(task, 'title') || 'a task'}".`,
              actorId: callerUid,
              projectId,
              taskId,
              relatedEntityType: 'task',
              relatedEntityId: taskId,
              navigationTarget: 'task_board',
            });
          }
          return Response.json({ ok: true });
        }

        case '/events/member-removed':
        case '/events/member-changed': {
          const projectId = body.projectId?.trim();
          const targetUid = body.targetUid?.trim();
          if (!isValidId(projectId) || !isValidId(targetUid)) {
            return new Response('Invalid projectId/targetUid', { status: 400 });
          }
          const project = await getFirestoreDoc(env, accessToken, `projects/${projectId}`);
          if (!project) return new Response('Not found', { status: 404 });
          const targetMember = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/members/${targetUid}`
          );
          const isLeader = strVal(project, 'createdByUserId') === callerUid;
          if (!isLeader) {
            return new Response('Forbidden', { status: 403 });
          }
          const isRemoved = url.pathname === '/events/member-removed';
          if (isRemoved && targetMember) {
            return new Response('Member still exists', { status: 409 });
          }
          if (!isRemoved && !targetMember) {
            return new Response('Member not found', { status: 404 });
          }
          if (targetUid !== callerUid) {
            const result = await dispatch(env, accessToken, {
              recipientId: targetUid,
              eventId: body.eventId || `member_${projectId}_${targetUid}`,
              type: isRemoved ? 'member_removed' : 'member_role_changed',
              category: 'team',
              title: 'Team Membership Updated',
              body: `Your membership in ${strVal(project, 'projectName') || 'the project'} was updated.`,
              actorId: callerUid,
              projectId,
              relatedEntityType: 'project',
              relatedEntityId: projectId,
              navigationTarget: 'project_workspace',
            });
            if (result === 'pending' || result === 'failed') {
              return new Response('Push delivery pending', { status: 503 });
            }
          }
          return Response.json({ ok: true });
        }

        case '/events/handoff-created':
        case '/events/handoff-updated': {
          const projectId = body.projectId?.trim();
          const handoffId = body.handoffId?.trim();
          if (!isValidId(projectId) || !isValidId(handoffId)) {
            return new Response('Invalid projectId/handoffId', { status: 400 });
          }
          const member = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/members/${callerUid}`
          );
          if (!member) return new Response('Forbidden', { status: 403 });
          const handoff = await getFirestoreDoc(
            env,
            accessToken,
            `projects/${projectId}/handoffs/${handoffId}`
          );
          if (!handoff) return new Response('Not found', { status: 404 });
          const initiatorId = strVal(handoff, 'initiatorId');
          const receiverId = strVal(handoff, 'receiverId');
          const isCreated = url.pathname === '/events/handoff-created';
          const recipientId = isCreated ? receiverId : initiatorId;
          if (recipientId && recipientId !== callerUid) {
            const status = strVal(handoff, 'status').toLowerCase() || 'updated';
            await dispatch(env, accessToken, {
              recipientId,
              eventId:
                body.eventId ||
                (isCreated
                  ? `handoff_created_${handoffId}`
                  : `handoff_status_${handoffId}_${status}`),
              type: isCreated ? 'handoff_received' : 'handoff_updated',
              category: 'team',
              title: isCreated ? 'New Handoff Request' : 'Handoff Status Updated',
              body: isCreated
                ? 'You received a new handoff request.'
                : `Your handoff request is now ${status}.`,
              actorId: callerUid,
              projectId,
              handoffId,
              relatedEntityType: 'handoff',
              relatedEntityId: handoffId,
              navigationTarget: 'project_workspace',
            });
          }
          return Response.json({ ok: true });
        }

        default:
          return new Response('Not Found', { status: 404 });
      }
    } catch (e) {
      console.error('Worker error:', e);
      return new Response('Internal Server Error', { status: 500 });
    }
  },
};

import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { generateKeyPairSync, sign } from 'node:crypto';
import ts from 'typescript';

// Run the actual Worker handler with an isolated HTTP boundary. No Google
// credentials, network calls, or production data are used.
const moduleUrl = (source) => `data:text/javascript;base64,${Buffer.from(source).toString('base64')}`;
const transpile = (path) => ts.transpileModule(
  readFileSync(new URL(path, import.meta.url), 'utf8'),
  { compilerOptions: { module: ts.ModuleKind.ESNext, target: ts.ScriptTarget.ES2022 } },
).outputText;
const preferences = moduleUrl(transpile('../src/notificationPreferences.ts'));
const source = transpile('../src/index.ts')
  .replace("'./notificationPreferences'", JSON.stringify(preferences));
const { default: worker } = await import(moduleUrl(source));
const { privateKey, publicKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const jwk = { ...publicKey.export({ format: 'jwk' }), kid: 'test-key' };
const project = 'demo-worker-test';
const env = {
  FIREBASE_PROJECT_ID: project,
  FIREBASE_SERVICE_ACCOUNT_JSON: JSON.stringify({
    client_email: 'worker@example.test',
    private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
  }),
};
const token = (uid) => {
  const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${encode({ alg: 'RS256', kid: 'test-key' })}.${encode({
    aud: project, iss: `https://securetoken.google.com/${project}`, sub: uid,
    iat: now, exp: now + 3600,
  })}`;
  return `${unsigned}.${sign('RSA-SHA256', Buffer.from(unsigned), privateKey).toString('base64url')}`;
};
const fields = (data) => Object.fromEntries(Object.entries(data).map(([key, value]) =>
  [key, typeof value === 'boolean' ? { booleanValue: value } : { stringValue: value }]));
const doc = (name, data) => ({ name, fields: fields(data) });
const json = (data, status = 200) => new Response(JSON.stringify(data), { status });

test('Worker delivery, authorization, retries and preferences', async (t) => {
  const originalFetch = globalThis.fetch;
  const claims = new Map();
  const state = { preferences: null, fcmStatus: 200, pushes: 0, deletedTokens: 0 };
  globalThis.fetch = async (input, init = {}) => {
    const url = new URL(input);
    const method = init.method ?? 'GET';
    const path = url.pathname;
    if (url.hostname === 'www.googleapis.com') return json({ keys: [jwk] });
    if (url.hostname === 'oauth2.googleapis.com') return json({ access_token: 'test-access' });
    if (url.hostname === 'fcm.googleapis.com') {
      state.pushes++;
      return json(state.fcmStatus === 200 ? { name: 'sent' } :
        { error: { details: [{ errorCode: state.fcmStatus === 404 ? 'UNREGISTERED' : 'UNAVAILABLE' }] } },
      state.fcmStatus);
    }
    if (url.hostname !== 'firestore.googleapis.com') throw new Error(`Unexpected host ${url.hostname}`);
    if (path.endsWith('/projects/p')) return json(doc('projects/p', { createdByUserId: 'owner', title: 'Project' }));
    if (path.endsWith('/projects/p/members')) return json({ documents: [
      doc('projects/p/members/owner', { leadershipRole: 'leader' }),
      doc('projects/p/members/member', { leadershipRole: 'member' }),
    ] });
    if (path.endsWith('/tasks/t')) return json(doc('projects/p/tasks/t', {
      title: 'Review', assigneeId: 'member', reporterId: 'owner', updatedAt: 'v1',
    }));
    if (path.endsWith('/notificationPreferences/member')) {
      return state.preferences ? json(doc('notificationPreferences/member', state.preferences)) : json({}, 404);
    }
    if (path.endsWith('/fcmTokens')) return json({ documents: [
      doc('projects/test/databases/(default)/documents/users/member/fcmTokens/device', { token: 'device-token' }),
    ] });
    if (method === 'POST' && path.endsWith('/users/member/notifications')) {
      const id = url.searchParams.get('documentId');
      if (claims.has(id)) return json({}, 409);
      claims.set(id, JSON.parse(init.body));
      return json({});
    }
    if (method === 'DELETE' && path.includes('/notifications/')) {
      claims.delete(path.split('/').at(-1));
      return json({});
    }
    if (method === 'DELETE' && path.includes('/fcmTokens/')) {
      state.deletedTokens++;
      return json({});
    }
    throw new Error(`Unexpected request ${method} ${url}`);
  };
  t.after(() => { globalThis.fetch = originalFetch; });
  const send = async (uid, eventKey, overrides = {}) => {
    const response = await worker.fetch(new Request('https://worker.test', {
      method: 'POST',
      headers: { authorization: `Bearer ${token(uid)}`, 'content-type': 'application/json' },
      body: JSON.stringify({ eventType: 'task_assigned', projectId: 'p', taskId: 't', eventKey, ...overrides }),
    }), env);
    return { status: response.status, body: await response.json() };
  };
  assert.equal((await worker.fetch(new Request('https://worker.test', { method: 'POST' }), env)).status, 401);
  assert.equal((await send('outsider', 'one')).status, 403);
  assert.equal((await send('owner', 'one', { eventType: 'unknown' })).status, 400);
  const first = await send('owner', 'one');
  assert.equal(first.body.notified, 1);
  assert.equal(first.body.pushesSent, 1);
  const duplicate = await send('owner', 'one');
  assert.equal(duplicate.body.alreadyNotified, 1);
  assert.equal(state.pushes, 1);
  assert.equal(claims.size, 1);
  state.preferences = { tasks: false };
  const muted = await send('owner', 'two');
  assert.equal(muted.body.notified, 1);
  assert.equal(muted.body.pushesSent, 0);
  assert.equal(claims.size, 2);
  state.preferences = null;
  state.fcmStatus = 503;
  const failed = await send('owner', 'three');
  assert.equal(failed.body.pushesFailed, 1);
  assert.equal(claims.size, 2, 'transient failure releases the claim');
  state.fcmStatus = 200;
  assert.equal((await send('owner', 'three')).body.pushesSent, 1);
  assert.equal(claims.size, 3);
  state.fcmStatus = 404;
  assert.equal((await send('owner', 'four')).body.pushesFailed, 1);
  assert.equal(state.deletedTokens, 1, 'unregistered device is removed');
  assert.equal(claims.size, 4, 'permanent device failure keeps the inbox notification');
});

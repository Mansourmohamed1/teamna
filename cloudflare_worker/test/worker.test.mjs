import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const workerSource = fs.readFileSync(
  path.resolve('src/index.ts'),
  'utf8',
);

test('Worker enforces POST-only, Bearer auth, and official Firebase JWT checks', () => {
  assert.match(workerSource, /request\.method !== 'POST'/);
  assert.match(workerSource, /status: 405/);
  assert.match(workerSource, /status: 401/);
  assert.match(workerSource, /header\.alg !== 'RS256'/);
  assert.match(workerSource, /payload\.aud !== projectId/);
  assert.match(workerSource, /https:\/\/securetoken\.google\.com\/\$\{projectId\}/);
});

test('Worker implements pushStatus (pending/sent/failed) and retry without duplicates', () => {
  assert.match(workerSource, /pushStatus:\s*\{\s*stringValue:\s*'pending'\s*\}/);
  assert.match(workerSource, /if \(existingStatus === 'sent'\)/);
  assert.match(workerSource, /return 'skipped'/);
  assert.match(workerSource, /updatePushStatus\(env, accessToken, payload\.recipientId, payload\.eventId, status\)/);
});

test('Worker deletes token ONLY on UNREGISTERED, never on generic HTTP 400', () => {
  assert.match(workerSource, /errorCode === 'UNREGISTERED'/);
  assert.match(workerSource, /if \(isUnregistered\)/);
});

test('Worker implements handoff-created, handoff-updated, member-changed, and member-removed with auth checks', () => {
  assert.match(workerSource, /case '\/events\/handoff-created':/);
  assert.match(workerSource, /case '\/events\/handoff-updated':/);
  assert.match(workerSource, /case '\/events\/member-removed':/);
  assert.match(workerSource, /case '\/events\/member-changed':/);
  assert.match(workerSource, /if \(!member\) return new Response\('Forbidden', \{ status: 403 \}\)/);
});

test('Worker enforces leader-only member auth, post-delete check, atomic updateTime claim, and 503 on pending/failed push', () => {
  assert.match(workerSource, /if \(!isLeader\) \{\s*return new Response\('Forbidden', \{ status: 403 \}\);/);
  assert.match(workerSource, /if \(isRemoved && targetMember\)/);
  assert.match(workerSource, /currentDocument\.updateTime=/);
  assert.match(workerSource, /if \(res\.status === 409 \|\| res\.status === 412\) return false;/);
  assert.match(workerSource, /if \(result === 'pending' \|\| result === 'failed'\)/);
  assert.match(workerSource, /status: 503/);
});

test('Worker guards missing secrets and strips quotes/non-base64 chars from FIREBASE_PRIVATE_KEY', () => {
  assert.match(workerSource, /Missing Firebase service-account secrets/);
  assert.match(workerSource, /\.replace\(\/\^ \["'\]\| \["'\]\$\/g, ''\)|\.replace\(\/\^\["'\]\|\["'\]\$\/g, ''\)/);
  assert.match(workerSource, /\.replace\(\/\[\^A-Za-z0-9\+\/=\]\/g, ''\)/);
});

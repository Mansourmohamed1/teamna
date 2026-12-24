import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import ts from 'typescript';

const source = readFileSync(new URL('../src/notificationPreferences.ts', import.meta.url), 'utf8');
const js = ts.transpileModule(source, { compilerOptions: { module: ts.ModuleKind.ESNext } }).outputText;
const { pushAllowed } = await import(`data:text/javascript;base64,${Buffer.from(js).toString('base64')}`);

test('push preferences retain defaults and respect category and global switches', () => {
  assert.equal(pushAllowed(null, 'task_assigned'), true);
  assert.equal(pushAllowed({ pushEnabled: false }, 'meeting_reminder'), false);
  assert.equal(pushAllowed({ tasks: false }, 'task_comment_created'), false);
  assert.equal(pushAllowed({ meetings: false }, 'meeting_rescheduled'), false);
  assert.equal(pushAllowed({ applicants: false }, 'application_accepted'), false);
  assert.equal(pushAllowed({ team: false }, 'member_removed'), false);
  assert.equal(pushAllowed({ tasks: false, meetings: true }, 'meeting_created'), true);
});

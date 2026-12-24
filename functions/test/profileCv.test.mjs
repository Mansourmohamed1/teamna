import test from 'node:test';
import assert from 'node:assert/strict';
import { canReadProfileCv } from '../lib/profileCv.js';

test('CV access requires the current file and explicit visitor visibility', () => {
  const cv = { fileId: 'current', visibility: 'private' };
  assert.equal(canReadProfileCv('owner', 'owner', 'current', cv), true);
  assert.equal(canReadProfileCv('visitor', 'owner', 'current', cv), false);
  assert.equal(canReadProfileCv('visitor', 'owner', 'current', { ...cv, visibility: 'members' }), true);
  assert.equal(canReadProfileCv('visitor', 'owner', 'old', { ...cv, visibility: 'members' }), false);
  assert.equal(canReadProfileCv('owner', 'owner', 'current', undefined), false);
});

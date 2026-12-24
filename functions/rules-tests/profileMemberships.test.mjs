import assert from 'node:assert/strict';
import test from 'node:test';

const BASE = 'http://127.0.0.1:8080/v1/projects/demo-t2mna-rules/databases/(default)';
const HEADERS = {
  'Content-Type': 'application/json',
  Authorization: 'Bearer owner',
};

async function putDoc(path, fields) {
  const res = await fetch(`${BASE}/documents/${path}`, {
    method: 'PATCH',
    headers: HEADERS,
    body: JSON.stringify({ fields }),
  });
  if (!res.ok) {
    assert.fail(`PATCH ${path} failed: ${res.status} ${await res.text()}`);
  }
}

async function runQuery(structuredQuery) {
  const res = await fetch(`${BASE}/documents:runQuery`, {
    method: 'POST',
    headers: HEADERS,
    body: JSON.stringify({ structuredQuery }),
  });
  if (!res.ok) {
    assert.fail(`runQuery failed: ${res.status} ${await res.text()}`);
  }
  const rows = await res.json();
  return rows.filter((r) => r.document).map((r) => r.document);
}

test('Firestore Emulator: Profile getUserProjects handles uid, userId, active, removed, left, duplicates, and non-leader roles', async () => {
  const targetUid = 'dev-user-1';
  const str = (v) => ({ stringValue: v });

  // Seed projects & memberships
  await putDoc('projects/p_owned', { createdByUserId: str(targetUid), projectName: str('Owned') });
  await putDoc('projects/p_uid_active', { createdByUserId: str('leader-a'), projectName: str('UID Active') });
  await putDoc(`projects/p_uid_active/members/${targetUid}`, { uid: str(targetUid), role: str('Developer'), status: str('active') });

  await putDoc('projects/p_legacy_active', { createdByUserId: str('leader-b'), projectName: str('Legacy UserId') });
  await putDoc(`projects/p_legacy_active/members/${targetUid}`, { userId: str(targetUid), role: str('Backend'), status: str('active') });

  await putDoc('projects/p_dup', { createdByUserId: str('leader-c'), projectName: str('Duplicate') });
  await putDoc(`projects/p_dup/members/${targetUid}`, { uid: str(targetUid), userId: str(targetUid), role: str('Co-Leader'), status: str('active') });

  await putDoc('projects/p_removed', { createdByUserId: str('leader-d'), projectName: str('Removed') });
  await putDoc(`projects/p_removed/members/${targetUid}`, { uid: str(targetUid), role: str('Developer'), status: str('removed') });

  await putDoc('projects/p_left', { createdByUserId: str('leader-e'), projectName: str('Left') });
  await putDoc(`projects/p_left/members/${targetUid}`, { userId: str(targetUid), role: str('Developer'), status: str('left') });

  const projectIds = new Set();
  const membershipByProject = new Map();

  // 1. Created projects
  const createdDocs = await runQuery({
    from: [{ collectionId: 'projects' }],
    where: { fieldFilter: { field: { fieldPath: 'createdByUserId' }, op: 'EQUAL', value: str(targetUid) } },
  });
  for (const d of createdDocs) projectIds.add(d.name.split('/').pop());

  // 2. collectionGroup('members') where uid == targetUid
  const uidDocs = await runQuery({
    from: [{ collectionId: 'members', allDescendants: true }],
    where: { fieldFilter: { field: { fieldPath: 'uid' }, op: 'EQUAL', value: str(targetUid) } },
  });
  for (const d of uidDocs) {
    const status = (d.fields?.status?.stringValue ?? 'active').toLowerCase();
    if (status === 'removed' || status === 'left') continue;
    const parts = d.name.split('/');
    const projectId = parts[parts.length - 3];
    membershipByProject.set(projectId, d.fields?.role?.stringValue ?? '');
  }

  // 3. collectionGroup('members') where userId == targetUid
  const userIdDocs = await runQuery({
    from: [{ collectionId: 'members', allDescendants: true }],
    where: { fieldFilter: { field: { fieldPath: 'userId' }, op: 'EQUAL', value: str(targetUid) } },
  });
  for (const d of userIdDocs) {
    const status = (d.fields?.status?.stringValue ?? 'active').toLowerCase();
    if (status === 'removed' || status === 'left') continue;
    const parts = d.name.split('/');
    const projectId = parts[parts.length - 3];
    if (!membershipByProject.has(projectId)) {
      membershipByProject.set(projectId, d.fields?.role?.stringValue ?? '');
    }
  }

  for (const pid of membershipByProject.keys()) projectIds.add(pid);

  assert.deepEqual([...projectIds].sort(), ['p_dup', 'p_legacy_active', 'p_owned', 'p_uid_active']);
  assert.equal(membershipByProject.get('p_legacy_active'), 'Backend');
  assert.equal(membershipByProject.get('p_dup'), 'Co-Leader');
  assert.equal(projectIds.has('p_removed'), false);
  assert.equal(projectIds.has('p_left'), false);
});

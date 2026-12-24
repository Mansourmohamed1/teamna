import * as admin from 'firebase-admin';
import { onRequest } from 'firebase-functions/v2/https';

export function canReadProfileCv(
  requester: string, owner: string, fileId: string,
  cv: Record<string, unknown> | undefined,
): boolean {
  return !!cv && cv.fileId === fileId &&
    (requester === owner || cv.visibility === 'members');
}

// The Storage object is never exposed as a permanent download URL to visitors.
export const getProfileCv = onRequest({ region: 'us-central1' }, async (req, res) => {
  res.set('Cache-Control', 'private, no-store');
  if (req.method !== 'POST') { res.status(405).json({ error: 'METHOD_NOT_ALLOWED' }); return; }
  const header = req.headers.authorization ?? '';
  if (!header.startsWith('Bearer ')) { res.status(401).json({ error: 'UNAUTHENTICATED' }); return; }
  let requester: string;
  try {
    requester = (await admin.auth().verifyIdToken(header.slice(7).trim(), true)).uid;
  } catch {
    res.status(401).json({ error: 'UNAUTHENTICATED' }); return;
  }
  const owner = String(req.body?.uid ?? '');
  const fileId = String(req.body?.fileId ?? '');
  if (!/^[A-Za-z0-9_-]{1,128}$/.test(owner) || !/^[A-Za-z0-9_-]{1,128}$/.test(fileId)) {
    res.status(400).json({ error: 'INVALID_REFERENCE' }); return;
  }
  try {
    const cv = (await admin.firestore().doc(`cvAccess/${owner}`).get()).data();
    if (!canReadProfileCv(requester, owner, fileId, cv)) {
      res.status(403).json({ error: 'PERMISSION_DENIED' }); return;
    }
    const file = admin.storage().bucket().file(`profileCvs/${owner}/${fileId}.pdf`);
    const [metadata] = await file.getMetadata();
    const size = Number(metadata.size);
    if (!Number.isFinite(size) || size < 1 || size > 10 * 1024 * 1024 || metadata.contentType !== 'application/pdf') {
      res.status(404).json({ error: 'CV_UNAVAILABLE' }); return;
    }
    if (req.body?.checkOnly === true) { res.status(200).json({ available: true }); return; }
    const [bytes] = await file.download();
    res.status(200).json({ data: bytes.toString('base64') });
  } catch (error) {
    console.error('Profile CV retrieval failed', error);
    res.status(404).json({ error: 'CV_UNAVAILABLE' });
  }
});

import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { accountDeletionPreview, executeAccountDeletion } from './accountDeletion';
import { assertRecentAuth } from './accountDeletionPolicy';

export const deleteMyAccount = onCall({ region: 'us-central1', timeoutSeconds: 540, memory: '1GiB' }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'UNAUTHENTICATED');
  const operation = String(request.data?.operation ?? 'preview');
  if (operation === 'preview') return accountDeletionPreview(uid);
  if (operation !== 'delete') throw new HttpsError('invalid-argument', 'INVALID_OPERATION');
  assertRecentAuth(request);
  const actions = Array.isArray(request.data?.actions) ? request.data.actions : [];
  return executeAccountDeletion(uid, actions);
});


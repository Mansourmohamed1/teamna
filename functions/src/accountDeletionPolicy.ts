import { HttpsError, type CallableRequest } from 'firebase-functions/v2/https';

export type ProjectDeletionChoice = { action?: 'transfer' | 'delete'; targetUid?: string };

export const deletedUserMarker = 'deleted-user';

export function anonymizeChatMessagePatch() {
  return { senderId: deletedUserMarker, senderName: 'Deleted user', senderPhotoUrl: null };
}

export function validateProjectDeletionChoice(hasOtherActiveMembers: boolean, choice: ProjectDeletionChoice | undefined, activeTargetUids: ReadonlySet<string>) {
  if (!hasOtherActiveMembers || choice?.action === 'delete') return;
  if (!choice) throw new HttpsError('failed-precondition', 'OWNED_PROJECTS_NEED_ACTION');
  if (choice.action !== 'transfer' || !choice.targetUid || !activeTargetUids.has(choice.targetUid)) {
    throw new HttpsError('invalid-argument', 'INVALID_TRANSFER_TARGET');
  }
}

export function assertRecentAuth(request: CallableRequest<unknown>, nowSeconds = Date.now() / 1000) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'UNAUTHENTICATED');
  const authTime = Number(request.auth.token.auth_time ?? 0);
  if (!authTime || nowSeconds - authTime > 300 || authTime > nowSeconds + 30) {
    throw new HttpsError('failed-precondition', 'RECENT_LOGIN_REQUIRED');
  }
  return request.auth.uid;
}

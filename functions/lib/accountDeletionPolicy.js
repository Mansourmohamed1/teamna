"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.deletedUserMarker = void 0;
exports.anonymizeChatMessagePatch = anonymizeChatMessagePatch;
exports.validateProjectDeletionChoice = validateProjectDeletionChoice;
exports.assertRecentAuth = assertRecentAuth;
const https_1 = require("firebase-functions/v2/https");
exports.deletedUserMarker = 'deleted-user';
function anonymizeChatMessagePatch() {
    return { senderId: exports.deletedUserMarker, senderName: 'Deleted user', senderPhotoUrl: null };
}
function validateProjectDeletionChoice(hasOtherActiveMembers, choice, activeTargetUids) {
    if (!hasOtherActiveMembers || choice?.action === 'delete')
        return;
    if (!choice)
        throw new https_1.HttpsError('failed-precondition', 'OWNED_PROJECTS_NEED_ACTION');
    if (choice.action !== 'transfer' || !choice.targetUid || !activeTargetUids.has(choice.targetUid)) {
        throw new https_1.HttpsError('invalid-argument', 'INVALID_TRANSFER_TARGET');
    }
}
function assertRecentAuth(request, nowSeconds = Date.now() / 1000) {
    if (!request.auth)
        throw new https_1.HttpsError('unauthenticated', 'UNAUTHENTICATED');
    const authTime = Number(request.auth.token.auth_time ?? 0);
    if (!authTime || nowSeconds - authTime > 300 || authTime > nowSeconds + 30) {
        throw new https_1.HttpsError('failed-precondition', 'RECENT_LOGIN_REQUIRED');
    }
    return request.auth.uid;
}
//# sourceMappingURL=accountDeletionPolicy.js.map
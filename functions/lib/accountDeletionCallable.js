"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.deleteMyAccount = void 0;
const https_1 = require("firebase-functions/v2/https");
const accountDeletion_1 = require("./accountDeletion");
const accountDeletionPolicy_1 = require("./accountDeletionPolicy");
exports.deleteMyAccount = (0, https_1.onCall)({ region: 'us-central1', timeoutSeconds: 540, memory: '1GiB' }, async (request) => {
    const uid = request.auth?.uid;
    if (!uid)
        throw new https_1.HttpsError('unauthenticated', 'UNAUTHENTICATED');
    const operation = String(request.data?.operation ?? 'preview');
    if (operation === 'preview')
        return (0, accountDeletion_1.accountDeletionPreview)(uid);
    if (operation !== 'delete')
        throw new https_1.HttpsError('invalid-argument', 'INVALID_OPERATION');
    (0, accountDeletionPolicy_1.assertRecentAuth)(request);
    const actions = Array.isArray(request.data?.actions) ? request.data.actions : [];
    return (0, accountDeletion_1.executeAccountDeletion)(uid, actions);
});
//# sourceMappingURL=accountDeletionCallable.js.map
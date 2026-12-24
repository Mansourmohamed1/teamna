"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.getProfileCv = void 0;
exports.canReadProfileCv = canReadProfileCv;
const admin = __importStar(require("firebase-admin"));
const https_1 = require("firebase-functions/v2/https");
function canReadProfileCv(requester, owner, fileId, cv) {
    return !!cv && cv.fileId === fileId &&
        (requester === owner || cv.visibility === 'members');
}
// The Storage object is never exposed as a permanent download URL to visitors.
exports.getProfileCv = (0, https_1.onRequest)({ region: 'us-central1' }, async (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    if (req.method !== 'POST') {
        res.status(405).json({ error: 'METHOD_NOT_ALLOWED' });
        return;
    }
    const header = req.headers.authorization ?? '';
    if (!header.startsWith('Bearer ')) {
        res.status(401).json({ error: 'UNAUTHENTICATED' });
        return;
    }
    let requester;
    try {
        requester = (await admin.auth().verifyIdToken(header.slice(7).trim(), true)).uid;
    }
    catch {
        res.status(401).json({ error: 'UNAUTHENTICATED' });
        return;
    }
    const owner = String(req.body?.uid ?? '');
    const fileId = String(req.body?.fileId ?? '');
    if (!/^[A-Za-z0-9_-]{1,128}$/.test(owner) || !/^[A-Za-z0-9_-]{1,128}$/.test(fileId)) {
        res.status(400).json({ error: 'INVALID_REFERENCE' });
        return;
    }
    try {
        const cv = (await admin.firestore().doc(`cvAccess/${owner}`).get()).data();
        if (!canReadProfileCv(requester, owner, fileId, cv)) {
            res.status(403).json({ error: 'PERMISSION_DENIED' });
            return;
        }
        const file = admin.storage().bucket().file(`profileCvs/${owner}/${fileId}.pdf`);
        const [metadata] = await file.getMetadata();
        const size = Number(metadata.size);
        if (!Number.isFinite(size) || size < 1 || size > 10 * 1024 * 1024 || metadata.contentType !== 'application/pdf') {
            res.status(404).json({ error: 'CV_UNAVAILABLE' });
            return;
        }
        if (req.body?.checkOnly === true) {
            res.status(200).json({ available: true });
            return;
        }
        const [bytes] = await file.download();
        res.status(200).json({ data: bytes.toString('base64') });
    }
    catch (error) {
        console.error('Profile CV retrieval failed', error);
        res.status(404).json({ error: 'CV_UNAVAILABLE' });
    }
});
//# sourceMappingURL=profileCv.js.map
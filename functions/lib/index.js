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
exports.deleteMyAccount = exports.notifyTeamWhenMeetingReady = exports.processMeetingReminders = exports.acceptProjectInvitation = exports.upsertProjectRole = exports.deleteProjectRole = exports.removeProjectMember = exports.transferProjectOwnership = exports.updateMeetingWithGoogleCalendar = exports.cancelMeetingWithGoogleCalendar = exports.createMeetingWithGoogleMeet = exports.googleConnectionStatus = exports.disconnectGoogleCalendar = exports.googleAuthCallback = exports.googleAuthUrl = exports.getProfileCv = void 0;
const admin = __importStar(require("firebase-admin"));
const https_1 = require("firebase-functions/v2/https");
var profileCv_1 = require("./profileCv");
Object.defineProperty(exports, "getProfileCv", { enumerable: true, get: function () { return profileCv_1.getProfileCv; } });
const scheduler_1 = require("firebase-functions/v2/scheduler");
const firestore_1 = require("firebase-functions/v2/firestore");
const ownershipTransfer_1 = require("./ownershipTransfer");
const memberRemoval_1 = require("./memberRemoval");
const invitationAcceptance_1 = require("./invitationAcceptance");
const projectRoleManagement_1 = require("./projectRoleManagement");
const googleapis_1 = require("googleapis");
const googleCalendarService_1 = require("./googleCalendarService");
if (!admin.apps.length) {
    admin.initializeApp();
}
const db = admin.firestore();
function createOAuth2Client() {
    const clientId = process.env.GOOGLE_OAUTH_CLIENT_ID ?? '';
    const clientSecret = process.env.GOOGLE_OAUTH_CLIENT_SECRET ?? '';
    const redirectUri = process.env.GOOGLE_OAUTH_REDIRECT_URI ?? '';
    if (!clientId || !clientSecret || !redirectUri) {
        throw new Error('GOOGLE_OAUTH_CONFIGURATION_MISSING');
    }
    return new googleapis_1.google.auth.OAuth2(clientId, clientSecret, redirectUri);
}
function sendSafeOAuthError(res, err) {
    const code = err instanceof Error ? err.message : 'OAUTH_START_FAILED';
    const status = code === 'UNAUTHENTICATED'
        ? 401
        : code === 'GOOGLE_OAUTH_CONFIGURATION_MISSING'
            ? 503
            : 500;
    res.status(status).json({ error: code });
}
function createCalendarClient(refreshToken) {
    const auth = createOAuth2Client();
    auth.setCredentials({ refresh_token: refreshToken });
    const cal = googleapis_1.google.calendar({ version: 'v3', auth });
    return {
        async insertEvent(params) {
            const res = await cal.events.insert({
                calendarId: params.calendarId,
                conferenceDataVersion: params.conferenceDataVersion,
                sendUpdates: params.sendUpdates,
                requestBody: params.requestBody,
            });
            return res.data;
        },
        async getEvent(params) {
            const res = await cal.events.get({
                calendarId: params.calendarId,
                eventId: params.eventId,
            });
            return res.data;
        },
        async patchEvent(params) {
            await cal.events.patch({
                calendarId: params.calendarId,
                eventId: params.eventId,
                sendUpdates: params.sendUpdates,
                requestBody: params.requestBody,
            });
        },
        async cancelEvent(params) {
            await cal.events.delete({
                calendarId: params.calendarId,
                eventId: params.eventId,
                sendUpdates: params.sendUpdates,
            });
        },
    };
}
const service = new googleCalendarService_1.GoogleCalendarService(db, createCalendarClient, {
    sendEachForMulticast: (message) => admin.messaging().sendEachForMulticast(message),
});
async function requireUid(authHeader) {
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        throw new Error('UNAUTHENTICATED');
    }
    const token = authHeader.slice('Bearer '.length).trim();
    const decoded = await admin.auth().verifyIdToken(token);
    return decoded.uid;
}
exports.googleAuthUrl = (0, https_1.onRequest)(async (req, res) => {
    try {
        const uid = await requireUid(req.headers.authorization);
        const state = await service.createOAuthState(uid);
        const oauth2 = createOAuth2Client();
        const url = oauth2.generateAuthUrl({
            access_type: 'offline',
            prompt: 'consent',
            scope: [googleCalendarService_1.CALENDAR_SCOPE, googleCalendarService_1.USERINFO_EMAIL_SCOPE],
            state,
        });
        res.status(200).json({ url });
    }
    catch (err) {
        sendSafeOAuthError(res, err);
    }
});
exports.googleAuthCallback = (0, https_1.onRequest)(async (req, res) => {
    try {
        const code = String(req.query.code ?? '');
        const state = String(req.query.state ?? '');
        if (req.query.error) {
            // Consume the one-time state even when consent is denied.
            await service.consumeOAuthState(state);
            res.status(400).send('Google Calendar connection was cancelled. You can return to T2MNA and try again.');
            return;
        }
        if (!code)
            throw new Error('MISSING_OAUTH_CODE');
        const uid = await service.consumeOAuthState(state);
        const oauth2 = createOAuth2Client();
        const { tokens } = await oauth2.getToken(code);
        oauth2.setCredentials(tokens);
        const oauth2Api = googleapis_1.google.oauth2({ version: 'v2', auth: oauth2 });
        const me = await oauth2Api.userinfo.get();
        await service.saveUserToken(uid, {
            refreshToken: tokens.refresh_token ?? undefined,
            googleEmail: me.data.email ?? '',
            scope: tokens.scope ?? `${googleCalendarService_1.CALENDAR_SCOPE} ${googleCalendarService_1.USERINFO_EMAIL_SCOPE}`,
            updatedAtMs: Date.now(),
        });
        res.status(200).send('Google Calendar connected. You may close this window and return to T2MNA.');
    }
    catch (err) {
        res.status(400).send(err instanceof Error ? err.message : 'OAuth callback failed');
    }
});
exports.disconnectGoogleCalendar = (0, https_1.onRequest)(async (req, res) => {
    try {
        const uid = await requireUid(req.headers.authorization);
        await service.disconnectUser(uid);
        res.status(200).json({ disconnected: true });
    }
    catch (err) {
        res.status(401).json({ error: err instanceof Error ? err.message : 'UNAUTHORIZED' });
    }
});
exports.googleConnectionStatus = (0, https_1.onRequest)(async (req, res) => {
    try {
        const uid = await requireUid(req.headers.authorization);
        const status = await service.getGoogleConnectionStatus(uid);
        res.status(200).json(status);
    }
    catch (err) {
        res.status(401).json({ error: err instanceof Error ? err.message : 'UNAUTHORIZED' });
    }
});
exports.createMeetingWithGoogleMeet = (0, https_1.onRequest)(async (req, res) => {
    try {
        const uid = await requireUid(req.headers.authorization);
        const result = await service.createMeetingWithGoogleMeet({
            ...req.body,
            actorId: uid,
        });
        res.status(200).json(result);
    }
    catch (err) {
        const msg = err instanceof Error ? err.message : 'CREATE_MEETING_FAILED';
        const status = msg.startsWith('FORBIDDEN') ? 403 : msg === 'UNAUTHENTICATED' ? 401 : 400;
        res.status(status).json({ error: msg });
    }
});
exports.cancelMeetingWithGoogleCalendar = (0, https_1.onRequest)(async (req, res) => {
    try {
        const uid = await requireUid(req.headers.authorization);
        await service.cancelMeetingWithGoogleCalendar({
            projectId: String(req.body?.projectId ?? ''),
            meetingId: String(req.body?.meetingId ?? ''),
            actorId: uid,
        });
        res.status(200).json({ cancelled: true });
    }
    catch (err) {
        const msg = err instanceof Error ? err.message : 'CANCEL_MEETING_FAILED';
        const status = msg.startsWith('FORBIDDEN') ? 403 : msg === 'UNAUTHENTICATED' ? 401 : 400;
        res.status(status).json({ error: msg });
    }
});
exports.updateMeetingWithGoogleCalendar = (0, https_1.onRequest)(async (req, res) => {
    try {
        const uid = await requireUid(req.headers.authorization);
        await service.updateMeetingWithGoogleCalendar({
            ...req.body,
            actorId: uid,
        });
        res.status(200).json({ updated: true });
    }
    catch (err) {
        const msg = err instanceof Error ? err.message : 'UPDATE_MEETING_FAILED';
        const status = msg.startsWith('FORBIDDEN') ? 403 : msg === 'UNAUTHENTICATED' ? 401 : 400;
        res.status(status).json({ error: msg });
    }
});
exports.transferProjectOwnership = (0, https_1.onRequest)({ region: 'us-central1' }, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).json({ error: 'METHOD_NOT_ALLOWED' });
        return;
    }
    try {
        const actorUid = await requireUid(req.headers.authorization);
        const result = await (0, ownershipTransfer_1.transferProjectOwnership)(db, {
            projectId: String(req.body?.projectId ?? ''),
            actorUid,
            targetUid: String(req.body?.targetUid ?? ''),
            idempotencyKey: String(req.body?.idempotencyKey ?? ''),
        });
        res.status(200).json(result);
    }
    catch (err) {
        const message = err instanceof Error ? err.message : 'OWNERSHIP_TRANSFER_FAILED';
        const status = message === 'UNAUTHENTICATED' ? 401
            : message === 'PROJECT_NOT_FOUND' ? 404
                : message === 'IDEMPOTENCY_KEY_CONFLICT' ? 409
                    : message.startsWith('NOT_') || message.startsWith('TRANSFER_TARGET_') ? 403
                        : 400;
        res.status(status).json({ error: message });
    }
});
exports.removeProjectMember = (0, https_1.onRequest)({ region: 'us-central1' }, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).json({ error: 'METHOD_NOT_ALLOWED' });
        return;
    }
    try {
        const actorUid = await requireUid(req.headers.authorization);
        const result = await (0, memberRemoval_1.removeProjectMember)(db, {
            projectId: String(req.body?.projectId ?? ''),
            actorUid,
            memberUid: String(req.body?.memberUid ?? ''),
        });
        res.status(200).json(result);
    }
    catch (err) {
        const message = err instanceof Error ? err.message : 'MEMBER_REMOVAL_FAILED';
        const status = message === 'UNAUTHENTICATED' ? 401
            : message === 'PROJECT_NOT_FOUND' || message === 'PROJECT_MEMBER_NOT_FOUND' ||
                message === 'ACTIVE_PROJECT_MEMBER_NOT_FOUND' ? 404
                : message === 'MEMBER_MANAGEMENT_NOT_ALLOWED' ? 403
                    : 400;
        res.status(status).json({ error: message });
    }
});
exports.deleteProjectRole = (0, https_1.onRequest)({ region: 'us-central1' }, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).json({ error: 'METHOD_NOT_ALLOWED' });
        return;
    }
    try {
        const actorUid = await requireUid(req.headers.authorization);
        const result = await (0, projectRoleManagement_1.deleteProjectRole)(db, {
            projectId: String(req.body?.projectId ?? ''),
            roleId: String(req.body?.roleId ?? ''),
            actorUid,
        });
        res.status(200).json(result);
    }
    catch (err) {
        const message = err instanceof Error ? err.message : 'ROLE_DELETE_FAILED';
        const status = message === 'UNAUTHENTICATED' ? 401
            : message === 'PROJECT_NOT_FOUND' || message === 'ROLE_NOT_FOUND' ? 404
                : message === 'ROLE_MANAGEMENT_NOT_ALLOWED' ? 403
                    : message === 'ROLE_HAS_MEMBERS' ||
                        message === 'ROLE_HAS_PENDING_APPLICATIONS' ? 409
                        : 400;
        res.status(status).json({ error: message });
    }
});
exports.upsertProjectRole = (0, https_1.onRequest)({ region: 'us-central1' }, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).json({ error: 'METHOD_NOT_ALLOWED' });
        return;
    }
    try {
        const actorUid = await requireUid(req.headers.authorization);
        const result = await (0, projectRoleManagement_1.upsertProjectRole)(db, {
            projectId: String(req.body?.projectId ?? ''),
            roleId: String(req.body?.roleId ?? ''),
            actorUid,
            title: String(req.body?.title ?? ''),
            subtitle: String(req.body?.subtitle ?? ''),
            category: String(req.body?.category ?? ''),
            totalSeats: Number(req.body?.totalSeats),
            trackId: req.body?.trackId == null ? undefined : String(req.body.trackId),
            templateId: req.body?.templateId == null ? undefined : String(req.body.templateId),
            sourceSpecializationIds: Array.isArray(req.body?.sourceSpecializationIds)
                ? req.body.sourceSpecializationIds.map((value) => String(value))
                : undefined,
            isManuallyModified: typeof req.body?.isManuallyModified === 'boolean'
                ? req.body.isManuallyModified
                : undefined,
            skills: Array.isArray(req.body?.skills) ? req.body.skills : [],
        });
        res.status(200).json(result);
    }
    catch (err) {
        const message = err instanceof Error ? err.message : 'ROLE_SAVE_FAILED';
        const status = message === 'UNAUTHENTICATED' ? 401
            : message === 'PROJECT_NOT_FOUND' ? 404
                : message === 'ROLE_MANAGEMENT_NOT_ALLOWED' ? 403
                    : message === 'ROLE_HAS_PENDING_APPLICATIONS' ||
                        message === 'ROLE_CAPACITY_BELOW_OCCUPANCY' ? 409
                        : 400;
        res.status(status).json({ error: message });
    }
});
exports.acceptProjectInvitation = (0, https_1.onRequest)({ region: 'us-central1' }, async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).json({ error: 'METHOD_NOT_ALLOWED' });
        return;
    }
    try {
        const actorUid = await requireUid(req.headers.authorization);
        const result = await (0, invitationAcceptance_1.acceptProjectInvitation)(db, {
            projectId: String(req.body?.projectId ?? ''),
            inviteId: String(req.body?.inviteId ?? ''),
            actorUid,
        });
        res.status(200).json(result);
    }
    catch (err) {
        const message = err instanceof Error ? err.message : 'INVITATION_ACCEPTANCE_FAILED';
        const status = message === 'UNAUTHENTICATED' ? 401
            : message === 'PROJECT_NOT_FOUND' || message === 'INVITATION_NOT_FOUND' ? 404
                : message === 'ALREADY_PROJECT_MEMBER' || message === 'INVITATION_EXHAUSTED' ||
                    message === 'INVITATION_NOT_ACTIVE' || message === 'INVITATION_EXPIRED' ||
                    message === 'PROJECT_FULL' || message === 'ROLE_FULL' ||
                    message === 'INVITED_ROLE_UNAVAILABLE' || message === 'PROJECT_NOT_ACCEPTING_INVITATIONS' ||
                    message === 'INVITATION_MEMBERSHIP_INACTIVE' ? 409
                    : 400;
        res.status(status).json({ error: message });
    }
});
exports.processMeetingReminders = (0, scheduler_1.onSchedule)('every 5 minutes', async () => {
    await service.processDueMeetingReminders();
});
// The Flutter app creates Calendar events directly with google_sign_in +
// googleapis. These Firestore triggers are intentionally limited to team
// notifications/reminder scheduling; they do not create or modify Calendar
// events and therefore do not replace the package-based Google integration.
function timestampMillis(value) {
    const timestamp = value;
    return typeof timestamp?.toMillis === 'function' ? timestamp.toMillis() : null;
}
function timestampDate(value) {
    const timestamp = value;
    return typeof timestamp?.toDate === 'function' ? timestamp.toDate() : null;
}
function meetingVersion(data) {
    return Math.max(1, timestampMillis(data.updatedAt) ?? Number(data.scheduleVersion ?? 1));
}
exports.notifyTeamWhenMeetingReady = (0, firestore_1.onDocumentUpdated)('projects/{projectId}/meetings/{meetingId}', async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after)
        return;
    const projectId = String(event.params.projectId);
    const meetingId = String(event.params.meetingId);
    const beforeReady = before.calendarSyncStatus === 'created' &&
        typeof before.meetingUrl === 'string' && before.meetingUrl.length > 0;
    const afterReady = after.calendarSyncStatus === 'created' &&
        typeof after.meetingUrl === 'string' && after.meetingUrl.length > 0;
    const participants = Array.isArray(after.participantIds)
        ? after.participantIds.map(String)
        : [];
    const actorId = String(after.organizerId ?? '');
    // First successful package-based Calendar/Meet sync.
    if (!beforeReady && afterReady) {
        const start = timestampDate(after.scheduledAt);
        if (start instanceof Date && Number.isFinite(start.getTime())) {
            await service.scheduleMeetingReminders({
                projectId,
                meetingId,
                title: String(after.title ?? 'Team meeting'),
                scheduledAtMs: start.getTime(),
                scheduleVersion: meetingVersion(after),
                participantIds: participants,
            });
        }
        await service.dispatchMeetingNotifications({
            projectId,
            meetingId,
            actorId,
            participantIds: participants,
            eventType: 'meeting_created',
            scheduleVersion: meetingVersion(after),
            title: 'New Team Meeting',
            body: `${String(after.title ?? 'A team meeting')} has been scheduled.`,
        });
        return;
    }
    if (after.status === 'cancelled' && before.status !== 'cancelled') {
        await service.invalidateMeetingReminders(meetingId);
        await service.dispatchMeetingNotifications({
            projectId,
            meetingId,
            actorId,
            participantIds: participants,
            eventType: 'meeting_cancelled',
            scheduleVersion: meetingVersion(after),
            title: 'Meeting Cancelled',
            body: `${String(after.title ?? 'The team meeting')} has been cancelled.`,
        });
        return;
    }
    const scheduleChanged = timestampMillis(before.scheduledAt) !== timestampMillis(after.scheduledAt) ||
        before.durationMinutes !== after.durationMinutes || before.title !== after.title;
    if (scheduleChanged && after.status !== 'cancelled') {
        await service.invalidateMeetingReminders(meetingId);
        const start = timestampDate(after.scheduledAt);
        if (start instanceof Date && Number.isFinite(start.getTime())) {
            await service.scheduleMeetingReminders({
                projectId,
                meetingId,
                title: String(after.title ?? 'Team meeting'),
                scheduledAtMs: start.getTime(),
                scheduleVersion: meetingVersion(after),
                participantIds: participants,
            });
        }
        await service.dispatchMeetingNotifications({
            projectId,
            meetingId,
            actorId,
            participantIds: participants,
            eventType: 'meeting_rescheduled',
            scheduleVersion: meetingVersion(after),
            title: 'Meeting Updated',
            body: `${String(after.title ?? 'The team meeting')} details have changed.`,
        });
    }
});
var accountDeletionCallable_1 = require("./accountDeletionCallable");
Object.defineProperty(exports, "deleteMyAccount", { enumerable: true, get: function () { return accountDeletionCallable_1.deleteMyAccount; } });
//# sourceMappingURL=index.js.map
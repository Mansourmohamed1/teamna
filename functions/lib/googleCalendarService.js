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
exports.GoogleCalendarService = exports.USERINFO_EMAIL_SCOPE = exports.CALENDAR_SCOPE = void 0;
exports.toDeterministicCalendarEventId = toDeterministicCalendarEventId;
exports.isValidEmail = isValidEmail;
exports.extractMeetUrl = extractMeetUrl;
const crypto = __importStar(require("crypto"));
exports.CALENDAR_SCOPE = 'https://www.googleapis.com/auth/calendar.events';
exports.USERINFO_EMAIL_SCOPE = 'https://www.googleapis.com/auth/userinfo.email';
function toDeterministicCalendarEventId(projectId, meetingId) {
    // Google Calendar event IDs allow lowercase a-v and 0-9 (base32hex), 5..1024 chars.
    const digest = crypto
        .createHash('sha256')
        .update(`${projectId}:${meetingId}`)
        .digest('hex');
    const base32hex = digest.replace(/[wxyz]/g, 'v');
    return `t2mna${base32hex.slice(0, 32)}`;
}
function isValidEmail(email) {
    return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim());
}
function extractMeetUrl(event) {
    if (event.hangoutLink && event.hangoutLink.startsWith('https://')) {
        return event.hangoutLink;
    }
    const videoEntry = event.conferenceData?.entryPoints?.find((ep) => ep.entryPointType === 'video' && ep.uri && ep.uri.startsWith('https://'));
    return videoEntry?.uri ?? null;
}
class GoogleCalendarService {
    db;
    calendarFactory;
    messaging;
    constructor(db, calendarFactory, messaging) {
        this.db = db;
        this.calendarFactory = calendarFactory;
        this.messaging = messaging;
    }
    async createOAuthState(uid) {
        if (!uid)
            throw new Error('UNAUTHENTICATED');
        const state = crypto.randomBytes(24).toString('hex');
        const now = Date.now();
        await this.db.collection('google_oauth_states').doc(state).set({
            uid,
            createdAtMs: now,
            expiresAtMs: now + 10 * 60 * 1000,
        });
        return state;
    }
    async consumeOAuthState(state) {
        if (!state || state.length < 16) {
            throw new Error('INVALID_OAUTH_STATE');
        }
        const ref = this.db.collection('google_oauth_states').doc(state);
        const data = await this.db.runTransaction(async (tx) => {
            const snap = await tx.get(ref);
            if (!snap.exists) {
                throw new Error('INVALID_OAUTH_STATE');
            }
            const record = snap.data();
            tx.delete(ref);
            return record;
        });
        if (!data.uid || Date.now() > data.expiresAtMs) {
            throw new Error('EXPIRED_OAUTH_STATE');
        }
        return data.uid;
    }
    async saveUserToken(uid, token) {
        const tokenRef = this.db.collection('google_oauth_tokens').doc(uid);
        let refreshToken = token.refreshToken ?? '';
        if (!refreshToken) {
            const existing = await tokenRef.get();
            if (existing.exists) {
                refreshToken = String(existing.data().refreshToken ?? '');
            }
        }
        if (!refreshToken) {
            throw new Error('MISSING_REFRESH_TOKEN');
        }
        await tokenRef.set({
            refreshToken,
            googleEmail: token.googleEmail,
            scope: token.scope,
            updatedAtMs: token.updatedAtMs,
        });
        await this.db
            .collection('users')
            .doc(uid)
            .collection('integrations')
            .doc('google_calendar')
            .set({
            connected: true,
            requiresReconnect: false,
            googleEmail: token.googleEmail,
            scope: token.scope,
            updatedAtMs: token.updatedAtMs,
        });
    }
    async disconnectUser(uid) {
        const tokenRef = this.db.collection('google_oauth_tokens').doc(uid);
        const tokenSnap = await tokenRef.get();
        const refreshToken = String(tokenSnap.data()?.refreshToken ?? '');
        if (refreshToken) {
            // Revocation is best effort: a previously revoked/expired token should
            // not prevent local disconnection. This never deletes Calendar events.
            try {
                await fetch('https://oauth2.googleapis.com/revoke', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: new URLSearchParams({ token: refreshToken }),
                });
            }
            catch {
                // Continue removing the stored credential even when Google is down.
            }
        }
        await tokenRef.delete();
        await this.db
            .collection('users')
            .doc(uid)
            .collection('integrations')
            .doc('google_calendar')
            .set({
            connected: false,
            requiresReconnect: false,
            googleEmail: '',
            updatedAtMs: Date.now(),
        });
    }
    async getGoogleConnectionStatus(uid) {
        if (!uid)
            throw new Error('UNAUTHENTICATED');
        const tokenSnap = await this.db
            .collection('google_oauth_tokens')
            .doc(uid)
            .get();
        const integrationSnap = await this.db
            .collection('users')
            .doc(uid)
            .collection('integrations')
            .doc('google_calendar')
            .get();
        const integrationData = integrationSnap.exists
            ? (integrationSnap.data() ?? {})
            : {};
        const hasToken = tokenSnap.exists &&
            Boolean(tokenSnap.data()?.refreshToken);
        const requiresReconnect = Boolean(integrationData.requiresReconnect) ||
            (Boolean(integrationData.connected) && !hasToken);
        const connected = Boolean(integrationData.connected) && hasToken && !requiresReconnect;
        return {
            connected,
            googleEmail: String(integrationData.googleEmail ?? ''),
            requiresReconnect,
        };
    }
    async markNeedsReconnect(uid) {
        await this.db.collection('users').doc(uid).collection('integrations')
            .doc('google_calendar').set({
            connected: false,
            requiresReconnect: true,
            updatedAtMs: Date.now(),
        }, { merge: true });
    }
    isInvalidGrant(error) {
        const value = error;
        return value?.response?.data?.error === 'invalid_grant' ||
            value?.code === 'invalid_grant' ||
            (typeof value?.message === 'string' && value.message.includes('invalid_grant'));
    }
    async assertProjectMemberOrLeader(projectId, actorId) {
        const projectRef = this.db.collection('projects').doc(projectId);
        const projectSnap = await projectRef.get();
        if (!projectSnap.exists) {
            throw new Error('PROJECT_NOT_FOUND');
        }
        const ownerId = String(projectSnap.data()?.createdByUserId ?? '');
        const isPrimaryLeader = ownerId === actorId;
        if (isPrimaryLeader) {
            return { isPrimaryLeader: true };
        }
        const memberSnap = await projectRef.collection('members').doc(actorId).get();
        if (!memberSnap.exists || !this.isActiveMembership(memberSnap.data() ?? {})) {
            throw new Error('FORBIDDEN_NOT_PROJECT_MEMBER');
        }
        return { isPrimaryLeader: false };
    }
    isActiveMembership(member) {
        const status = String(member.status ?? 'active').toLowerCase();
        return member.isActive !== false && !['removed', 'left', 'inactive'].includes(status);
    }
    async hasProjectPermission(projectId, actorId, permission) {
        const projectRef = this.db.collection('projects').doc(projectId);
        const projectSnap = await projectRef.get();
        if (!projectSnap.exists)
            throw new Error('PROJECT_NOT_FOUND');
        if (String(projectSnap.data()?.createdByUserId ?? '') === actorId)
            return true;
        const memberSnap = await projectRef.collection('members').doc(actorId).get();
        if (!memberSnap.exists)
            return false;
        const member = (memberSnap.data() ?? {});
        if (!this.isActiveMembership(member))
            return false;
        const permissions = (member.permissions ?? {});
        return member.leadershipRole === 'coLeader' && permissions[permission] === true;
    }
    async resolveAttendeeEmails(projectId, actorId, participantIds) {
        const projectRef = this.db.collection('projects').doc(projectId);
        const projectSnap = await projectRef.get();
        const ownerId = String(projectSnap.data()?.createdByUserId ?? '');
        const uniqueIds = Array.from(new Set([actorId, ...participantIds]));
        const emails = [];
        for (const pid of uniqueIds) {
            if (pid !== ownerId) {
                const mSnap = await projectRef.collection('members').doc(pid).get();
                if (!mSnap.exists || !this.isActiveMembership(mSnap.data() ?? {})) {
                    throw new Error(`INVALID_PARTICIPANT:${pid}`);
                }
            }
            const userSnap = await this.db.collection('users').doc(pid).get();
            const email = String(userSnap.data()?.email ?? '').trim();
            if (email.length > 0 && !isValidEmail(email)) {
                throw new Error(`INVALID_ATTENDEE_EMAIL:${pid}`);
            }
            if (email && isValidEmail(email)) {
                emails.push(email);
            }
        }
        return Array.from(new Set(emails));
    }
    async createMeetingWithGoogleMeet(input) {
        if (!input.actorId)
            throw new Error('UNAUTHENTICATED');
        if (!input.projectId || input.projectId.includes('/'))
            throw new Error('INVALID_PROJECT_ID');
        if (input.meetingId && !/^[A-Za-z0-9_-]{1,128}$/.test(input.meetingId)) {
            throw new Error('INVALID_MEETING_ID');
        }
        if (input.idempotencyKey && (input.idempotencyKey.length < 8 || input.idempotencyKey.length > 128)) {
            throw new Error('INVALID_IDEMPOTENCY_KEY');
        }
        const title = input.title.trim();
        if (!title)
            throw new Error('INVALID_TITLE');
        if (input.durationMinutes <= 0 || input.durationMinutes > 480) {
            throw new Error('INVALID_DURATION');
        }
        const scheduledAt = new Date(input.scheduledAtIso);
        if (Number.isNaN(scheduledAt.getTime()) || scheduledAt.getTime() <= Date.now()) {
            throw new Error('INVALID_SCHEDULED_AT');
        }
        if ((input.participantIds ?? []).some((id) => typeof id !== 'string' || !id.trim() || id.includes('/'))) {
            throw new Error('INVALID_PARTICIPANT');
        }
        await this.assertProjectMemberOrLeader(input.projectId, input.actorId);
        if (!(await this.hasProjectPermission(input.projectId, input.actorId, 'createMeetings'))) {
            throw new Error('FORBIDDEN_CREATE_MEETINGS');
        }
        const tokenSnap = await this.db
            .collection('google_oauth_tokens')
            .doc(input.actorId)
            .get();
        if (!tokenSnap.exists) {
            throw new Error('GOOGLE_NOT_CONNECTED');
        }
        const tokenData = tokenSnap.data();
        if (!tokenData.refreshToken) {
            throw new Error('GOOGLE_TOKEN_MISSING');
        }
        const attendeeEmails = await this.resolveAttendeeEmails(input.projectId, input.actorId, input.participantIds ?? []);
        const projectRef = this.db.collection('projects').doc(input.projectId);
        const meetingRef = input.meetingId
            ? projectRef.collection('meetings').doc(input.meetingId)
            : projectRef.collection('meetings').doc();
        const idempotencyKey = input.idempotencyKey || `${input.projectId}_${meetingRef.id}`;
        const deterministicEventId = toDeterministicCalendarEventId(input.projectId, meetingRef.id);
        const nowMs = Date.now();
        const lockLeaseMs = 60 * 1000;
        const txResult = await this.db.runTransaction(async (tx) => {
            const existingSnap = await tx.get(meetingRef);
            const existingData = existingSnap.exists ? (existingSnap.data() ?? {}) : {};
            const lockExpiresAtMs = Number(existingData.calendarLockExpiresAtMs ?? 0);
            if (existingData.calendarSyncStatus === 'creating' &&
                lockExpiresAtMs > nowMs) {
                throw new Error('CREATION_IN_PROGRESS');
            }
            if (existingSnap.exists) {
                if (existingData.organizerId !== input.actorId) {
                    throw new Error('FORBIDDEN_MEETING_ID_IN_USE');
                }
                if (existingData.title !== title ||
                    String(existingData.agenda ?? '') !== String(input.agenda ?? '') ||
                    Number(existingData.durationMinutes) !== input.durationMinutes ||
                    (Array.isArray(existingData.participantIds) &&
                        JSON.stringify(Array.from(new Set([input.actorId, ...(input.participantIds ?? [])])).sort()) !==
                            JSON.stringify(Array.from(new Set(existingData.participantIds)).sort())) ||
                    (existingData.idempotencyKey && existingData.idempotencyKey !== idempotencyKey) ||
                    new Date(existingData.scheduledAt?.toDate?.() ?? existingData.scheduledAt).getTime() !== scheduledAt.getTime()) {
                    throw new Error('IDEMPOTENCY_CONFLICT');
                }
                if (existingData.status === 'cancelled' || existingData.status === 'completed') {
                    throw new Error('MEETING_TERMINAL_STATE');
                }
            }
            if (existingData.calendarSyncStatus === 'synced' &&
                existingData.googleCalendarEventId &&
                existingData.meetingUrl) {
                return {
                    alreadySynced: true,
                    eventId: String(existingData.googleCalendarEventId),
                    calendarId: String(existingData.googleCalendarId ?? 'primary'),
                    meetUrl: String(existingData.meetingUrl),
                    organizerGoogleEmail: String(existingData.organizerGoogleEmail ?? tokenData.googleEmail),
                };
            }
            const storedEventId = String(existingData.googleCalendarEventId || deterministicEventId);
            tx.set(meetingRef, {
                projectId: input.projectId,
                title,
                agenda: input.agenda ?? '',
                scheduledAt,
                durationMinutes: input.durationMinutes,
                organizerId: input.actorId,
                participantIds: Array.from(new Set([input.actorId, ...(input.participantIds ?? [])])),
                status: 'scheduled',
                googleCalendarEventId: storedEventId,
                googleCalendarId: String(existingData.googleCalendarId ?? 'primary'),
                calendarSyncStatus: 'creating',
                idempotencyKey,
                calendarLockExpiresAtMs: nowMs + lockLeaseMs,
                updatedAt: new Date(),
            }, { merge: true });
            return {
                alreadySynced: false,
                eventId: storedEventId,
                calendarId: String(existingData.googleCalendarId ?? 'primary'),
            };
        });
        if (txResult.alreadySynced) {
            return {
                meetingId: meetingRef.id,
                calendarResult: {
                    eventId: txResult.eventId,
                    calendarId: txResult.calendarId,
                    meetUrl: txResult.meetUrl,
                    conferenceStatus: 'created',
                    organizerGoogleEmail: txResult.organizerGoogleEmail,
                },
            };
        }
        const calendar = this.calendarFactory(tokenData.refreshToken);
        const endsAt = new Date(scheduledAt.getTime() + input.durationMinutes * 60 * 1000);
        try {
            const eventId = txResult.eventId;
            let meetUrl = null;
            let statusCode = null;
            // Try recovering existing event first (handles lost-response & pending conference retries)
            try {
                const existingEvent = await calendar.getEvent({
                    calendarId: txResult.calendarId,
                    eventId,
                });
                meetUrl = extractMeetUrl(existingEvent);
                statusCode =
                    existingEvent
                        .conferenceData?.createRequest?.status?.statusCode ?? null;
            }
            catch {
                // Event does not exist yet on Google Calendar; proceed to insert.
            }
            if (!meetUrl && statusCode !== 'pending' && statusCode !== 'failure') {
                const inserted = await calendar.insertEvent({
                    calendarId: txResult.calendarId,
                    conferenceDataVersion: 1,
                    sendUpdates: attendeeEmails.length > 0 ? 'all' : 'none',
                    requestBody: {
                        id: eventId,
                        summary: title,
                        description: input.agenda ?? '',
                        start: { dateTime: scheduledAt.toISOString() },
                        end: { dateTime: endsAt.toISOString() },
                        attendees: attendeeEmails.map((email) => ({ email })),
                        conferenceData: {
                            createRequest: {
                                requestId: idempotencyKey,
                                conferenceSolutionKey: { type: 'hangoutsMeet' },
                            },
                        },
                    },
                });
                meetUrl = extractMeetUrl(inserted);
                statusCode =
                    inserted.conferenceData?.createRequest?.status?.statusCode ?? null;
                if (!meetUrl && statusCode !== 'failure') {
                    const fetched = await calendar.getEvent({
                        calendarId: txResult.calendarId,
                        eventId,
                    });
                    meetUrl = extractMeetUrl(fetched);
                    statusCode =
                        fetched
                            .conferenceData?.createRequest?.status?.statusCode ?? statusCode;
                }
            }
            if (statusCode === 'failure') {
                await meetingRef.set({
                    conferenceStatus: 'failed',
                    calendarSyncStatus: 'failed',
                    calendarLockExpiresAtMs: 0,
                    lastSyncErrorCode: 'CONFERENCE_FAILED',
                    updatedAt: new Date(),
                }, { merge: true });
                throw new Error('CONFERENCE_FAILED');
            }
            if (!meetUrl && statusCode === 'pending') {
                await meetingRef.set({
                    conferenceStatus: 'pending',
                    calendarSyncStatus: 'pending',
                    calendarLockExpiresAtMs: 0,
                    lastSyncErrorCode: null,
                    updatedAt: new Date(),
                }, { merge: true });
                throw new Error('CONFERENCE_PENDING');
            }
            if (!eventId || !meetUrl) {
                await meetingRef.set({
                    googleCalendarEventId: eventId || null,
                    googleCalendarId: txResult.calendarId,
                    organizerGoogleEmail: tokenData.googleEmail,
                    conferenceStatus: 'failed',
                    calendarSyncStatus: 'failed',
                    calendarLockExpiresAtMs: 0,
                    lastSyncErrorCode: 'MEET_URL_NOT_READY',
                    updatedAt: new Date(),
                }, { merge: true });
                throw new Error('MEET_URL_NOT_READY');
            }
            await meetingRef.set({
                meetingUrl: meetUrl,
                googleCalendarEventId: eventId,
                googleCalendarId: txResult.calendarId,
                organizerGoogleEmail: tokenData.googleEmail,
                conferenceStatus: 'created',
                calendarSyncStatus: 'synced',
                calendarLockExpiresAtMs: 0,
                lastSyncErrorCode: null,
                scheduleVersion: 1,
                updatedAt: new Date(),
            }, { merge: true });
            const participants = Array.from(new Set([input.actorId, ...(input.participantIds ?? [])]));
            await this.scheduleMeetingReminders({
                projectId: input.projectId,
                meetingId: meetingRef.id,
                title,
                scheduledAtMs: scheduledAt.getTime(),
                scheduleVersion: 1,
                participantIds: participants,
            });
            await this.dispatchMeetingNotifications({
                projectId: input.projectId,
                meetingId: meetingRef.id,
                actorId: input.actorId,
                participantIds: participants,
                eventType: 'meeting_created',
                scheduleVersion: 1,
                title: 'New Team Meeting',
                body: `Scheduled ${title} for ${scheduledAt.toISOString()}.`,
            });
            return {
                meetingId: meetingRef.id,
                calendarResult: {
                    eventId,
                    calendarId: txResult.calendarId,
                    meetUrl,
                    conferenceStatus: 'created',
                    organizerGoogleEmail: tokenData.googleEmail,
                },
            };
        }
        catch (err) {
            const code = err instanceof Error ? err.message : 'GOOGLE_API_ERROR';
            if (this.isInvalidGrant(err))
                await this.markNeedsReconnect(input.actorId);
            if (code !== 'MEET_URL_NOT_READY' &&
                code !== 'CONFERENCE_PENDING' &&
                code !== 'CONFERENCE_FAILED') {
                await meetingRef.set({
                    calendarSyncStatus: 'failed',
                    calendarLockExpiresAtMs: 0,
                    lastSyncErrorCode: code,
                    updatedAt: new Date(),
                }, { merge: true });
            }
            throw err;
        }
    }
    async updateMeetingWithGoogleCalendar(params) {
        if (!params.actorId)
            throw new Error('UNAUTHENTICATED');
        const { isPrimaryLeader } = await this.assertProjectMemberOrLeader(params.projectId, params.actorId);
        const meetingRef = this.db
            .collection('projects')
            .doc(params.projectId)
            .collection('meetings')
            .doc(params.meetingId);
        const snap = await meetingRef.get();
        if (!snap.exists)
            throw new Error('MEETING_NOT_FOUND');
        const data = snap.data() ?? {};
        const canManageMeetings = await this.hasProjectPermission(params.projectId, params.actorId, 'manageMeetings');
        if (!isPrimaryLeader && data.organizerId !== params.actorId && !canManageMeetings) {
            throw new Error('FORBIDDEN_NOT_ORGANIZER_OR_MEETING_MANAGER');
        }
        if (data.status === 'completed' || data.status === 'cancelled') {
            throw new Error('MEETING_TERMINAL_STATE');
        }
        const nextTitle = params.title !== undefined ? params.title.trim() : String(data.title ?? '');
        if (!nextTitle)
            throw new Error('INVALID_TITLE');
        const nextDuration = params.durationMinutes !== undefined
            ? params.durationMinutes
            : Number(data.durationMinutes ?? 30);
        if (nextDuration <= 0 || nextDuration > 480) {
            throw new Error('INVALID_DURATION');
        }
        const nextScheduledAt = params.scheduledAtIso
            ? new Date(params.scheduledAtIso)
            : new Date(data.scheduledAt?.toDate ? data.scheduledAt.toDate() : data.scheduledAt);
        if (Number.isNaN(nextScheduledAt.getTime())) {
            throw new Error('INVALID_SCHEDULED_AT');
        }
        const nextEndsAt = new Date(nextScheduledAt.getTime() + nextDuration * 60 * 1000);
        const eventId = String(data.googleCalendarEventId ?? '');
        const organizerId = String(data.organizerId ?? '');
        if (eventId && organizerId) {
            const tokenSnap = await this.db
                .collection('google_oauth_tokens')
                .doc(organizerId)
                .get();
            if (!tokenSnap.exists) {
                throw new Error('GOOGLE_NOT_CONNECTED');
            }
            const tokenData = tokenSnap.data();
            if (!tokenData.refreshToken) {
                throw new Error('GOOGLE_TOKEN_MISSING');
            }
            try {
                const calendar = this.calendarFactory(tokenData.refreshToken);
                await calendar.patchEvent({
                    calendarId: String(data.googleCalendarId ?? 'primary'),
                    eventId,
                    sendUpdates: 'all',
                    requestBody: {
                        summary: nextTitle,
                        description: params.agenda ?? String(data.agenda ?? ''),
                        start: { dateTime: nextScheduledAt.toISOString() },
                        end: { dateTime: nextEndsAt.toISOString() },
                    },
                });
            }
            catch (err) {
                const code = err instanceof Error ? err.message : 'GOOGLE_UPDATE_FAILED';
                if (this.isInvalidGrant(err))
                    await this.markNeedsReconnect(organizerId);
                await meetingRef.update({
                    calendarSyncStatus: 'update_sync_failed',
                    lastSyncErrorCode: code,
                    updatedAt: new Date(),
                });
                throw err;
            }
        }
        const nextVersion = Number(data.scheduleVersion ?? 1) + 1;
        await meetingRef.update({
            title: nextTitle,
            agenda: params.agenda ?? String(data.agenda ?? ''),
            scheduledAt: nextScheduledAt,
            durationMinutes: nextDuration,
            scheduleVersion: nextVersion,
            calendarSyncStatus: eventId ? 'synced' : data.calendarSyncStatus ?? null,
            lastSyncErrorCode: null,
            updatedAt: new Date(),
        });
        const participants = Array.isArray(data.participantIds)
            ? data.participantIds
            : [];
        await this.invalidateMeetingReminders(params.meetingId);
        await this.scheduleMeetingReminders({
            projectId: params.projectId,
            meetingId: params.meetingId,
            title: nextTitle,
            scheduledAtMs: nextScheduledAt.getTime(),
            scheduleVersion: nextVersion,
            participantIds: participants,
        });
        await this.dispatchMeetingNotifications({
            projectId: params.projectId,
            meetingId: params.meetingId,
            actorId: params.actorId,
            participantIds: participants,
            eventType: 'meeting_rescheduled',
            scheduleVersion: nextVersion,
            title: 'Meeting Rescheduled',
            body: `${nextTitle} has been rescheduled to ${nextScheduledAt.toISOString()}.`,
        });
    }
    async cancelMeetingWithGoogleCalendar(params) {
        if (!params.actorId)
            throw new Error('UNAUTHENTICATED');
        const { isPrimaryLeader } = await this.assertProjectMemberOrLeader(params.projectId, params.actorId);
        const meetingRef = this.db
            .collection('projects')
            .doc(params.projectId)
            .collection('meetings')
            .doc(params.meetingId);
        const snap = await meetingRef.get();
        if (!snap.exists)
            throw new Error('MEETING_NOT_FOUND');
        const data = snap.data() ?? {};
        const canManageMeetings = await this.hasProjectPermission(params.projectId, params.actorId, 'manageMeetings');
        if (!isPrimaryLeader && data.organizerId !== params.actorId && !canManageMeetings) {
            throw new Error('FORBIDDEN_NOT_ORGANIZER_OR_MEETING_MANAGER');
        }
        if (data.status === 'cancelled' && data.calendarSyncStatus === 'cancelled') {
            return;
        }
        const eventId = String(data.googleCalendarEventId ?? '');
        const organizerId = String(data.organizerId ?? '');
        if (eventId && organizerId) {
            const tokenSnap = await this.db
                .collection('google_oauth_tokens')
                .doc(organizerId)
                .get();
            if (tokenSnap.exists) {
                const tokenData = tokenSnap.data();
                if (tokenData.refreshToken) {
                    try {
                        const calendar = this.calendarFactory(tokenData.refreshToken);
                        await calendar.cancelEvent({
                            calendarId: String(data.googleCalendarId ?? 'primary'),
                            eventId,
                            sendUpdates: 'all',
                        });
                        await meetingRef.update({
                            status: 'cancelled',
                            calendarSyncStatus: 'cancelled',
                            lastSyncErrorCode: null,
                            updatedAt: new Date(),
                        });
                        await this.invalidateMeetingReminders(params.meetingId);
                        await this.dispatchMeetingNotifications({
                            projectId: params.projectId,
                            meetingId: params.meetingId,
                            actorId: params.actorId,
                            participantIds: Array.isArray(data.participantIds)
                                ? data.participantIds
                                : [],
                            eventType: 'meeting_cancelled',
                            scheduleVersion: Number(data.scheduleVersion ?? 1),
                            title: 'Meeting Canceled',
                            body: `${String(data.title ?? 'Meeting')} has been canceled.`,
                        });
                        return;
                    }
                    catch (err) {
                        const code = err instanceof Error ? err.message : 'GOOGLE_CANCEL_FAILED';
                        if (this.isInvalidGrant(err))
                            await this.markNeedsReconnect(organizerId);
                        await meetingRef.update({
                            calendarSyncStatus: 'cancel_sync_failed',
                            lastSyncErrorCode: code,
                            updatedAt: new Date(),
                        });
                        throw err;
                    }
                }
            }
        }
        await meetingRef.update({
            status: 'cancelled',
            updatedAt: new Date(),
        });
        await this.invalidateMeetingReminders(params.meetingId);
        await this.dispatchMeetingNotifications({
            projectId: params.projectId,
            meetingId: params.meetingId,
            actorId: params.actorId,
            participantIds: Array.isArray(data.participantIds)
                ? data.participantIds
                : [],
            eventType: 'meeting_cancelled',
            scheduleVersion: Number(data.scheduleVersion ?? 1),
            title: 'Meeting Canceled',
            body: `${String(data.title ?? 'Meeting')} has been canceled.`,
        });
    }
    async dispatchMeetingNotifications(params) {
        const recipients = Array.from(new Set(params.participantIds)).filter((uid) => uid && uid !== params.actorId);
        if (recipients.length === 0) {
            return { attempted: 0, succeeded: 0, retryableFailed: 0 };
        }
        const notifId = `${params.meetingId}_${params.eventType}_v${params.scheduleVersion}`;
        const tokensToSend = [];
        const claimedRefs = new Map();
        for (const uid of recipients) {
            const notifRef = this.db
                .collection('users')
                .doc(uid)
                .collection('notifications')
                .doc(notifId);
            const nowMs = Date.now();
            const claimed = await this.db.runTransaction(async (tx) => {
                const existing = await tx.get(notifRef);
                if (existing.exists) {
                    const d = (existing.data() ?? {});
                    const fcmStatus = String(d.fcmStatus ?? 'sent');
                    const lease = Number(d.fcmLeaseExpiresAtMs ?? 0);
                    if (fcmStatus === 'sent')
                        return false;
                    if (fcmStatus === 'processing' && lease > nowMs)
                        return false;
                    tx.update(notifRef, {
                        fcmStatus: 'processing',
                        fcmLeaseExpiresAtMs: nowMs + 60_000,
                    });
                    return true;
                }
                tx.set(notifRef, {
                    id: notifId,
                    type: params.eventType,
                    title: params.title,
                    body: params.body,
                    projectId: params.projectId,
                    meetingId: params.meetingId,
                    navigationTarget: 'project_meeting_room',
                    fcmStatus: 'processing',
                    fcmLeaseExpiresAtMs: nowMs + 60_000,
                    isRead: false,
                    createdAt: new Date(),
                });
                return true;
            });
            if (!claimed)
                continue;
            claimedRefs.set(uid, notifRef);
            const prefs = await this.db.collection('notificationPreferences').doc(uid).get();
            const preferences = prefs.data();
            if (preferences?.pushEnabled === false || preferences?.meetings === false)
                continue;
            const tokensCol = this.db
                .collection('users')
                .doc(uid)
                .collection('fcmTokens');
            if (typeof tokensCol.get === 'function') {
                const snap = await tokensCol.get();
                for (const doc of snap.docs) {
                    const token = String(doc.data().token ?? doc.id).trim();
                    if (token) {
                        tokensToSend.push({ uid, tokenId: doc.id, token });
                    }
                }
            }
        }
        if (!this.messaging || tokensToSend.length === 0) {
            for (const ref of claimedRefs.values()) {
                await ref.update({ fcmStatus: 'sent', fcmLeaseExpiresAtMs: 0 });
            }
            return { attempted: claimedRefs.size, succeeded: claimedRefs.size, retryableFailed: 0 };
        }
        const retryableUids = new Set();
        for (let i = 0; i < tokensToSend.length; i += 500) {
            const batch = tokensToSend.slice(i, i + 500);
            try {
                const res = await this.messaging.sendEachForMulticast({
                    tokens: batch.map((t) => t.token),
                    notification: { title: params.title, body: params.body },
                    data: {
                        type: params.eventType,
                        projectId: params.projectId,
                        meetingId: params.meetingId,
                        notificationId: notifId,
                        navigationTarget: 'project_meeting_room',
                    },
                });
                for (let j = 0; j < res.responses.length; j++) {
                    const r = res.responses[j];
                    const code = r.error?.code ?? '';
                    const target = batch[j];
                    if (!r.success &&
                        (code === 'messaging/registration-token-not-registered' ||
                            code === 'messaging/invalid-registration-token')) {
                        await this.db
                            .collection('users')
                            .doc(target.uid)
                            .collection('fcmTokens')
                            .doc(target.tokenId)
                            .delete();
                    }
                    else if (!r.success) {
                        retryableUids.add(target.uid);
                    }
                }
            }
            catch {
                for (const t of batch)
                    retryableUids.add(t.uid);
            }
        }
        for (const [uid, ref] of claimedRefs.entries()) {
            await ref.update({
                fcmStatus: retryableUids.has(uid) ? 'retryable' : 'sent',
                fcmLeaseExpiresAtMs: 0,
            });
        }
        return {
            attempted: claimedRefs.size,
            succeeded: claimedRefs.size - retryableUids.size,
            retryableFailed: retryableUids.size,
        };
    }
    async scheduleMeetingReminders(params) {
        const nowMs = Date.now();
        const intervals = [
            { key: '24h', offsetMs: 24 * 60 * 60 * 1000 },
            { key: '1h', offsetMs: 60 * 60 * 1000 },
            { key: '15m', offsetMs: 15 * 60 * 1000 },
        ];
        for (const item of intervals) {
            const dueAtMs = params.scheduledAtMs - item.offsetMs;
            if (dueAtMs <= nowMs)
                continue;
            const reminderId = `${params.meetingId}_v${params.scheduleVersion}_${item.key}`;
            await this.db.collection('meeting_reminders').doc(reminderId).set({
                id: reminderId,
                projectId: params.projectId,
                meetingId: params.meetingId,
                title: params.title,
                interval: item.key,
                scheduleVersion: params.scheduleVersion,
                scheduledAtMs: params.scheduledAtMs,
                dueAtMs,
                participantIds: Array.from(new Set(params.participantIds)),
                status: 'pending',
                updatedAtMs: nowMs,
            });
        }
    }
    async invalidateMeetingReminders(meetingId) {
        const col = this.db.collection('meeting_reminders');
        if (typeof col.where !== 'function')
            return;
        const snap = await col.where('meetingId', '==', meetingId).get();
        for (const doc of snap.docs) {
            if (doc.data().status === 'pending') {
                await doc.ref.update({ status: 'invalidated', updatedAtMs: Date.now() });
            }
        }
    }
    async processDueMeetingReminders(nowMs = Date.now()) {
        const col = this.db.collection('meeting_reminders');
        if (typeof col.where !== 'function')
            return 0;
        const pendingSnap = await col.where('status', '==', 'pending').get();
        const processingSnap = await col.where('status', '==', 'processing').get();
        const allDocs = [...pendingSnap.docs, ...processingSnap.docs];
        let processed = 0;
        for (const doc of allDocs) {
            const r = doc.data();
            if (Number(r.dueAtMs ?? 0) > nowMs)
                continue;
            const claimed = await this.db.runTransaction(async (tx) => {
                const fresh = await tx.get(doc.ref);
                const freshData = (fresh.data() ?? {});
                const status = String(freshData.status ?? '');
                const lease = Number(freshData.processingLeaseExpiresAtMs ?? 0);
                const attempts = Number(freshData.attemptCount ?? 0);
                if (status === 'sent' || status === 'invalidated' || status === 'failed') {
                    return false;
                }
                if (status === 'processing' && lease > nowMs)
                    return false;
                if (attempts >= 3) {
                    tx.update(doc.ref, {
                        status: 'failed',
                        processingLeaseExpiresAtMs: 0,
                        updatedAtMs: nowMs,
                    });
                    return false;
                }
                tx.update(doc.ref, {
                    status: 'processing',
                    attemptCount: attempts + 1,
                    processingLeaseExpiresAtMs: nowMs + 60_000,
                    updatedAtMs: nowMs,
                });
                return true;
            });
            if (!claimed)
                continue;
            const meetingSnap = await this.db
                .collection('projects')
                .doc(String(r.projectId))
                .collection('meetings')
                .doc(String(r.meetingId))
                .get();
            const m = meetingSnap.data() ?? {};
            const meetingStartMs = Number(m.scheduledAt?.toDate
                ? m.scheduledAt.toDate().getTime()
                : m.scheduledAt ?? r.scheduledAtMs ?? 0);
            if (!meetingSnap.exists ||
                m.status !== 'scheduled' ||
                Number(m.scheduleVersion ?? 1) !== Number(r.scheduleVersion ?? 1) ||
                (meetingStartMs > 0 && meetingStartMs <= nowMs)) {
                await doc.ref.update({
                    status: 'invalidated',
                    processingLeaseExpiresAtMs: 0,
                    updatedAtMs: nowMs,
                });
                continue;
            }
            const dispatchRes = await this.dispatchMeetingNotifications({
                projectId: String(r.projectId),
                meetingId: String(r.meetingId),
                actorId: '',
                participantIds: Array.isArray(r.participantIds)
                    ? r.participantIds
                    : [],
                eventType: 'meeting_reminder',
                scheduleVersion: Number(r.scheduleVersion ?? 1),
                title: 'Meeting Starting Soon',
                body: `${String(r.title ?? 'Meeting')} starts in ${String(r.interval)}.`,
            });
            await doc.ref.update({
                status: dispatchRes.retryableFailed > 0 ? 'pending' : 'sent',
                processingLeaseExpiresAtMs: 0,
                updatedAtMs: nowMs,
            });
            if (dispatchRes.retryableFailed === 0)
                processed++;
        }
        return processed;
    }
}
exports.GoogleCalendarService = GoogleCalendarService;
//# sourceMappingURL=googleCalendarService.js.map
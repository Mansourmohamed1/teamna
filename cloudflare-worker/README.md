# T2MNA FCM Worker (Cloudflare Free)

This Worker sends FCM HTTP v1 push notifications without Firebase Cloud Functions.
It verifies the Firebase ID token through Identity Toolkit, verifies the caller is the meeting organizer from Firestore, reads project member device tokens, and sends notification+data payloads through FCM.

## Required secrets

Create a dedicated Firebase service account with the minimum roles needed to read Firestore documents and send FCM messages. Do not use Owner. Store its JSON private key only as a Cloudflare secret.

From this directory:

```powershell
npm install
npx wrangler secret put FIREBASE_WEB_API_KEY
npx wrangler secret put FIREBASE_SERVICE_ACCOUNT_JSON
npm run typecheck
npm run deploy
```

For `FIREBASE_WEB_API_KEY`, use the Web API key from the Firebase project settings (not an OAuth client secret). For `FIREBASE_SERVICE_ACCOUNT_JSON`, paste the complete service-account JSON file contents. Never commit that file.

## API

`POST /` with `Authorization: Bearer <Firebase ID token>` and JSON:

```json
{ "projectId": "...", "meetingId": "...", "eventType": "meeting_created" }
```

Allowed event types: `meeting_created`, `meeting_rescheduled`, `meeting_cancelled`.
The meeting must exist; the caller must be its `organizerId`; for creation it must already be `calendarSyncStatus=created` and have a `meetingUrl`. Recipients are read from `projects/{projectId}/members` excluding the organizer, then tokens from `users/{uid}/fcmTokens`.

## Important rollout notes

- This Worker is the trusted sender; never call FCM HTTP v1 directly from Flutter and never ship service-account credentials in the app.
- The app must call this endpoint after its Firestore meeting write succeeds, passing its current Firebase ID token. Add the deployed Worker URL to the Flutter build configuration and invoke it from the successful create/update/cancel flows. Do not invoke it before the meeting is committed.
- Current Worker reads up to 200 project members and 100 tokens per member per request. For larger teams, implement pagination and batched sends before rollout.
- FCM may return transient failures. Production rollout should add a Firestore outbox/retry queue (or durable queue) so transient send failures are retried without duplicate user-visible notifications. This first version reports per-token outcomes but does not yet guarantee retries.
- iOS requires APNs credentials configured in Firebase. Android 13+ requires notification permission. Force-stopped Android apps cannot receive until manually reopened.

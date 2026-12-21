# Teamna project status

## Follow-up verification (21 December 2026)

- Firebase registration is now confirmed by reading `android/app/google-services.json`: the project is `t2mna-f4ab0` and the file contains a `com.teamna.app` client. `lib/firebase_options.dart` matches the Android Firebase App ID and project.
- `flutter clean` and `flutter pub get` completed. Release APK and AAB builds succeeded: 92,414,386 bytes (about 88.1 MiB) and 90,175,317 bytes (about 86.0 MiB), respectively. The APK installed and launched on Android 13 emulator `emulator-5554`; after `pm verify-app-links --re-verify`, `t2mna-f4ab0.web.app` reported `verified`, and a `/p/test123` HTTPS intent was delivered to the app. Sign-in and authenticated Explore remain untested.
- The landing UI and policy pages were visually checked locally in 24 browser cases: 360/768/1280 px home, English/Arabic, light/dark; project/invite routes; and privacy/deletion pages at 360 px in both languages and themes. No horizontal overflow was observed. The source screenshot directory was absent, so gallery placeholders remain; no fabricated app screenshots were added.
- Lighthouse mobile run: Performance 87, Accessibility 100, Best Practices 100, SEO 100. Desktop run: 100 in those four categories. Mobile performance remains below the requested 90 target.
- `flutter test` completed with 139 passing and 31 failing. Twenty-seven are widget expectation/state/layout tests under Explore, Home, project workspace, profile sections and task board; four test files report loading errors because they have no `main()` entry point. No failure points to the Android application ID or Firebase options, and this turn changed no Dart/test source. A clean pre-change baseline was unavailable, so this is an evidence-based classification rather than proof of historical status.
- With user approval, `keytool` verified the upload certificate SHA-256; it matches the second fingerprint already present in `assetlinks.json`. The debug fingerprint remains alongside it. Hosting deployed with approval and live routes/MIME were checked; GitHub publication remains blocked by missing `gh` CLI/authentication.

**Snapshot:** 21 December 2026  
**Package:** `t2mna`  ·  **Firebase project:** `t2mna-f4ab0`  ·  **Android package:** `com.teamna.app`

## Account deletion implementation follow-up (21 December 2026)

- **Current implementation state:** a Firebase callable v2 function, authenticated Flutter flow, server cleanup, unit tests, and client-delete rules tests have been added locally. They have not been deployed or verified against production data. The in-app control cannot complete deletion until the callable is deployed.
- **Backend policy:** `functions/src/accountDeletionCallable.ts` checks authentication and requires `auth_time` no older than five minutes for deletion. `accountDeletion.ts` previews owned projects, requires shared projects to transfer to another active member or be explicitly deleted, removes memberships and applications, anonymizes retained authorship fields, recursively deletes the user and eligible project records, removes Firebase Storage prefixes, and deletes Firebase Auth after data cleanup. A server-only job record stores the chosen actions for retry and a ten-minute execution lease prevents concurrent attempts.
- **Privacy limit:** uploads using the current unsigned Cloudinary service cannot be deleted remotely with the current app setup. Firebase Storage cleanup is implemented, but Cloudinary retention needs a secure server-side deletion design and stored asset identifiers before the policy can claim all uploaded files are erased.
- **UI:** the settings tile now opens bilingual project choices and reauthentication, and handles loading and common backend errors. Translation is currently based on the device language because the app’s existing localization setup does not provide a wired localization delegate for this screen. Password and Google sign-in reauthentication have not been exercised on a real account.
- **Rules and tests:** Firestore rules continue to deny client deletion of user/project/membership/task records. `functions/npm test` passed 14 unit tests; `functions/npm run test:rules` passed 8 emulator tests. These prove policy helpers and client denial, not end-to-end cleanup, Cloudinary deletion, large-account retry, or production callable behavior.
- **Deployment blocker:** Firebase Functions deployment is not approved and the project is on Spark; deploying Functions requires a billing-plan change to Blaze. No function or rules deployment was run. Keep the web deletion page explicit that this callable is unavailable until deployment.
- **Support contact:** `support@example.com` remains a placeholder in `landing/public/config.js` and is surfaced by both policy pages/checklist. Replace only after the owner provides the real monitored address.
- **Analysis:** full `flutter analyze --no-pub` completed with 355 informational findings and zero errors or warnings in captured output, mostly Flutter SDK Material import deprecations. Targeted analysis of the two changed Dart files reports one informational Material import deprecation and zero errors/warnings.
- **Remaining test inventory:** the earlier Flutter run had 139 passing and 31 failing tests (four files with missing `main()` and 27 widget expectations/state/layout failures). The package/Firebase change was not implicated by the output, but the original clean baseline is unavailable; these are not proven pre-existing. The current account-deletion change did not rerun the full Flutter suite.
## Health summary

The project has a substantial Flutter feature set, Firebase-backed collaboration flows, bilingual landing page, verified Android App Links, and local release signing. Firebase configuration for `com.teamna.app` and release artifacts were previously verified and built. It is **not ready to publish**: the Flutter suite has 31 recorded failures, the account deletion backend is local-only and requires Blaze/deployment approval, Cloudinary cleanup is unresolved, the screenshot folder is empty, and real-device authenticated flows remain untested. Hosting was deployed with approval; see the follow-up notes above for account deletion state.

## Feature map

| Area | Code and current state |
|---|---|
| Authentication | Firebase Auth with email/password and Google sign-in. Firebase Android config needs to be regenerated for the new package. |
| Profile wizard | Profile capture and Firebase-backed profile data; profile fields feed discovery and team selection. |
| Explore | Project discovery, filtering/details, and application entry point. |
| Create team | Multi-step project setup, roles, track/technology selection, project publication. |
| Leader workspace | Team/project management, applications, member roles, task and meeting capabilities. |
| Developer workspace | Project participation, invitations, tasks, and team collaboration screens. |
| Tasks and review | Task creation/assignment/status and submission/review surfaces. Existing tests include failures in workspace progress UI. |
| Notifications | FCM, local notification display, outbox/sender code, notification center and tap routing exist. End-to-end production delivery was not reverified during this release task. |
| Meetings | Meeting room and Google Calendar data source/client code are present. OAuth/API credentials, real calendar behavior, and Meet lifecycle require live verification. |
| Settings | Preferences and account settings. An account deletion UI and callable are in local source; production is blocked until Functions are deployed and the flow is tested. |

## Architecture and services

- Flutter application under `lib/`, organized by feature with data/domain/presentation code, Cubits/Bloc, GetIt and injectable-generated registrations.
- Firebase services referenced by dependencies/code include Core, Authentication, Cloud Firestore, Storage, and Cloud Messaging.
- Google sign-in and Google API libraries support Calendar integration. The Google Calendar/Meet flow needs real-account verification and should be checked for credential and token refresh behavior before launch.
- Cloudflare Worker source exists under `cloudflare-worker/` for push delivery. This status task did not deploy the Worker or verify live service configuration.
- `firebase_options.dart` and Android `google-services.json` are platform-specific. The new Android JSON now includes `com.teamna.app`; the Android app ID and Firebase project configuration were verified locally.

```mermaid
flowchart LR
  UI[Flutter screens and Cubits] --> DI[GetIt / injectable]
  DI --> DATA[Feature data sources and repositories]
  DATA --> AUTH[Firebase Auth]
  DATA --> FS[Cloud Firestore]
  DATA --> STORE[Firebase Storage]
  DATA --> MSG[Firebase Messaging]
  DATA --> CAL[Google Calendar API / Meet]
  DATA --> OUTBOX[Notification outbox]
  OUTBOX --> WORKER[Cloudflare Worker]
  WORKER --> FS
  WORKER --> FCM[Firebase Cloud Messaging]
  FCM --> APP[Teamna device]
  WEB[Static landing page] --> LINKS[Android App Links]
  LINKS --> UI
```

## Landing page and deep links

- Landing assets and bilingual landing page are under `landing/public/`; `/p/<projectId>` and `/invite?...` are intended to route into the app.
- Deep link handling in `lib/core/services/deep_link_service.dart` parses project and invitation routes and keeps a link pending until sign-in/main screen readiness. A previous real-phone test verified links using the debug signing key and old package.
- The new package is set in Android Gradle, `assetlinks.json`, and landing config. The release upload SHA-256 has been added alongside the previous debug fingerprint. Play App Signing’s SHA-256 still needs to be added after Play setup.
- A local Firebase Hosting emulator preview covered the landing page and rewritten project/invite routes; privacy/deletion routes were also rendered. Screenshots are summarized in the local preview contact sheet generated during verification (not committed because `docs/` is ignored). Live Hosting MIME types and live deploy behavior remain unverified.
- `landing/public/img/logo.png`, `favicon.ico`, and `og.png` were generated. `landing/public/img/play-feature-graphic.png` is a draft 1024×500 Play graphic. App screenshot slots remain placeholders because a safe fake-data account/session was not available. Do not use personal data in replacement screenshots.

## Privacy and account deletion

- `landing/public/privacy.html` describes account/profile, collaboration content, uploaded media/files, notifications and preferences based on inspected code/dependencies. It includes TODOs where retention/sharing practices need confirmation.
- `landing/public/delete-account.html` explains the expected flow, but does not falsely claim it is available. `lib/features/settings/presentation/widgets/delete_account_tile.dart` is currently a display tile; no operational account deletion flow was verified.
- Replace `support@example.com` in `landing/public/config.js` with an owner-controlled address before publishing. Confirm the policy’s retention, data sharing, and deletion language against actual production settings.
- Implement authenticated deletion with reauthentication, Firebase Auth deletion, Firestore user/project cleanup, Storage cleanup, and a defined behavior for shared team records. Exercise error/retry states and update the web instructions.

## Android release status

- Android namespace/application ID are `com.teamna.app`; package path and `MainActivity` package declaration were moved accordingly.
- Local upload keystore and `android/key.properties` were created and are ignored by Git. Back both up securely; never commit either. The certificate fingerprint was added to Digital Asset Links. The password was not recorded in this report.
- `pubspec.yaml` is `1.0.0+1`; Gradle uses Flutter’s `minSdkVersion` and `targetSdkVersion` values and `compileSdk = 37`.
- Firebase Android client verification passed earlier: `google-services.json` names project `t2mna-f4ab0` and includes package `com.teamna.app`; `lib/firebase_options.dart` matches. Note: `android/app/google-services.json` is tracked by Git and was modified in the pre-existing workspace; it was not staged in this follow-up. Review repository policy before further config edits.
- Release APK and AAB builds succeeded (92,414,386 and 90,175,317 bytes). They have not been installed or exercised on a phone. `flutter.targetSdkVersion`/`flutter.minSdkVersion` are used from the Flutter Gradle plugin; verify final resolved SDK values before submission.
- `keytool` verified the upload certificate SHA-256 as `9A:02:84:93:C7:1D:6A:9F:7F:E4:A1:C6:33:3A:2B:8D:CC:A2:90:DE:7E:51:61:66:1A:42:D6:D0:9B:A1:D5:E5`; it exactly matches the second fingerprint already in `assetlinks.json`. The other fingerprint remains present for debug. Add the Play App Signing SHA-256 later.
- Release repeat steps are in `tools/release.md`. GitHub repository `Mansourmohamed1/teamna` was observed public, but `gh` is not installed and no APK exists. No GitHub release was created.
- No Firebase Hosting deploy was run. No irreversible publishing action was taken.

## Analyzer and tests

| Command | Result |
|---|---|
| `flutter analyze --no-pub` | Completed; 355 analyzer issues reported. Visible output is dominated by informational `package:flutter/material.dart` deprecation notices; the full output was truncated. |
| `flutter test` | 139 passed, 31 failed. 27 widget assertion/layout/state failures; 4 test-file loading errors (no `main()`). No observed link to package ID/Firebase config; baseline provenance not provable. |
| `flutter build apk --release` | Passed; 92,414,386 bytes (about 88.1 MiB). |
| `flutter build appbundle --release` | Passed; 90,175,317 bytes (about 86.0 MiB). |
| Landing browser matrix | 24 local cases, no horizontal overflow; project and invite banners visible. User screenshot source folder was absent; gallery stays placeholder-based. |
| Lighthouse | Mobile: Perf 87, Accessibility 100, Best Practices 100, SEO 100. Desktop: 100 in all four categories. |

The four test files that fail at loading are `test/features/project_workspace/meeting_room_phase4_test.dart`, `meeting_room_ui_integration_test.dart`, `pending_meeting_creation_test.dart`, and `test/widget_test.dart`. The other 27 failures are assertions in Explore/Home, project workspace, profile skill/link sections, and task/workspace widget tests. The test log contains no package/Firebase configuration error.

## Remaining work, in priority order

### P0 — before a release candidate

1. Install-test the release APK on a phone, including sign-in, Explore and Android App Links.
2. Fix the 31 failing Flutter tests; rerun the complete test suite and analyze, retaining full logs for triage.
3. Deploy the approved account deletion callable only after confirming Blaze billing and deployment approval; test real cleanup and resolve Cloudinary deletion/contact-email TODOs.
4. Capture clean screenshots with fake/demo accounts; replace landing gallery placeholders and review the Play feature graphic/listing.
5. Verify sign-in, `/p/<id>` and `/invite` App Links, FCM token registration, notifications and notification taps on the release build. Add Play App Signing SHA-256 to Digital Asset Links when available.

### P1 — before public launch

1. Improve mobile Lighthouse performance from 87 to the 90 target; rerun the full 360/768/1280 EN/AR light/dark matrix after any layout change.
2. Verify `/privacy`, `/delete-account`, static image delivery, `assetlinks.json` MIME/fingerprints, and APK download after an owner-approved Hosting deploy.
3. Test Calendar/Meet create, reschedule, cancellation, participants, permission denial, expired OAuth and offline/error paths with real test accounts.
4. Complete Play Console Data Safety, content rating, target audience, app access, and testing declarations from the final production configuration.

### P2 — ongoing quality

1. Review analyzer deprecations against the project’s actual Flutter SDK migration guidance.
2. Keep release credentials backed up and document recovery/rotation. Add the Play App Signing fingerprint when Console provides it.
3. Maintain bilingual listing text, privacy/deletion instructions, and screenshots as app behavior changes.

## Commit record for this task

| Step | Commit | Change |
|---|---|---|
| 1 | `4e6d6b8` | Branded landing logo, favicon and Open Graph image. |
| 2 | `7c3366b` | Landing page FAQ, role split, scroll reveal and mobile download bar. |
| 3 | `8b9d5fc` | Bilingual privacy/deletion pages and Hosting routes/config. |
| 4 | `c624a59` | Android package changed to `com.teamna.app` and related Android/link references updated. |
| 5 | `66790fd` | Release signing fingerprint added to App Links; local signing credentials remain ignored. |
| 6 | `24820aa` | Repeatable release instructions added. |
| 8 | `1873a4d` | Play checklist and feature graphic. |
| 9 | In progress | This follow-up project status report. |

| A | `2e68d4a` | Landing UI polish, compact logo mark, robots/sitemap, and local visual validation. |
| B | `c540700` | Privacy and deletion pages aligned with the landing design. |

Hosting is deployed and was verified earlier: `/`, `/p/test123`, `/invite?projectId=a&inviteId=b`, `/privacy`, and `/delete-account` returned 200; `assetlinks.json` returned `application/json` with the debug and upload fingerprints. The release APK launched and App Links verified on the Android 13 emulator, but authenticated real-device flows remain untested. GitHub CLI is unavailable and no release was created. This follow-up adds account deletion code/tests; it remains undeployed due Spark/Blaze and owner approval requirements.

## Project team chat (local, not deployed)

- Added realtime text chat for active members in both leader and developer workspaces. The workspace FAB is hidden when no membership is present; the chat screen supports the latest 30 messages, older-page loading, optimistic send/retry, link taps, copy, soft delete, member listing, sender avatar, date separators, and a read-state badge.
- Firestore client rules restrict reads and writes to project members (plus the primary project creator for message reads/moderation), bind sender identity to auth, limit text to 1–2000 characters, allow soft delete only, and isolate each member's `chatReads/{uid}` document.
- Account deletion now removes the user's read markers and anonymizes their authored project messages (`senderId` becomes `deleted-user`, name becomes `Deleted user`, photo URL becomes null). Message text is retained for team continuity. Project recursive deletion is expected to remove messages with the project via Admin SDK cleanup.
- Focused cubit tests passed (4/4), function unit tests passed (15/15), and Firestore emulator rules tests passed (12/12). Full Flutter analysis reports 365 findings in the current checkout; chat-specific findings are informational only, with no chat errors or warnings. No live two-account device verification or deployment has been performed.
- Deferred chat work: message push notifications (requires deployed backend and Blaze), image/file attachments, reactions, typing indicators, and per-project mute.

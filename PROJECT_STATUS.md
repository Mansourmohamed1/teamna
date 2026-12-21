# Teamna project status

**Snapshot:** 21 December 2026  
**Package:** `t2mna`  ·  **Firebase project:** `t2mna-f4ab0`  ·  **Android package:** `com.teamna.app`

## Health summary

The project has a substantial Flutter feature set, Firebase-backed collaboration flows, bilingual landing page, verified Android App Links on the prior debug package, and a local release-signing setup. The package ID and landing/privacy assets are now prepared. It is **not ready to publish**: Firebase does not yet have an Android client matching `com.teamna.app`, so signed release APK/AAB builds fail at Google Services processing; 31 Flutter tests fail; account deletion is only a presentation tile; the landing screenshots remain placeholders; and Hosting/deep links have not been reverified with the new package and release signing certificate.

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
| Settings | Preferences and account settings. The delete-account tile does not implement deletion. |

## Architecture and services

- Flutter application under `lib/`, organized by feature with data/domain/presentation code, Cubits/Bloc, GetIt and injectable-generated registrations.
- Firebase services referenced by dependencies/code include Core, Authentication, Cloud Firestore, Storage, and Cloud Messaging.
- Google sign-in and Google API libraries support Calendar integration. The Google Calendar/Meet flow needs real-account verification and should be checked for credential and token refresh behavior before launch.
- Cloudflare Worker source exists under `cloudflare-worker/` for push delivery. This status task did not deploy the Worker or verify live service configuration.
- `firebase_options.dart` and Android `google-services.json` are platform-specific. The Android application ID changed, but the current Android JSON still corresponds to the old package; the Firebase console registration and replacement file remain manual.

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
- The landing preview loaded at `http://127.0.0.1:4173/`. Accessibility-tree inspection showed the hero, navigation, gallery, FAQ, role split, and footer links. Responsive viewports, Arabic and dark mode, Lighthouse, rewritten routes, and deployed content type were not fully verified.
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
- `flutter build apk --release` and `flutter build appbundle --release` both stopped at `:app:processReleaseGoogleServices`: no Google Services client matched `com.teamna.app`. No release artifacts or sizes are available. A release APK could not be installed or tested.
- Firebase Console action: in project `t2mna-f4ab0`, register Android package `com.teamna.app`, add debug and upload certificate SHA-1/SHA-256 fingerprints (Google Sign-In is present), download the new `google-services.json` into `android/app/`, then run `flutterfire configure --project=t2mna-f4ab0` for the platforms in use and review `lib/firebase_options.dart`. Do not commit config files if repository policy ignores them.
- Release repeat steps are in `tools/release.md`. GitHub repository `Mansourmohamed1/teamna` was observed public, but `gh` is not installed and no APK exists. No GitHub release was created.
- No Firebase Hosting deploy was run. No irreversible publishing action was taken.

## Analyzer and tests

| Command | Result |
|---|---|
| `flutter analyze --no-pub` | Completed; 355 analyzer issues reported. Visible output is dominated by informational `package:flutter/material.dart` deprecation notices; the full output was truncated. |
| `flutter test` | 139 passed, 31 failed. Visible failures include Explore and project workspace widget expectations/exceptions. Test files/source were not changed as part of this release work, so failures appear unrelated to landing/package edits, but no clean baseline run was available to prove they predate this work. |
| `flutter build apk --release` | Failed: missing Google Services client for `com.teamna.app`. |
| `flutter build appbundle --release` | Failed for the same Firebase Android configuration issue. |
| Local landing preview | Home page loaded and key sections/links were visible in browser accessibility tree. No Lighthouse or multi-viewport visual pass completed. |

## Remaining work, in priority order

### P0 — before a release candidate

1. Register `com.teamna.app` with Firebase, install the matching Google Services file, and regenerate/check FlutterFire configuration. Then rebuild APK/AAB and test both on a device.
2. Fix the 31 failing Flutter tests; rerun the complete test suite and analyze, retaining full logs for triage.
3. Implement and test actual in-app account deletion and complete privacy policy TODOs/contact email.
4. Capture clean screenshots with fake/demo accounts; replace landing gallery placeholders and review the Play feature graphic/listing.
5. Verify sign-in, `/p/<id>` and `/invite` App Links, FCM token registration, notifications and notification taps on the release build. Add Play App Signing SHA-256 to Digital Asset Links when available.

### P1 — before public launch

1. Validate the landing page at 360, 768 and 1280 px in EN/AR and light/dark modes; run Lighthouse and fix any measured accessibility, performance, or SEO issues.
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
| 9 | Pending | This project status report. |

Steps 7 (Hosting deploy/verification) and GitHub publication were not performed: Hosting deploy requires the user’s explicit approval, while the release build is blocked and `gh` is unavailable.


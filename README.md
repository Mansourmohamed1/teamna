<div align="center">

<img src="assets/readme/banner.png" alt="Teamna – Achieve Together" width="100%"/>

# Teamna (`t2mna`)

**Find teammates · Build real teams · Ship together**

A bilingual (English / Arabic RTL) Flutter & Firebase platform for developers, designers, and creators from DEPI, NTI, ITI, and universities to discover projects, form balanced teams, and deliver work in one shared workspace.

**Package:** `com.teamna.app` · **Version:** `1.0.0-beta.6.1+61` · **Firebase Project:** `t2mna-f4ab0`

[Handover](docs/PROJECT_HANDOVER.md) · [Architecture](docs/ARCHITECTURE.md) · [Schema](docs/FIREBASE_SCHEMA.md) · [Security](docs/SECURITY_AND_PERMISSIONS.md) · [Invitations](docs/INVITATION_FLOW.md) · [QA Report](docs/QA_REPORT.md) · [Android Release](docs/ANDROID_RELEASE.md) · [Known Issues](docs/KNOWN_ISSUES.md)

</div>

---

## Core Features

- **Authentication & Onboarding**: Email/password, Google Sign-In, email verification, password reset, 3-screen onboarding, smart splash routing.
- **Profile Wizard & Private CV System**: PDF CV import and profile management backed by `ProfileCvService` (`cvAccess/{uid}` + private `/profileCvs/{uid}/*.pdf` served via authenticated `getProfileCv` Cloud Function).
- **Home**: Personal header, campaign banner, full-bleed glossy Featured Opportunities carousel (4s auto-play with interaction pause/resume), My Applications pipeline with unified project images, Continue Your Journey spotlight, People You Should Meet, and Discover Developers (`All`, `By Role`, `Top Skills`).
- **Explore**: Project search, domain/role/skill/commitment filters, skill match %, reference `ExploreFeaturedCarousel`, public `ProjectDetailsScreen`, and guarded application flow.
- **Create a Project**: 5-step wizard (Problem → Stack → Roles → Commitment → Publish) with Cloudinary cover upload and built-in domain artwork fallback.
- **Project Invitations & Deep Links**: Android App Links (`/p/<projectId>`, `/invite?projectId=...&inviteId=...`). Opening an invitation displays the **same public project details experience** as ordinary visitors without exposing private workspace data; acceptance runs atomically via `acceptProjectInvitation`.
- **Project Workspace**: Collapsing curved-cutout hero header, RTL/LTR pinned tabs (`Overview`, `Applications`, `Team`, `Tasks`, `Handoffs`), Kanban task board with submission reviews, team chat & direct 1:1 messaging, Google Calendar/Meet scheduling, and redesigned Project Settings (Info, Commitment, Recruitment, Team & Roles, Lifecycle, Co-leader permissions, Ownership transfer).
- **Notifications**: Cloudflare Worker (`t2mna-fcm-notifications`) + durable `PushOutbox` + FCM HTTP v1 pushes + Notification Center with per-category preferences.
- **Themes & Languages**: Light / Dark / System with `TeamnaHomeBackground`, Premium Purple semantic tokens (`AppSemanticColors`), English LTR & Arabic RTL.

---

## Architecture

```mermaid
flowchart LR
  UI["Flutter UI (16 features)"] --> Cubit["Cubits (flutter_bloc)"]
  Cubit --> Domain["Use Cases & Policies"]
  Domain --> Data["Repositories & Data Sources"]
  Data --> FB["Firebase Auth · Firestore · Storage"]
  Data --> CF["Cloud Functions v2 (us-central1)"]
  Data --> Worker["Cloudflare Push Worker + FCM"]
  Data --> Cloud["Cloudinary Media"]
  Data --> GCal["Google Calendar API"]
```

- **State & DI**: `flutter_bloc` (Cubit), `get_it` + `injectable` (`lib/core/di/`).
- **Routing**: `lib/core/routes/routes_name.dart`, `app_routes.dart`, and `DeepLinkService`.
- **Image Resolution**: Single source of truth in `ProjectImageResolver` + `ProjectCoverImage`: uploaded HTTP(S) cover → domain artwork (`assets/images/project_domains/*`) → default artwork → neutral fallback. Only real uploaded images open `TeamnaImageViewer`.
- **Backend Components**:
  - `functions/src/`: Privileged atomic transactions (`acceptProjectInvitation`, `transferProjectOwnership`, `removeProjectMember`, `upsertProjectRole`, `deleteProjectRole`, `getProfileCv`, `deleteMyAccount`, Google Calendar/Meet OAuth & meeting lifecycle).
  - `cloudflare-worker/src/`: RS256 Firebase ID token verification, server-side recipient computation, idempotent notification claims, FCM HTTP v1 sending, `*/5` meeting reminders cron.
  - `landing/public/`: Firebase Hosting landing page, `/privacy`, `/delete-account`, and `/.well-known/assetlinks.json`.

---

## Local Development & Setup

```powershell
# 1. Install Flutter dependencies
flutter pub get

# 2. Regenerate DI / JSON code if modified
dart run build_runner build --delete-conflicting-outputs

# 3. Run against live Firebase config (or pass emulator defines for local dev)
flutter run

# 4. Run against local Firebase Emulators
flutter run --dart-define=USE_FIREBASE_EMULATORS=true
```

### Environment Variables / Defines
- `USE_FIREBASE_EMULATORS` (`bool`): switches Functions/emulator endpoints to local emulator.
- `FIREBASE_EMULATOR_HOST`, `FIREBASE_EMULATOR_PROJECT_ID` (default `demo-t2mna-local`).
- `FUNCTIONS_BASE_URL` (default `https://us-central1-t2mna-f4ab0.cloudfunctions.net`).
- `APP_LINK_HOST` (default `t2mna-f4ab0.web.app`).
- Cloudflare Worker secrets (via `wrangler secret put`): `FIREBASE_SERVICE_ACCOUNT_JSON`.
- Cloud Functions env: `GOOGLE_OAUTH_CLIENT_ID`, `GOOGLE_OAUTH_CLIENT_SECRET`, `GOOGLE_OAUTH_REDIRECT_URI`.

---

## Testing & Verification Commands

```powershell
# Flutter static analysis
flutter analyze

# Flutter tests (sequential for stability)
flutter test -j 1 test/features/home/ test/features/explore/ test/features/profile/ test/features/notifications/ test/features/project_workspace/

# Cloudflare Worker typecheck + tests
cd cloudflare-worker; npm run typecheck; npm test

# Cloud Functions build + unit + Firestore Emulator tests
cd functions; npm run build
firebase emulators:exec --config ../firebase.json --only firestore --project demo-t2mna-rules "node --test test/*.test.mjs rules-tests/firestoreRules.test.mjs"
```

---

## Android Release Build

Requires local `android/key.properties` (never commit keystores or passwords).

```powershell
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

See [docs/ANDROID_RELEASE.md](docs/ANDROID_RELEASE.md) for full Google Play checklist and draft listing copy.

---

## Documentation Index

| Document | Contents |
|---|---|
| [docs/PROJECT_HANDOVER.md](docs/PROJECT_HANDOVER.md) | Primary handover entry point |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Feature map, design system, DI, routing, backend architecture |
| [docs/FIREBASE_SCHEMA.md](docs/FIREBASE_SCHEMA.md) | Firestore collections, relationships, Storage rules, indexes |
| [docs/SECURITY_AND_PERMISSIONS.md](docs/SECURITY_AND_PERMISSIONS.md) | Role matrix, invitation privacy contract, verified security gaps |
| [docs/INVITATION_FLOW.md](docs/INVITATION_FLOW.md) | Deep links, sequence diagram, handled states, web fallback |
| [docs/QA_REPORT.md](docs/QA_REPORT.md) | Exact test commands, pass/fail counts, emulator defects |
| [docs/ANDROID_RELEASE.md](docs/ANDROID_RELEASE.md) | Android config audit, Play checklist, draft store copy |
| [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md) | Prioritized P0–P3 issue register |
| [docs/visuals/INDEX.md](docs/visuals/INDEX.md) | Screenshots & contact sheets index |

---

## Troubleshooting

- **Firestore Emulator port 8080 busy**: Pass an alternate config with `port: 8091` or stop the conflicting process.
- **`firebase.json` index edits**: Always preserve `fieldOverrides` for `tasks.assigneeId`, `meetings.scheduledAt`, `members.userId`, and `members.uid`.
- **Release build fails with missing `key.properties`**: Intentional guard in `android/app/build.gradle.kts` preventing debug-signed production releases.
- **Arabic tofu boxes in headless widget tests**: `Cairo` is not bundled in `pubspec.yaml`; runtime OS font fallback handles Arabic on devices.

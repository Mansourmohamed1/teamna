# Teamna audit — Phase 1

**Status:** code-based pass completed; screenshot scoring is pending. **Branch:** `feature/redesign`. **Scope:** read-only review of product code plus the separately requested Phase 0 smoke-test and local emulator-seed work. No Firebase rules/functions were changed. The pre-existing `meeting_room_screen.dart` one-line edit is left untouched and uncommitted per the owner's instruction.

## Screen inventory

The repository contains 57 leaf files named screen/view/page under `lib/features`, plus nested sheets/wizard states and tab surfaces. Their route/entry points and audiences are mapped below. Screenshots and numerical scores are deliberately pending until screenshots are captured from seeded sessions; no visual score is fabricated. Provisional verdicts are code-structure triage only.

| Surface | Entry route / entry point | Purpose and who sees it | Screenshot | Scores V/U/RTL/Dark | Provisional verdict |
|---|---|---|---|---|---|
| Splash | `/` | Startup/auth resolver; all users | `signed_out-light.png` | pending | polish |
| Onboarding | `/onboarding` | First-run intro; signed-out users | pending | pending | polish |
| Login | `/login` | Sign in; signed-out users | pending | pending | polish |
| Register | `/register` | Create account; signed-out users | pending | pending | polish |
| Verify email | `/verify-email` | Email verification; unverified users | pending | pending | polish |
| Forgot password | `/forgot-password` | Password reset; signed-out users | pending | pending | polish |
| Profile wizard | `/profile-wizard` | Create user profile; authenticated incomplete users | pending | pending | redesign |
| Profile success | `/profile-success` | Wizard completion; newly onboarded users | pending | pending | polish |
| Main shell / Home | `/main-app` (tab 0) | Home feed and quick actions; signed-in users | pending | pending | redesign |
| Explore | `/main-app` (tab 1) | Browse projects; signed-in users | pending | pending | redesign |
| Workspace list | `/main-app` (tab 2) | Projects and workspace entry; signed-in users | pending | pending | redesign |
| Profile | `/main-app` (tab 3) | Own profile; signed-in users | pending | pending | polish |
| Project details | `/p/:projectId` (dynamic fallback) | Project description/apply; signed-in and public visitors | pending | pending | redesign |
| Apply project | pushed from project details | Submit application; signed-in non-members | pending | pending | polish |
| My applications | pushed from Home | Track applications; applicants | pending | pending | polish |
| Application details | `/application-details` | Review application; applicant or project lead | pending | pending | polish |
| Draft projects | pushed from Home | Resume drafts; project creators | pending | pending | polish |
| Draft project details | nested draft flow | Inspect/edit a draft; project creator | pending | pending | polish |
| Discover developers | pushed from Home | Find collaborators; signed-in users | pending | pending | polish |
| Create project: problem | nested wizard | Define project problem; project creator | pending | pending | polish |
| Create project: roles | nested wizard | Define required roles; project creator | pending | pending | polish |
| Create project: stack | nested wizard | Choose technologies/tracks; project creator | pending | pending | polish |
| Track category | nested wizard | Browse track categories; project creator | pending | pending | polish |
| Specialization explorer | nested wizard | Select specializations; project creator | pending | pending | polish |
| Create project: commitment | nested wizard | Set timeline/hours; project creator | pending | pending | polish |
| Create project: review | nested wizard | Review project before publish; project creator | pending | pending | polish |
| Create project: published | nested wizard | Publish confirmation; project creator | pending | pending | polish |
| Leader workspace | `/leader-workspace` | Manage team, applications and tasks; project lead | pending | pending | redesign |
| Leader applicants | nested workspace | Review applicants; project lead | pending | pending | polish |
| Applicant details | nested applicants | Inspect applicant and decide; project lead | pending | pending | polish |
| Transfer leadership | nested handoff | Transfer project leadership; project lead | pending | pending | polish |
| Leave project handoff | nested handoff | Transfer responsibilities before leaving; project member | pending | pending | polish |
| Handoff submitted | nested handoff | Confirm handoff request; initiator | pending | pending | polish |
| Scope update | bottom sheet | Edit handoff scope; handoff participant | pending | pending | polish |
| Developer workspace | notification/entry route | Member project workspace; project member | pending | pending | redesign |
| Workspace overview | workspace tab | Project summary and activity; members | pending | pending | redesign |
| Workspace team | workspace tab | View/manage members; members, lead controls | pending | pending | polish |
| Workspace handoffs | workspace tab | Review handoffs; members, lead controls | pending | pending | polish |
| Task board | `/task-board` | Project task columns; project members | pending | pending | redesign |
| Task detail | pushed from task board | Inspect/update task and submissions; members | pending | pending | polish |
| Project settings | nested workspace | Edit project and recruitment; project lead | pending | pending | polish |
| Project invitation | `/invite?projectId=&inviteId=` | Accept invitation; signed-in invitee | pending | pending | polish |
| Member details | nested team | Inspect member; workspace members | pending | pending | polish |
| Meeting room | `/meeting-room` | Schedule/manage meetings; workspace members | pending | pending | redesign |
| Meeting details | nested meeting room | Meeting agenda/status/join; participants | pending | pending | polish |
| Project chat | opened from workspace FAB | Realtime project conversation; project members | pending | pending | redesign |
| Notifications | `/notifications` | Notification history; signed-in users | pending | pending | polish |
| Settings | opened from profile | Settings hub; signed-in users | pending | pending | polish |
| Account settings | settings child | Account controls; signed-in users | pending | pending | polish |
| Appearance | settings child | Theme selection; signed-in users | pending | pending | polish |
| Language | settings child | Locale selection; signed-in users | pending | pending | polish |
| Notifications settings | settings child | Notification preferences; signed-in users | pending | pending | polish |
| Privacy/security | settings child | Privacy controls; signed-in users | pending | pending | polish |
| Help/support | settings child | Help and contact; signed-in users | pending | pending | polish |
| About Teamna | settings child | App info; signed-in users | pending | pending | keep |
| Terms | settings child | Terms content; all users | pending | pending | polish |
| Public profile | pushed from project/member cards | View another user; signed-in users | pending | pending | polish |
| Edit profile | settings/profile entry | Edit own public profile; signed-in users | pending | pending | polish |
| Verification get started | profile entry | Start identity/education verification; signed-in users | pending | pending | polish |

## Code-based findings

Severity uses Critical / High / Medium / Low. Reproduction describes a code path or a verified build/test observation; the items marked “suspected” need on-device confirmation.

| Severity | File / line | Finding and repro | Suggested fix |
|---|---|---|---|
| High (verified during Phase 0) | `lib/main.dart:53` | Calling app startup from the integration harness raised `[core/duplicate-app] A Firebase App named "[DEFAULT]" already exists`. A repeated startup can occur in the integration runner/native Firebase setup. | Guard default-app initialization with `Firebase.apps.isEmpty`; the guard is now present. Re-run the integration test to verify full launch. |
| High (suspected) | `lib/core/services/deep_link_service.dart:56-83, 105-145` | Deep links are held in a mutable singleton and opened only when `MainScreen.mainScreenReady()` fires. Cold start while signed out appears to depend on splash navigation eventually mounting MainScreen; failure or alternate auth/profile completion paths can leave a pending route unconsumed. | Cover cold/warm signed-in/signed-out project and invite links with integration tests; move pending URI into the central router redirect state in Phase 4. |
| High (suspected) | `lib/features/notifications/presentation/routing/notification_navigation_handler.dart:52-78, 116-183` | A push payload is marked handled by `_lastPayloadKey` before the asynchronous destination fetch/navigation completes. A transient fetch/navigation failure followed by the same notification tap is ignored. | Reset/advance the key only after successful routing, and add retry/error tests. |
| High (suspected) | `lib/core/routes/app_routes.dart:76-96, 116-142` | Several route cases use runtime casts (`settings.arguments as ...`) for required arguments. Opening those routes without the expected type throws during route construction rather than showing a recoverable invalid-link state. | Replace raw arguments with typed route data and validate route params centrally during go_router migration. |
| Medium | `lib/core/routes/app_routes.dart:151-187` | Unknown/malformed routes render a bare `Not Found` Scaffold. Repro: push an unrecognized route or malformed `/invite` link. | Add an app-branded recoverable error page and safe back/home action. |
| Medium | `lib/features/main/main_screen.dart:39-44, 118-142, 295-325` | The shell uses a custom `IndexedStack`, but several features push routes directly; pushed routes cover the shell and hide its bar. This conflicts with the intended persistent tab behavior. | Implement `StatefulShellRoute.indexedStack` and classify immersive routes in Phase 4. |
| Medium | `lib/features/Explore/presentation/pages/apply_project_screen.dart:78-79` | The apply completion path calls `Navigator.pop(context)` twice in sequence. If the route stack changes or one pop resolves to a parent unexpectedly, it can leave the project detail flow. | Return a typed result once and let the caller pop to a named route/root. Verify application flow on device. |
| Medium | `lib/features/project_workspace/presentation/screens/meeting_room_screen.dart:202` | Current user workspace contains an uncommitted diagnostic `debugPrint` line. It is not part of this task's commits; owner chose to keep it uncommitted and untouched. | Owner decision recorded; no change made. |
| Medium | `android/app/src/main/kotlin/com/example/teamna/MainActivity.kt` | Obsolete `com.example.teamna.MainActivity` source remains beside the active `com.teamna.app.MainActivity`. | Remove the stale source in a separately approved/explicit cleanup step after confirming no build variant references it. |
| Medium | `lib/features/auth/data/data_sources/auth_remote_data_source.dart` and `auth_remote_dataSource.dart` | Both case-differing files are tracked and have identical SHA-256. Windows checkouts are case-insensitive; imports/build tooling can resolve ambiguously and case-only renames are fragile. | Pick one canonical lowercase name and update imports in a dedicated rename commit, checking Git's case-sensitive index. |
| Medium | `lib/teamna_app.dart:20-24` | Startup is explicitly English and `saveLocale` is false to honor Phase 0's temporary English requirement. Arabic phone detection, persisted preference, and Settings language behavior are not yet implemented. | Implement the agreed device-following/persisted choice in Phase 3. |
| Medium | `lib/core/theme/app_theme.dart:160-190` | Dark `ColorScheme.primary` remains the light brand `#5B3AA8` with white foreground; theme extension selected is `#A98AE8`. A theme contrast pass should verify all generated component states, not only extension tokens. | Define explicit dark brand/on-brand tokens and measure all text/component pairs in Phase 2. |
| Low | `lib/core/theme/app_theme.dart` and `pubspec.yaml` | Theme font family is Poppins; assets declare Poppins and Montserrat but no Cairo font. Arabic currently lacks the requested Cairo typography. | Add Cairo assets and locale-aware text theme in Phase 2/3. |

## Design debt

A source scan found **296 `Color(0x...)` occurrences** and **158 `Colors.*` references** in Dart under `lib` (454 matched occurrences; includes tokens, transparency/white/black utility uses, and repeated widget usages). These counts are syntactic, not 454 unique color values. Occurrences outside `lib/core/theme` remain widespread; a script-based baseline and enforcement test belongs in Phase 2. ScreenUtil values, inline `EdgeInsets`, `BorderRadius`, and box shadows are similarly repeated; the workspace `design_system` folder should be consolidated before new feature styling.

Current theme already has a `ThemeExtension<AppSemanticColors>` and separate light/dark `ThemeData`, but there is no complete shared component catalog. Existing light palette is preserved. Dark palette is still the earlier gray-violet set (`#171321` scaffold, `#211B30` surface, `#2B2340` elevated surface); it does not yet match the requested deeper indigo-violet scale. AA contrast has not been measured across component states.

## Localization debt

`assets/translations/en.json` and `ar.json` currently contain **11 matching flattened keys**, all under `chat.*`; they do not cover the other namespaces in the requested plan. The app has only 13 visible `.tr()`-style call sites by a basic source scan. User-facing English literals remain in widgets, dialogs, validators, SnackBars, errors, empty states and status labels throughout auth, Explore, home, project creation, leader/member workspaces, tasks, meetings, profile, notifications and settings. This first pass identifies the scope; a generated exhaustive literal ledger plus extraction is Phase 3 work.

Examples: `lib/features/main/main_screen.dart` has “Quick Actions”, “Create a project”, “Start building your team”, “Open a workspace”; `lib/core/services/deep_link_service.dart` has “Log in to open this link.”; notification navigation uses “This project is no longer accessible.”; task models embed English status labels. Repository/cubit errors require audit for raw Firebase/exception leakage, especially catch paths in `lib/features/auth/data/repo/auth_repository_impl.dart`, `lib/features/home/data/datasources/home_remote_datasource.dart`, Explore data sources, and meeting/task cubits.

RTL debt includes English font hard-coding (Poppins) in widgets, physical `left/right` positioning and `EdgeInsets` used across the feature tree, and directional icon review. The app locale currently cannot follow device Arabic during Phase 0; full Arabic visual verification is pending.

## Navigation debt

Source scan counts **203** navigation-related matches for `Navigator.push*`, `pop*`, and `MaterialPageRoute` (the call sites are distributed across 100+ Dart files; count includes route declarations and nested wizard/dialog result pops). `lib/core/routes/app_routes.dart` is a central named-route switch but still accepts untyped arguments and falls back to `/p/:id` parsing. Shell tab navigation is a custom IndexedStack in `MainScreen`; pages pushed above it do not retain the bar.

Important direct navigation clusters: auth/register/verification (`features/auth`), project/details/apply and public profiles (`features/Explore`), create-team nested wizards, application details and drafts (`features/home`), task board/detail/sheets (`features/task_management`), workspace/team/settings/handoff/meeting (`features/project_workspace`, `leader_workspace`, `developer_workspace`), notifications, profile and settings. A complete filename/line ledger can be generated with:

```powershell
rg -n 'Navigator\\.(push|pushNamed|pushReplacement|pushReplacementNamed|pushAndRemoveUntil|pop|popUntil)|MaterialPageRoute|arguments:' lib --glob '*.dart'
```

`DeepLinkService` directly creates `MaterialPageRoute` for project links and uses a `WidgetsBindingObserver`; `NotificationNavigationHandler` pushes named routes using `navigatorKey`, and notification tap payloads may be queued until navigation is marked ready. These are the main migration dependencies for Phase 4.

## Feature-folder skim

Auth, onboarding, splash, profile wizard/profile, Explore, home, create-team, leader workspace, developer workspace, project workspace, task management, project chat, notifications, settings, core services/theme/DI/routes were skimmed at the feature/file-map level. Detailed device-flow evidence remains outstanding. The 57-screen table above is the file-based inventory; nested sheets and states add surfaces not counted as leaf files.

## Screenshot and device evidence

`docs/audit/screens/` is the destination requested for light/dark screen captures. The smoke test completed against the Firebase emulators. Captures of the signed-out splash are available as `docs/audit/screens/signed_out-light.png` and `signed_out-dark.png`; both show the same light splash background, so they do not verify a dark theme. The emulator disconnected during one capture attempt and was restarted. Seeded leader/member sessions were not logged in, and the remaining screens were not traversed. Their screenshot fields and visual scores stay pending; do not infer scores from the splash captures.

## Prioritized plan (estimates)

| Priority | Work | Estimate |
|---|---|---:|
| P0 | Stabilize integration launch; seed local demo data; capture splash/login and verify demo auth; establish screenshot harness | 0.5–1 day |
| P1 | Full screen visual/RTL/dark review with leader/member data; confirm/correct inventory and bug repros | 1–2 days |
| P2 | Phase 2 design tokens/components/gallery/contrast and hardcoded-color guard | 3–5 days |
| P3 | Phase 3 complete key parity/string extraction, locale persistence/date formatting/RTL review | 5–8 days |
| P4 | Phase 4 go_router migration, notification/deep-link/auth/back tests | 5–8 days |
| P5 | Phase 5 redesign directions then selected screens in order | 8–15 days |
| P6 | Phase 6 logic fixes, full test/analyze/release checks | 3–6 days |

## Phase 1 stop point

The code-based report is ready for review. Screenshot-based scoring, device repros and the full two-account screen pass remain pending. No Phase 2 changes have started.



# T2MNA Project Audit

**Audit date:** 10 December 2026 (Africa/Cairo)  
**Scope:** Source repository as present at audit time. This is an investigation-only document; no application source, Firebase configuration, dependency, or deployment change was made for this audit.

**Discovered toolchain:** Flutter 3.50.0 stable; Dart 3.14.0; DevTools 2.61.0. `pubspec.yaml` declares a Dart SDK constraint of `^3.13.7` and app version `1.0.0+1`.

## 1. Executive overview

T2MNA is a Flutter mobile-first team/project collaboration app. Its active product surface includes authentication, onboarding/profile completion, a home dashboard, project discovery and applications, project creation, user profiles, project workspaces, settings, and an untracked-in-Git task-management feature.

The repository uses a **feature-oriented but inconsistent Clean Architecture style**. Several features follow `presentation -> Cubit -> use case -> repository -> remote data source -> Firebase`; others instantiate Firebase clients in data sources without DI; and a few presentation widgets call `FirebaseAuth`/`FirebaseFirestore` directly. Two GetIt initialization systems coexist:

- `getIt` + generated Injectable registrations for Create Team, Explore, and Home.
- `sl` + manual registrations for Auth, Splash, Profile Wizard, and Leader Applications.

The app is not uniformly production-complete. Authentication, creating a project, applying to a project, project listing, and the newer task collection plumbing have verified Firestore operations. Several workspace overview/team/handoff/leadership surfaces are static demo/presentation content. **No Firestore or Storage rules files are present in the repository**, so backend authorization cannot be verified.

### Current product status at a glance

| Feature | UI | Backend | Firebase | Permissions | Overall status |
|---|---|---|---|---|---|
| Authentication | Present | Present | Auth + `users` verified | Rules not present | Partial, functional paths verified in source |
| Onboarding / profile wizard | Present | Present | Firestore + Storage verified | Rules not present | Partial |
| Home | Present | Present | Firestore streams/reads verified | Rules not present | Partial; task query is inconsistent |
| Explore / applications | Present | Present | `projects`, `requiredRoles`, `applications` verified | Rules not present | Partial; mixes real and demo projects |
| Create project | Present | Present | batched project/member/role writes verified | Rules not present | Partial |
| Project workspace list | Present | Present | live memberships/project/role streams verified | Rules not present | Partial |
| Leader workspace | Tabs present | Applications are real; other tabs mostly static | Mixed | UI-only checks for task management | Partial |
| Developer workspace | Tabs present | My Tasks is Firestore-backed; other tabs mostly static | Mixed | UI-only checks for task management | Partial |
| Task management | Present | Present | Firestore tasks/comments/activity verified | No backend authorization verified | Partial; newer untracked implementation |
| Team management | Present | Static member cards | Membership exists in Firestore | No enforced management permission verified | UI-only / incomplete |
| Handoffs | Present | No persistence found | No handoff collection found | Not verified | UI-only / static |
| Co-leader management | Static transfer screen exists | No role/permission persistence found | No matching schema found | Not implemented | Not implemented |
| Project settings | Account settings exist | Mixed/static | Some auth/profile data | Not verified | No project-specific settings workflow |
| Notifications | Settings UI exists | No FCM code found | No messaging integration found | N/A | UI-only / not implemented |

## 2. Repository safety and baseline

At the start of this audit, `git status --short` reported an already dirty worktree. The following are **pre-existing or in-progress changes and were not changed by this audit**:

- Modified: `lib/core/routes/app_routes.dart`, `lib/core/routes/routes_name.dart`.
- Modified workspace files: `lib/features/developer_workspace/presentation/screens/developer_workspace_screen.dart`, `lib/features/leader_workspace/presentation/screens/leader_workspace_screen.dart`, `lib/features/project_workspace/presentation/pages/project_workspace_screen.dart`, `lib/features/project_workspace/presentation/screens/workspace_team.dart`, `lib/features/project_workspace/presentation/widgets/workspace_tabs.dart`.
- Modified: `lib/features/leader_workspace/presentation/leader_applicants/widgets/applicant_card.dart`.
- Untracked: `lib/features/task_management/`, `lib/features/task_management.zip`, and `test/features/`.

Ignored build/tool output includes `.dart_tool/`, `build/`, Android Gradle files, generated platform files, and IDE directories. The sole audit artifact is this file.

## 3. Application startup, architecture, and navigation

### Startup

`lib/main.dart` performs, in order:

1. `WidgetsFlutterBinding.ensureInitialized()`.
2. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.
3. Injectable registration through `configureDependencies()`.
4. `ScreenUtil.ensureScreenSize()`.
5. manual service registration through `initServiceLocator()`.
6. `runApp(const TeamnaApp())`.

`lib/teamna_app.dart` creates a `ScreenUtilInit` with design size `375 x 812`, then a `MaterialApp` with `RouteNames.splash` as its initial route and `AppRoutes.onGenerateRoute` as its router. It does not set `theme`, `darkTheme`, `locale`, or `localizationsDelegates` despite `easy_localization` assets existing.

`SplashCubit` in `lib/features/splash/presentation/cubit/splash_cubit.dart` waits two seconds, checks SharedPreferences onboarding state, checks Firebase Auth, reads `users/{uid}.profileCompleted` when online, and routes to onboarding, login, profile wizard, or main app. The network-failure path falls back to the cache.

```mermaid
flowchart LR
  A[main.dart] --> B[Firebase.initializeApp]
  B --> C[Injectable getIt]
  C --> D[Manual sl GetIt registrations]
  D --> E[TeamnaApp]
  E --> F[SplashScreen / SplashCubit]
  F -->|onboarding| G[Onboarding]
  F -->|anonymous| H[Login]
  F -->|profile incomplete| I[Profile Wizard]
  F -->|complete| J[MainScreen]
  J --> K[Home / Explore / Workspace / Profile]
```

### Routes

Defined in `lib/core/routes/routes_name.dart`; generated in `lib/core/routes/app_routes.dart`:

| Named route | Destination |
|---|---|
| `/` | `SplashScreen` |
| `/onboarding` | `OnboardingScreen` |
| `/login`, `/register` | Auth screens with `AuthCubit` from `getIt` |
| `/profile-wizard`, `/profile-success` | Profile completion surfaces |
| `/main-app` | `MainScreen` |
| `/project-workspace` | `ProjectWorkspaceScreen` |
| `/leader-workspace` | `LeaderWorkspaceScreen(ProjectWorkspaceModel)` |
| `/developer-workspace` | `DeveloperWorkspaceScreen(ProjectWorkspaceModel)` |
| `/task-board` | Standalone `TaskBoardScreen` and a newly constructed `TaskCubit` |

Unknown named routes resolve to a simple `Not Found` scaffold.

`MainScreen` uses an `IndexedStack` for Home, Explore, Project Workspace, and Profile, overlaid by a custom glass-style bottom bar. Its quick-action sheet pushes project creation, static transfer leadership, static scope update, and static leave/handoff routes. The workspace list chooses Leader versus Developer routes using each loaded project's per-membership role, not a global role.

### Architectural data flow

The intended pattern is visible in Auth, Create Team, Explore, Home, Leader Applications, Project Workspace, and Task Management:

```mermaid
flowchart LR
  UI[Screen / widget] --> C[Cubit]
  C --> U[Use case]
  U --> R[Repository contract/implementation]
  R --> DS[Remote data source]
  DS --> F[Firebase]
```

This pattern is not consistently followed:

- `TaskBoardScreen` and `TaskDetailScreen` read `FirebaseAuth.instance.currentUser` in presentation.
- `ProjectWorkspaceScreen` reads `FirebaseAuth.instance` in presentation.
- `ProjectWorkspaceModel.getProject` reads Firestore directly in a model file.
- `ProfileFirebaseDataSource` is called by profile views without a repository/Cubit layer.
- Create Team, Explore, and Home datasource constructors instantiate Firebase directly rather than receiving it from DI.

## 4. Folder and feature inventory

| Feature/module | Important paths | Purpose and verified status |
|---|---|---|
| Core | `lib/core/` | colors, typography, sizing, cache, errors, DI, routing, shared widgets. Mixed conventions. |
| Splash | `features/splash/` | Auth/onboarding/profile gate via `SplashCubit`; Firebase-backed. |
| Auth | `features/auth/` | email/password, Google, reset password, logout; repository pattern and Auth Firebase data source. |
| Onboarding | `features/onboarding/` | local multi-page UI; cache integration is used by Splash. |
| Profile wizard | `features/profile_wizard/` | profile completion and optional Firebase Storage verification upload. |
| Profile | `features/profile/` | current-user profile read/edit; Cloudinary image upload, direct datasource use. |
| Home | `features/home/` | Firestore-backed summary/recommendations/drafts; has unscoped task read. |
| Explore | `features/Explore/` | published projects and applications; adds local demo projects. |
| Create Team | `features/create_team/` | multi-step project creation with actual batched Firestore write. |
| Project workspace | `features/project_workspace/` | user project subscriptions, project role routing, shared workspace tabs/widgets. |
| Leader workspace | `features/leader_workspace/` | application review works against Firestore; transfer/handoff screens include static data. |
| Developer workspace | `features/developer_workspace/` | shared tabs and task board restricted in UI to assignee. |
| Task management | `features/task_management/` (untracked) | project-scoped tasks, comments, activity, archive, and one-level subtasks. |
| Settings | `features/settings/` | account/appearance/privacy/notifications/help/terms UI; no project settings flow found. |
| Main | `features/main/main_screen.dart` | bottom navigation and quick actions. |

No additional workspace role screen besides **Leader** and **Developer** was found. The only persisted membership roles directly evidenced are `leader` and arbitrary application `roleTitle` values (typically a discipline/title), not a `coLeader` role.

## 5. Design system and UI/UX audit

### Verified tokens and reusable components

| Concern | Source | Actual implementation |
|---|---|---|
| Palette | `lib/core/theme/app_colors.dart` | Primary `#5B3AA8`; purple `#8666D0`; peach background `#FBF0E6`; orange `#FF8A24`; green `#2BA58B`; red `#E5584F`; white `#FFFFFF`; semantic light surfaces. |
| Typography | `lib/core/theme/app_text_style.dart`, `pubspec.yaml` | `TextStyles` uses responsive `ScreenUtil` sizes. Bundled Poppins and Montserrat fonts; many widgets explicitly select Poppins. |
| Spacing | `lib/core/constants/app_design.dart`, `app_sizes.dart` | Workspace horizontal padding is `24.w`; other screens use `AppSizes`. This is not a single uniform spacing system. |
| Radius/shadows | `app_sizes.dart`, local widgets | Rounded cards/sheets are commonly 14–28 logical pixels, but values vary by feature. |
| Shared widgets | `core/shared/widgets/` | `MainAppBar`, `AppButton`, `AppTextField`, `CustomSearchBar`, `CustomFilterTabs`, `AppBottomNavigation`, SVG wrapper. |
| Responsiveness | `flutter_screenutil`, `ScreenUtilInit` | Most screens use `.w`, `.h`, `.sp`. Some task/workspace widgets use fixed values; no formal breakpoint utility was found. |
| RTL/localization | `assets/translations/{en,ar}.json`, `easy_localization` dependency | **Not verified as wired**: `TeamnaApp` does not configure localization delegates or locale. Several layouts use physical `left`/`right`. |
| Theme/dark mode | `core/theme/app_theme.dart`, settings UI | `app_theme.dart` is present, but `MaterialApp` does not apply it. Settings includes appearance/dark preview widgets; end-to-end theme switching is not verified. |
| Motion | `flutter_animate`, Lottie, `AnimatedContainer`/`AnimatedScale` | Main bottom nav has restrained animations; onboarding/profile and handoff success use Lottie. |

### Screen inventory

| Screen | File | Entry point | Layout/data/interactions | UI status | Functionality / issues |
|---|---|---|---|---|---|
| Splash | `features/splash/presentation/splash_screen.dart` | initial route | Branded splash; Cubit decides route | Unknown visual | Functional routing logic verified |
| Login/Register | `features/auth/presentation/ui/*.dart` | routes | forms + `AuthCubit` | Basic | Firebase auth implemented; visual runtime not audited |
| Onboarding | `features/onboarding/presentation/ui/onboarding_screen.dart` | Splash | panels, illustration, dots | Basic | local flow; cache behavior inferred from Splash |
| Profile Wizard | `features/profile_wizard/presentation/ui/profile_wizard_screen.dart` | Splash | staged profile/verification form | Basic | Firestore/Storage persistence verified |
| Main | `features/main/main_screen.dart` | main app route | IndexedStack + floating glass nav + quick actions | Polished custom | Quick actions include static leadership/handoff flows |
| Home | `features/home/presentation/views/home_screen.dart` | Main tab | summary, recommendations, drafts | Basic/polished | live Firestore aggregation; potentially expensive |
| Explore | `features/Explore/presentation/pages/project_screen.dart` | Main tab | project cards/filtering/details/application | Basic | real published projects mixed with demo items |
| Create Team | `features/create_team/presentation/views/build_team_*.dart` | quick action | multi-step build/review/publish | Basic | persistence verified; options are hard-coded |
| Project Workspace | `features/project_workspace/presentation/pages/project_workspace_screen.dart` | Main/route | project list cards, loading skeleton/empty/error | Basic | live membership loading verified |
| Leader Workspace | `features/leader_workspace/presentation/screens/leader_workspace_screen.dart` | project card | AppBar + five indexed tabs | Visually inspected | Tasks/applications connected; overview/team/handoffs static or mixed |
| Developer Workspace | `features/developer_workspace/presentation/screens/developer_workspace_screen.dart` | project card | AppBar + four indexed tabs | Source-only | My Tasks connected; overview/team/handoffs static or mixed |
| Task Board | `features/task_management/presentation/screens/task_board_screen.dart` | workspace Tasks/My Tasks; named route | header, metrics, search, status chips, cards/create sheet | Visually inspected | Firestore-backed; mobile board current rendered review completed |
| Task Detail | `features/task_management/presentation/screens/task_detail_screen.dart` | task card push | title/status/properties/subtasks/comments/activity/actions | Visually inspected | Firestore-backed streams; profile names unresolved from membership |
| Leader Applications | `leader_applicants/views/leader_applicants_view.dart` | Leader tab | role filters, applicant cards, decision actions | Source-only | application stream + decision transaction verified |
| Team | `project_workspace/presentation/screens/workspace_team.dart` | workspace Team tab | four hard-coded members + snackbars | Static | does not render `project.members` |
| Handoffs | `project_workspace/presentation/screens/workspace_handoffs.dart` | workspace Handoffs tab | explainer + two fixed handoff cards | Static | no persistence/workflow |
| Transfer leadership | `leader_applicants/views/transfer_leadership_view.dart` | Main quick action | hard-coded member selector | Static | only Snackbar/navigation |
| Leave handoff | `leader_applicants/views/leave_project_handoff_view.dart` | Main quick action | validated form, confirmation, success view | UI-only | does not save or leave project |
| Settings | `features/settings/presentation/pages/` | profile/settings navigation | account/privacy/appearance/notifications/etc. | Basic | project settings not found; many settings persistence paths not verified |

### Supporting-screen appendix

The following source screens exist and were inspected for role in the product. Their widget trees were not all rendered in this audit; their status is therefore source-based.

| Screen group | Exact files | Data/functional status |
|---|---|---|
| Profile | `features/profile/presentation/views/profile_view.dart`, `edit_profile_view.dart`, `verification_get_started_view.dart` | Current user profile is read/written through `ProfileFirebaseDataSource`; photo upload goes to Cloudinary. Profile statistics/activity cards are present, but their aggregation/persistence is not verified. |
| Profile wizard | `features/profile_wizard/presentation/ui/profile_wizard_screen.dart`, `profile_success_screen.dart` | Wizard Cubit/repository data source persists to `users/{uid}` and optional Firebase Storage verification document. |
| Create Team | `features/create_team/presentation/views/build_team_problem_view.dart`, `build_team_roles_view.dart`, `build_team_stack_view.dart`, `build_team_commitment_view.dart`, `build_team_review_view.dart`, `build_team_published_view.dart` | Multi-step UI; the final save route writes project/member/required-role data. Option catalog remains hard-coded in the datasource. |
| Explore | `features/Explore/presentation/pages/project_screen.dart`, `project_details_screen.dart`, `apply_project_screen.dart` | Project stream/filter/details/application UI. Firebase projects are supplemented with `demoProjects`, so displayed result is mixed. |
| Settings | `features/settings/presentation/pages/settings_screen.dart`, `account_screen.dart`, `appearance_screen.dart`, `dark_mode_preview_screen.dart`, `privacy_security_screen.dart`, `notifications_screen.dart`, `language_screen.dart`, `help_support_screen.dart`, `terms_screen.dart`, `about_teamna_screen.dart` | Account/settings presentation surfaces. A small number read Auth state; no verified FCM subscription, app-wide theme, localization, account deletion, or project-management persistence flow was found. |
| Leader applicant/support flows | `features/leader_workspace/presentation/leader_applicants/views/leader_applicants_view.dart`, `handoff_submitted_view.dart`, `leave_project_handoff_view.dart`, `transfer_leadership_view.dart`, `scope_update_bottom_sheet.dart` | Applications has a real stream/decision transaction. Leave/transfer/scope support flows are static/UI-only unless otherwise noted above. |
| Draft projects | `features/home/presentation/views/draft_projects_screen.dart`, `widgets/draft_proj_details_screen.dart` | Presented from the Home draft data flow; project publication is a direct project document status update. |

### Visual inspection actually performed

The Android emulator was run during the immediately preceding UI validation pass. The following current authenticated Leader workspace screens were visually inspected: **Leader Tasks tab**, **Task Details**, and **Create Task sheet**. The Task Board showed five workspace labels, a two-column metric grid, search/chip filters, and a single Firestore-loaded task card. The Create Task sheet showed Basic Information, Workflow, assignment, schedule, and sticky actions. Developer workspace, filters, member selector, subtask sheet, and settings were not visually inspected in this audit.

### Specific UI/UX findings

- `WorkspaceOverview` (`project_workspace/presentation/screens/workspace_overview.dart`) displays literal Sprint/week, 38%, 12-of-31, active-member, and blocked-task content. It is not calculated from task data.
- `WorkspaceTeam` renders named people (Sara/Nour/Hana/Omar) regardless of Firestore membership.
- `WorkspaceHandoffs` renders named past handoffs (Karim/Youssef) and has no loading/error/empty data state.
- Task cards currently use a truthful membership-role fallback such as `Project member · Back-End Engineer`; they do not resolve a `users/{uid}` profile to a real display name/photo.
- Leader Applications nests a complete `Scaffold` inside an `IndexedStack` workspace tab, causing potentially duplicated safe areas and page ownership.
- Settings has substantial UI but no verified global theme/localization connection or project-scoped management settings.

## 6. Task management deep audit

### Model and Firestore map

Task implementation is located under the **untracked** `lib/features/task_management/` tree.

```
projects/{projectId}
  tasks/{taskId}
    comments/{commentId}
    activity/{activityId}
```

`ProjectTaskModel` in `data/models/project_task_model.dart` verifies these fields:

| Field | Type / meaning |
|---|---|
| `projectId`, `title`, `description`, `reporterId` | String |
| `type` | `task`, `bug`, `feature`, `subtask` enum string |
| `priority` | `low`, `medium`, `high`, `urgent` enum string |
| `status` | `todo`, `inProgress`, `inReview`, `blocked`, `done` enum string |
| `assigneeId`, `parentTaskId` | nullable String |
| `dueDate`, `createdAt`, `updatedAt`, `archivedAt` | Firestore Timestamp/nullable DateTime |

Comments contain `authorId`, `content`, `parentCommentId`, `createdAt`, `updatedAt`. Activities contain `actorId`, `type`, `details` map, and `createdAt`.

`watchTasks` orders the full project task subcollection by `updatedAt` descending, maps models, then removes locally archived tasks. Comments are ordered ascending by `createdAt`; activity descending by `createdAt`. This means archived tasks are not accessible through the normal stream and there is no restore method found.

### Actual flow

`TaskBoardScreen` owns no repository itself when embedded: Leader/Developer workspace state creates a `TaskCubit(TaskUseCases(TaskRepositoryImpl()))` once and disposes it with the workspace. `TaskBoardScreen.initState` calls `watchTasks(project.id)`; embedded disposal deliberately leaves ownership to its workspace. The standalone `/task-board` route constructs a separate Cubit.

```mermaid
flowchart LR
  A[Leader/Developer Workspace IndexedStack] --> B[TaskBoardScreen]
  B --> C[TaskCubit]
  C --> D[TaskUseCases]
  D --> E[TaskRepositoryImpl]
  E --> F[TaskRemoteDataSourceImpl]
  F --> G[projects/{projectId}/tasks]
```

### Verified functionality

| Area | Actual status |
|---|---|
| Board | **Partial, connected.** Statuses are To Do, In Progress, In Review, Blocked, Done. Board is a mobile grouped list rather than drag/drop Kanban; empty groups are suppressed in All view. |
| Leader behavior | **Conditional UI only.** Create is shown when current uid equals `createdByUserId` or the membership role equals literal `leader`. |
| Developer behavior | **Connected with UI filter.** `onlyAssignedToCurrentUser` filters list and metrics to `assigneeId == FirebaseAuth.currentUser.uid`. No rules enforcement is present. |
| Search/filter | **Partial.** Search title/description, status, priority, and type are implemented. No persisted list/board selector, assignee filter, or due-date filter was found. |
| Create | **Connected.** Title required; description/type/priority/assignee/due date controls; writes task and `task_created` activity in a batch. Membership selector uses project membership but does not fetch user profiles. |
| Edit | **Connected.** Task detail edit form pre-populates supported fields and calls `updateTask`; it writes a `task_updated` activity. Status is handled separately. |
| Status/assignment | **Connected.** Firestore transactions update status or assignee and record events. Task datasource checks existence and status update rejects archived task. |
| Comments | **Connected.** batch creates comment/activity and updates task timestamp. Model supports parent comment id, but detailed reply UX should be verified before calling it complete. |
| Subtasks | **Partial, connected.** A child task uses `parentTaskId` in the shared tasks collection. UI calculates one-level completion from loaded tasks. No recursive nesting behavior was found. |
| Archive | **Connected.** Sets `archivedAt` and records activity. No restore/archived view found. |
| Attachments | **Not implemented.** No task attachment model/storage path/data source call found. |
| Task profile lookup | **Not implemented.** Board/detail display membership fallbacks, not actual `users` profile records. |

### Permission reality

Task `canManage` is derived in `TaskBoardScreen` from current Firebase Auth uid plus `project.createdByUserId` or `members[uid].role == 'leader'`. `TaskDetailScreen` receives that boolean. The datasource itself does **not** validate project membership, creator role, assignee membership, or actor authorization. This is UI/presentation gating, not backend authorization. Co-leader permissions are not represented in `ProjectMemberModel`.

### Task implementation limitations

- `TaskRemoteDataSourceImpl` directly creates `FirebaseFirestore.instance`, rather than using existing DI.
- `updateTask` does not update task `status`; status is a separate operation.
- `updateAssignee` does not verify that the assignee belongs to the project.
- Activity `details` records IDs/booleans and is not joined to profile documents; actor names are not reliably available.
- Collection ordering by `updatedAt` can require Firestore fields to be present on older task documents; no index file exists.

## 7. Firebase and backend audit

### Firebase products actually referenced

| Product | Evidence | Status |
|---|---|---|
| Firebase Core | `main.dart`, `firebase_options.dart` | initialized |
| Firebase Auth | auth datasource, Splash, workspace/task presentation | email/password and Google sign-in used |
| Cloud Firestore | all feature datasources | extensively used |
| Firebase Storage | Profile Wizard verification upload | used for verification documents |
| Cloudinary (external) | `ProfileFirebaseDataSource` | used for profile-image upload, not Firebase Storage |
| Firebase Messaging | No source/package usage found | not implemented |
| Cloud Functions | No source/config directory found | not implemented / not verified |

`firebase.json` only declares Flutter platform configuration; it does **not** reference Firestore rules, Storage rules, indexes, or Functions. Configuration identifiers are intentionally omitted from this document.

### Verified collection map

| Path | Purpose | Fields evidenced | Reads/writes |
|---|---|---|---|
| `users/{uid}` | auth/profile/user ownership | auth initial fields; `profileCompleted`; `name`/`fullName`, email, profile image, role/city/bio/github, wizard fields, `createdProjects` | Auth registration/Google create; Splash read; Home/profile reads; wizard/profile updates |
| `projects/{projectId}` | project root | `id`, `createdByUserId`/legacy `ownerId`, name, statement, domain, tech stack, status, URL, commitment fields | Create Team batch write; Home/Explore/Workspace streams; publish update |
| `projects/{projectId}/members/{uid}` | membership | `userId`, `role`, `joinedAt` | created with leader; application acceptance adds applicant; workspace listens |
| `projects/{projectId}/requiredRoles/{roleId}` | seats/open roles | `title`, `subtitle`, `category`, `totalSeats`, `filledSeats` | Create Team write; workspace and Explore read |
| `projects/{projectId}/tasks/{taskId}` | task work | task model fields in section 6 | Task stream/create/update/archive |
| `.../tasks/{taskId}/comments/{commentId}` | discussions | author/content/parent/timestamps | Task detail stream/write |
| `.../tasks/{taskId}/activity/{activityId}` | system task audit events | actor/type/details/timestamp | Task detail stream/write |
| `applications/{applicationId}` | project applications | project/applicant/role/pitch/portfolio/availability/status/created/reviewed fields | Explore creates; Leader streams and decides |

### Data integrity and access risks

**Verified:**

- No `firestore.rules`, `storage.rules`, Firestore index configuration, or Functions source was found. Repository code cannot demonstrate backend authorization.
- Leader application decision transaction checks current application status and avoids duplicate member creation, but does not check caller ownership/leader role in code or a verified rule.
- Task writes use batches/transactions for related activity events, which improves client-side atomicity but does not provide authorization.
- `WorkspaceTeam`/handoffs are static and therefore not evidence of their backend workflows.
- `HomeRemoteDataSource.watchHomeData` queries root `tasks`, while current task management writes `projects/{projectId}/tasks`; its open-task count will not include new nested tasks unless another legacy root collection exists.
- Explore explicitly appends `demoProjects`, so Explore is not a pure Firebase view.

**Potential / needs production validation:**

- `collectionGroup('members').where('userId', isEqualTo: uid)` may require an index or suitable rules; no index file was found.
- Home processes all `projects` and then performs per-user/per-application/root-task reads. It can create excessive reads at scale.
- Project workspace starts nested listeners per member project; this is intentionally cleaned on cancellation but can be costly with many projects.
- Existing project schema accepts both `createdByUserId` and `ownerId` in different readers, indicating legacy compatibility complexity.

### Security rules conclusion

Security policy is **not verifiable from the repository**. UI checks must not be treated as protection. Sensitive operations requiring backend rules/trusted logic include application decision/member insertion, project status publishing, project membership reads/writes, task CRUD/comment/activity, and leadership transfer. No rules are created or deployed by this audit.

## 8. Roles and permissions matrix

| Action | Primary leader | Co-leader | Developer / member | Backend enforcement |
|---|---|---|---|---|
| View own workspace projects | Conditional: creator/membership stream | Not represented | Conditional: membership stream | Not verified |
| Open Leader workspace | Route chosen when `createdByUserId == uid` or membership role is literal `leader` | Not represented | Denied by routing logic | Not verified |
| Create task | Allowed by `canManage` UI predicate | Not represented | UI denied | None found |
| Edit/archive/assign task | Allowed by passed `canManage` UI predicate | Not represented | UI denied, except status controls need runtime confirmation | None found |
| View assigned task | Allowed | Not represented | Filtered by UI to current uid | No task read rule found |
| Comment | UI exposed in task detail | Not represented | UI exposed | None found |
| Review/accept application | Leader Applications has action | Not represented | No workspace action found | Transaction lacks caller authorization check |
| Manage team/remove member | Invite/action snackbars only | Not represented | No | Not implemented |
| Promote/manage co-leader | No persisted capability | Not implemented | No | Not implemented |
| Transfer leadership | Static nomination UI | Not implemented | Static member list | Not implemented |
| Submit/approve handoff | Static leave/handoff UI | Not represented | Static | Not implemented |
| Leave project | Static handoff confirmation | Not represented | Static | Not implemented |

## 9. Workspace deep audit

### Project workspace list

`ProjectWorkspaceScreen` constructs `ProjectWorkspaceCubitCubit(ProjectWorkspaceUsecase(ProjectWorkspaceRepoImp(ProjectWorkspaceRemoteDatasources())))` directly. It reads Auth uid in presentation, subscribes to `watchMyProjects`, and renders loading skeleton/error/empty/card states. The remote datasource combines:

- `collectionGroup('members').where('userId', isEqualTo: uid)`;
- `projects.where('createdByUserId', isEqualTo: uid)`;
- per-project document/member/requiredRoles listeners.

Project cards decide route based on project-specific role. This is one of the stronger real-time workspace flows.

### Leader workspace

Tabs in `LeaderWorkspaceScreen` are Overview, Applications, Team, Tasks, and Handoffs, owned by an `IndexedStack`. The outer `MainAppBar` and `WorkspaceTabs` remain in place. A single state-owned `TaskCubit` is passed to the embedded Task Board and closed in workspace disposal.

- **Overview:** `WorkspaceOverview` is static sprint/progress/blocker text plus a static overview card. It does not calculate project metrics.
- **Applications:** `LeaderApplicantsView` gets applications for the project, filters pending apps by required role, and streams each user profile. Decisions call `LeaderWorkspaceApplicationCubit` -> `LeaderWorkspaceUsecases` -> repo -> datasource transaction. It is the only verified leader-management workflow.
- **Team:** static member cards and snackbars, not Firestore membership rendering.
- **Tasks:** connected task board, detailed in section 6.
- **Handoffs:** static cards, no handoff model/repository/datasource.
- **Settings action:** AppBar settings icon has no verified navigation/callback.

### Developer workspace

Tabs are Overview, Team, My Tasks, and Handoffs in an `IndexedStack` with a state-owned TaskCubit.

- **Overview:** same static `WorkspaceOverview` as Leader.
- **Team:** same static cards, management controls hidden.
- **My Tasks:** same embedded `TaskBoardScreen` with UI-level `onlyAssignedToCurrentUser: true`.
- **Handoffs:** same static `WorkspaceHandoffs`.
- **Developer project settings / leave flow:** no developer workspace settings tab. A global Main quick action opens static `LeaveProjectHandoffView` unrelated to a selected project.

## 10. Navigation/user-flow map

```mermaid
flowchart TD
  A[Auth/Profile complete] --> B[MainScreen]
  B --> C[Home]
  B --> D[Explore]
  D --> E[Project details]
  E --> F[Apply Project]
  B --> G[ProjectWorkspaceScreen]
  G -->|project creator or member role leader| H[LeaderWorkspace]
  G -->|other membership role| I[DeveloperWorkspace]
  H --> J[Tasks tab]
  I --> K[My Tasks tab]
  J --> L[TaskDetailScreen]
  K --> L
  L --> M[Edit/status/archive/comment/subtask actions]
```

Verified route-versus-tab distinctions:

- Workspace navigation is tab switching through `IndexedStack`, not a route push.
- Task Details is pushed with `MaterialPageRoute` from task cards.
- Standalone `/task-board` remains an additional route, but normal workspace task navigation is embedded.
- Applicant Details is **not verified as a dedicated route**; profile information is composed within application cards through `UserProfileCubit`.
- Transfer leadership and leave handoff are pushed from Main quick actions, not scoped to a selected workspace/project.

## 11. Testing and health

### Tests and analysis executed during the prior task UI validation

| Command | Actual result |
|---|---|
| `flutter test test/features` | Passed: 2 task model tests (`project_task_model_test.dart`) |
| `flutter analyze lib/features/task_management lib/features/project_workspace/presentation/widgets/workspace_tabs.dart` | No errors; 3 `deprecated_member_use` informational findings for `package:flutter/material.dart` in task/workspace files |
| `git diff --check` | Passed |
| Android debug build/run | Built, installed, and ran on `emulator-5554`; task board/detail/create UI inspected |

`test/widget_test.dart` exists but had previously been reported as failing because it has no `main`; it was not included in the focused successful invocation. There are no integration tests found. The analyzer configuration is standard `flutter_lints` with platform/build exclusions and no custom active rules.

### Technical debt indicators

- New Task Management is untracked alongside a `task_management.zip` archive.
- Multiple datasource naming/casing conventions (`data_sources`, `datasources`, `remoteDataSource`) coexist.
- Dual GetIt bootstraps make ownership and test replacement harder.
- Several static workflow screens resemble live product functionality but have no persistence.
- Material import deprecation notices are emitted by the installed Flutter SDK; no suppression was added.

## 12. Remaining work, prioritized

### P0 — security and data integrity

1. **Add and deploy reviewed Firestore/Storage rules and index configuration.** No policy file exists. Protect `projects`, membership subcollections, `applications`, task subcollections, and user documents. Leadership transfer/application acceptance may need Cloud Functions/trusted backend because client Firestore transactions are not an authorization boundary. Relevant paths: all Firebase datasources; `firebase.json`.
2. **Resolve root versus nested task schema use.** Home reads root `tasks`; Task Management writes `projects/{projectId}/tasks`. Relevant: `home/data/datasources/home_remote_datasource.dart`, `task_management/data/datasources/task_remote_datasource.dart`.
3. **Enforce authorization in data/security layer.** Current task and application privilege checks are UI/client logic. Relevant: Task datasource, Leader datasource, absent rules.

### P1 — core product workflows

1. Replace static workspace overview metrics with task/application/member-backed aggregates.
2. Replace static `WorkspaceTeam` with membership/profile streams; add authorized member management.
3. Implement persisted handoff model/workflow and project-scoped developer leave flow.
4. Implement real leadership transfer and, if required, a backward-compatible co-leader permission schema.
5. Implement task profile lookup through a datasource/repository/use case, so task UI has names/photos rather than membership fallbacks.
6. Complete project-specific settings and connect AppBar settings action.

### P2 — substantial UX improvements

1. Remove Explore demo items from production data or make demonstration mode explicit.
2. Add application status tabs/profile detail navigation and validated applicant fields where data exists.
3. Finish task filters (assignee/due date) and decide whether attachments/restore are in scope.
4. Wire localization/RTL and theme into `TeamnaApp`; replace physical directional layout use where needed.

### P3 — polish and maintainability

1. Consolidate DI around one registration mechanism.
2. Move presentation Firebase reads behind application/domain abstractions.
3. Add widget/integration tests for navigation, membership role routing, task permissions, and Firestore mappings.
4. Remove/archive obsolete static workspace widgets only after replacing their flows with connected versions.

## 13. Important file reference

| Area | Files |
|---|---|
| App startup/routing | `lib/main.dart`, `lib/teamna_app.dart`, `lib/core/routes/app_routes.dart`, `lib/core/routes/routes_name.dart` |
| DI | `lib/core/di/service_locator.dart`, `lib/core/di/injection.dart`, `lib/core/di/injection.config.dart` |
| Design system | `lib/core/theme/app_colors.dart`, `app_text_style.dart`, `app_theme.dart`, `lib/core/constants/app_design.dart`, `app_sizes.dart`, shared widgets |
| Auth/Splash | `features/auth/data/data_sources/auth_remote_dataSource.dart`, `features/auth/presentation/cubit/auth_cubit.dart`, `features/splash/presentation/cubit/splash_cubit.dart` |
| Profiles | `features/profile/data/datasources/profile_firebase_datasource.dart`, `features/profile/data/models/user_profile_model.dart`, `features/profile_wizard/data/data_sources/remoteDataSource.dart` |
| Projects | `features/create_team/data/datasources/create_team_remote_datasource.dart`, `features/project_workspace/data/datasources/project_workspace_remote_datasources.dart`, `features/project_workspace/data/models/project_workspace.dart` |
| Explore/applications | `features/Explore/data/datasources/explore_remote_datasource.dart`, `features/leader_workspace/data/datasource/leader_workspace_remote_datasources.dart`, `features/leader_workspace/presentation/leader_applicants/views/leader_applicants_view.dart` |
| Workspaces | `features/leader_workspace/presentation/screens/leader_workspace_screen.dart`, `features/developer_workspace/presentation/screens/developer_workspace_screen.dart`, `features/project_workspace/presentation/screens/workspace_{overview,team,handoffs}.dart`, `features/project_workspace/presentation/widgets/workspace_tabs.dart` |
| Tasks | `features/task_management/data/models/project_task_model.dart`, `data/datasources/task_remote_datasource.dart`, `data/repositories/task_repository_impl.dart`, `domain/usecases/task_usecases.dart`, `presentation/cubit/task_cubit.dart`, `presentation/screens/task_board_screen.dart`, `task_detail_screen.dart` |
| Tests | `test/features/task_management/data/models/project_task_model_test.dart`, `test/widget_test.dart` |

## 14. Instructions for ChatGPT Working on This Repository

1. Treat the current architecture as **mixed feature-based Clean Architecture**, not perfectly uniform Clean Architecture. Follow the nearest established feature pattern; do not perform a broad rewrite while adding a small feature.
2. Prefer `DataSource -> Repository -> UseCase -> Cubit -> UI` for new Firebase-backed workflows. Avoid adding more presentation-level Firebase calls.
3. Be careful with the two DI mechanisms. Create Team/Explore/Home use generated `getIt`; Auth/Splash/Profile Wizard/Leader Applications use manual `sl`. Task Management currently constructs its chain manually in workspace state and route creation.
4. Workspace role is per project. `ProjectWorkspaceScreen` loads project memberships and routes creator/literal `leader` role to Leader Workspace; other members go to Developer Workspace. There is no current co-leader schema.
5. Tasks are project-subcollection data, not root `tasks`: `projects/{projectId}/tasks/{taskId}` plus comments/activity subcollections. Preserve `parentTaskId` one-level subtasks and archive semantics.
6. Keep TaskCubit owned by the workspace for embedded tabs; do not close it when a tab widget is merely disposed. Do not use a route push for ordinary workspace tab switching.
7. Reuse `AppColors`, `TextStyles`, ScreenUtil, `AppDesign`, `AppSizes`, and existing shared widgets. Do not assume `app_theme.dart`, localization, or dark mode is globally wired—they are not verified.
8. Handle these files cautiously because the worktree already contains user/in-progress modifications: `app_routes.dart`, `routes_name.dart`, leader/developer workspace screens, project workspace screen/team/tabs, applicant card, untracked Task Management, and untracked task tests.
9. Do not call static demonstration content a working feature. `WorkspaceOverview`, `WorkspaceTeam`, `WorkspaceHandoffs`, leadership transfer, and leave handoff are especially important examples.
10. The next safe implementation sequence is: (a) security rules/indexes and schema compatibility decision; (b) task/profile resolution and authorization; (c) real workspace metrics/team/handoffs; (d) project settings/co-leader design; (e) tests and localization/theme integration.

## 15. Audit limitations

- The repository has no deployed Firebase rules, Firestore data export, Emulator Suite configuration, or Functions source. Actual production rules, indexes, data shapes beyond code, and deployed backends are **not verified**.
- Only the authenticated Leader task surfaces were rendered during the preceding app run. Other screen assessments are source-based.
- This audit does not reveal secrets or copy Firebase configuration credentials.
- The audit has not altered application code. It records the repository state, including pre-existing uncommitted work.

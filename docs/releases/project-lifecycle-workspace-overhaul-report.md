# Project lifecycle and workspace overhaul

## Status

PARTIALLY COMPLETED. Local product changes and functional regression tests are available. End-to-end acceptance remains unverified. No production deployment, billing change, version bump, release publication or final release APK build was performed.

## Implementation and verification map

| Area | Status | Problem, work and remaining limitations |
| --- | --- | --- |
| 0. Architecture | COMPLETED | Inspected the existing Flutter/Cubit, repository, model and navigation paths and prior reports. Reused the existing systems. The working tree already contained extensive changes. |
| 1. Workspace tabs | PARTIALLY COMPLETED | The list mixed lifecycle states. Added Active and Completed filtering based on project status, independently of recruitment. Existing list and state widgets are reused. Draft, archived and cancelled projects are excluded. Unknown legacy statuses remain active. Existing access and history behavior was not verified against live accounts. |
| 1. Workspace visual review | PARTIALLY COMPLETED | Reused existing cards and navigation for the two tabs. Broad widget tests cover some Workspace layouts. A full visual inspection of every Workspace section and device size remains outstanding. |
| 2. Sharing | PARTIALLY COMPLETED | Added a native share flow with optional role selection, stable project links and role query context through existing deep-link handling. Role IDs are read from role documents and legacy embedded data where available. Project details show role description, skill priorities, commitment and seat information when stored. A missing or filled shared role cannot silently select a different role in the details flow. The complete two-account login, application and approval journey remains unverified. |
| 3. Application schedule | PARTIALLY COMPLETED | Added opening and closing date/time controls to project creation, a seven-day suggestion, draft state and UTC timestamp serialization. Recruitment window states distinguish scheduled, open, closed and expired. Existing projects without dates retain their prior behavior. Home and Explore use the schedule and application submission checks the window in the existing client repository. Server-side enforcement is not established. Leader controls for extending, reopening and manually closing from settings are not fully implemented. |
| 4. Role management | NOT VERIFIED | Existing role editor and builder remain in place. Full add/edit/remove persistence, pending application preservation and role-specific closure were not verified in an integrated session. |
| 5. Members | NOT VERIFIED | Existing invitation and application workflows remain in place. A dedicated new member flow was not added. Acceptance and membership persistence with two accounts remain unverified. |
| 6. Co-leader permissions | BLOCKED | Permission policy, authorization enforcement and security-focused testing were outside the permitted scope of this session. No permission or security-rule changes were made. Meeting creation and ownership-transfer authorization remain unverified. |
| 7. Meeting lifecycle | PARTIALLY COMPLETED | Added scheduled/live/ended/cancelled time evaluation and boundary-driven UI refresh with resume handling. Join actions are checked against the current time. The meeting record is retained. Tests cover boundaries and rescheduling/cancellation state. Live changes while a details screen is open, notification entry points and external meeting URLs were not verified end to end. |
| 8. Tasks | NOT VERIFIED | Existing task widget tests passed in the functional suite. Proof, assignment, permission, duplicate-operation and progress behavior were not verified as a complete integrated workflow. |
| 9. Home | PARTIALLY COMPLETED | Updated project eligibility parsing to account for recruitment windows and closed status. Existing Home loading and selection logic is retained. The cause of the reported unavailable state was not reproduced against a live dataset, and community ordering was not verified on-device. |
| 10. Project images | PARTIALLY COMPLETED | Explore uses the shared project image resolver when reading alternate stored image fields. Existing domain fallback assets are retained. Every presentation surface and offline image failure path has not been visually verified. |
| 11. Previous visual findings | PARTIALLY COMPLETED | Existing Home, Discover, profile, chat and form implementations were retained. Functional widget tests passed, including some RTL and narrow-layout cases. Typing lag and full visual acceptance were not reproduced on a device. No screen recording was included with the accessible attachment. |
| 12. Performance | NOT VERIFIED | No Firestore read counts, timing traces or device profiling measurements were collected. The meeting view schedules refreshes at relevant boundaries, with at most one refresh per minute before a future boundary. |
| 13. Localization and theme | PARTIALLY COMPLETED | Added English and Arabic strings for workspace tabs, schedule controls and role requirements. Existing theme tokens are used. Complete light/dark and RTL/LTR visual review remains outstanding. |
| 14. Verification | PARTIALLY COMPLETED | Functional regression and targeted tests passed as described below. Security-focused tests and production integration verification were not run. |
| 15. Report | COMPLETED | This report records implemented changes and limitations. |

## Architecture and data

Project lifecycle remains separate from recruitment. New projects store optional recruitmentOpensAt and recruitmentDeadline timestamps. No migration was run. Legacy projects without dates retain existing eligibility behavior. Share links extend the existing project route with a roleId query parameter. No new application, messaging or notification pipeline was introduced.

The application window uses inclusive opening and exclusive closing boundaries. Local time is displayed in the picker and timestamps are serialized in UTC. Client-side checks are not evidence of trusted enforcement. No changes were made to production rules, functions, indexes or data.

## Implementation files

The following files were changed or added for this work. The working tree also contains pre-existing modifications, which should be reviewed separately before committing.

- .gitignore (exception for this report)
- lib/features/project_workspace/domain/project_lifecycle.dart
- lib/features/project_workspace/presentation/pages/project_workspace_screen.dart
- lib/features/project_workspace/data/models/workspace_meeting_model.dart
- lib/features/project_workspace/presentation/widgets/meeting_timeline_builder.dart
- lib/features/project_workspace/presentation/screens/meeting_details_screen.dart
- lib/features/project_workspace/presentation/screens/meeting_room_screen.dart
- lib/core/constants/app_links.dart
- lib/core/services/deep_link_service.dart
- lib/core/shared/widgets/project_share_button.dart
- lib/features/project_workspace/presentation/widgets/workspace_shell_header.dart
- lib/features/leader_workspace/presentation/screens/leader_workspace_screen.dart
- lib/core/shared/recruitment_window.dart
- lib/features/create_team/domain/entities/project_entity.dart
- lib/features/create_team/data/models/project_model.dart
- lib/features/create_team/data/datasources/create_team_remote_datasource.dart
- lib/features/create_team/presentation/cubit/create_team_state.dart
- lib/features/create_team/presentation/cubit/create_team_cubit.dart
- lib/features/create_team/presentation/widgets/application_schedule_card.dart
- lib/features/create_team/presentation/views/build_team_review_view.dart
- lib/features/home/data/models/home_project_model.dart
- lib/features/home/domain/entities/home_project_entity.dart
- lib/features/Explore/data/datasources/explore_remote_datasource.dart
- lib/features/Explore/data/models/explore_project_model.dart
- lib/features/Explore/domain/entities/explore_project_entity.dart
- lib/features/Explore/presentation/pages/project_details_screen.dart
- lib/features/Explore/presentation/widgets/project_open_role_card.dart
- assets/translations/en.json and assets/translations/ar.json
- test/core/shared/project_role_link_test.dart
- test/features/project_workspace/project_lifecycle_test.dart
- test/features/project_workspace/meeting_phase_test.dart
- test/features/project_workspace/data/models/workspace_meeting_model_test.dart
- test/features/project_workspace/meeting_room_phase4_test.dart
- test/features/project_workspace/meeting_room_ui_integration_test.dart
- test/features/project_workspace/pending_meeting_creation_test.dart
- docs/releases/project-lifecycle-workspace-overhaul-report.md

## Test evidence

COMPLETED — Targeted command

    flutter test --no-pub --reporter expanded test/features/project_workspace/project_lifecycle_test.dart test/features/project_workspace/meeting_phase_test.dart test/core/shared/project_role_link_test.dart

Result: 9 passed, 0 failed.

COMPLETED — Functional regression

    flutter test --no-pub --reporter expanded --concurrency=4 --timeout 45s <selected test files>

Result: 217 passed, 0 failed, exit 0. Selection excluded workspace_permission_policy_test.dart, product_completion_test.dart and project_link_routing_test.dart because they include security-sensitive checks. This is not a full-suite pass. Widget tests emitted localization warnings for chat.title in the test setup.

COMPLETED — Static analysis

    flutter analyze --no-pub

Result: 391 informational findings, 0 warnings, 0 errors, exit 1. Findings include SDK deprecation notices and existing style issues. No clean-analyzer claim is made.

COMPLETED — Formatting and whitespace

    dart format <modified Dart files>
    git diff --check

Formatting ran on the modified Dart files. Diff check exited 0 with Windows line-ending notices.

BLOCKED — Security Rules tests, permission-focused checks and security-related integration testing were not performed. No production resources were changed.

NOT VERIFIED — Device acceptance

An Android emulator and a physical Android device were listed. The emulator already had com.teamna.app installed. The installed app was left untouched to preserve its data. No two-account local journey or screenshots were captured. Native share behavior, login return, application approval, live updates and visual acceptance require a separate isolated test installation and test accounts. No video was available in the accessible attachment.

## Remaining acceptance work

- Verify the complete creation, share, login, application, review and acceptance journey with two test accounts in an isolated environment.
- Complete leader recruitment controls and verify deadline enforcement on a trusted layer.
- Verify role editing and safe deletion, membership workflows, task proof and status behavior.
- Verify live meeting rescheduling/cancellation and old notification entry points.
- Verify Workspace history, Home selection and image fallback on real data.
- Review all requested screens in Arabic and English, light and dark themes, with screenshots.
- Measure reads and responsiveness before making performance claims.

No Firebase deployment, billing change, release publication, version bump or final APK build was performed.

## Closure follow-up

The follow-up session added recruitment schedule editing validation, role skill editing, meeting detail refresh and recruitment closure on project completion. The [closure report](project-lifecycle-closure-report.md) records verification results and remaining acceptance work.

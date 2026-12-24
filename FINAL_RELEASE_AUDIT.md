# T2MNA — Final Beta Release Audit

**Date:** 22 December 2026  
**Scope:** Full release audit across auth, Firestore rules, notifications, chat, project management, meetings, mobile configs, and tests. **No production deployment was performed.**

## 1. Release Readiness Verdict
**CONDITIONAL GO for Android Beta (`v1.0.0-beta.1`) / NO-GO for Direct Messaging in production until `firestore.rules` is updated and deployed.**

## 2. Findings by Severity

### Critical
1. **Missing Firestore Security Rules for `conversations/{conversationId}`**
   - **Location:** `firestore.rules`
   - **Impact:** Unified Direct Messaging (`conversations/{id}`, `/messages`, `/participants`) will fail with `permission-denied` against production Firestore until participant-scoped rules are added and deployed with owner approval.
   - **Recommended Rule (review & approve before deploying):**
     ```
     match /conversations/{conversationId} {
       allow read, write: if request.auth != null &&
         request.auth.uid in resource.data.participantIds;
       allow create: if request.auth != null &&
         request.auth.uid in request.resource.data.participantIds &&
         request.resource.data.participantIds.size() == 2;
       match /messages/{messageId} {
         allow read, create: if request.auth != null &&
           request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participantIds;
       }
       match /participants/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
     }
     ```

### High
1. **Timestamp-based Notification Outbox `eventId`s remain in 3 files**
   - **Locations:**
     - `lib/features/project_workspace/data/datasources/workspace_management_remote_datasource.dart:380` (`member_role_...`)
     - `lib/features/task_management/data/repositories/task_repository_impl.dart:58,81,103,118,141,194` (`task_*`)
     - `lib/features/notifications/data/services/meeting_push_sender.dart:17` (`meeting_*`)
   - **Status:** `member_removed` was fixed to use a deterministic `joinedAt`-based ID; the remaining event types should be migrated similarly to avoid duplicate notifications on outbox retry.
2. **Account Deletion Cloud Function Undeployed**
   - **Location:** `functions/src/accountDeletionCallable.ts`
   - **Status:** Project `t2mna-f4ab0` is on Spark plan; deployment requires Blaze plan + owner approval.

### Medium
1. **Active Notification Processor**
   - **Confirmed Active:** `NotificationOutboxService` → Cloudflare Worker (`cloudflare-worker/src/index.ts`, `/events/*`) → `users/{recipientUid}/notifications`.
2. **Pre-existing Widget/Commented-out Test Failures (22)**
   - Recorded in `PHASE_2_TEST_RESULTS.md` (3 commented-out meeting room test files, 19 widget expectation/timeout tests in `explore`, `home`, `edit_profile`, `project_workspace`).
3. **iOS Privacy Usage Descriptions**
   - `ios/Runner/Info.plist` should be reviewed for `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription` before any iOS TestFlight/App Store submission. Does not block Android Beta.

### Low
1. **`package:flutter/material.dart` Deprecation Info Notices**
   - Flutter 3.47+ analyzer reports info-level deprecation notices only; 0 errors, 0 warnings in all sprint-modified files.
2. **Support Email Placeholder**
   - `landing/public/config.js` still contains `support@example.com`. Replace with a monitored owner address before public Play launch.

## 3. Verified Passing Checks
- **Firestore Emulator (`profileMemberships.test.mjs`):** **1 passed, 0 failed** (owned, `uid`, legacy `userId`, deduplication, `removed`/`left` exclusion, non-leader role preservation).
- **Flutter Sprint Regression Suite:** **24 passed, 0 failed** (`project_chat/`, `featured_projects_sorting_test.dart`, `notification_system_test.dart`, `people_search_ranker_test.dart`, `connectivity_and_retry_test.dart`, `theme_test.dart`).
- **Android Release Config (`AndroidManifest.xml`):** `POST_NOTIFICATIONS`, `singleTop`, `autoVerify="true"` App Links for `t2mna-f4ab0.web.app` (`/p/`, `/invite`), and `t2mna_high_importance` notification channel verified.
- **GitHub Beta Release (`v1.0.0-beta.1`):** Published and SHA-256 verified (`d1dacb10bb51e4662c4c5161de2f2f10729193a57245ccaad2598a3c3eda3463`).

## 4. Required Manual Testing (Two Real Devices / Accounts)
1. Fresh install `teamna.apk` from `https://t2mna-f4ab0.web.app` on an arm64 device.
2. Sign in with two separate accounts; test Explore, Apply, Invite, Remove Member notification, and Role Deletion.
3. Verify Airplane mode offline banner & reconnection recovery.
4. Verify Arabic RTL + Dark Mode across Home, Explore, Workspace, Notifications, and Chat.
5. Verify Google Sign-In and Meeting Room creation.

## 5. Remaining Deployment Steps (Require Owner Approval)
1. Add and deploy `conversations/{conversationId}` rules to `firestore.rules`.
2. Ensure `collectionGroup('members')` indexes on `uid` and `userId` are deployed if prompted by Firestore.
3. Upgrade to Blaze & deploy `accountDeletionCallable` (when ready for Google Play).
4. Replace `support@example.com` in `landing/public/config.js` and redeploy Hosting.

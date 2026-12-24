# Final product test report — Beta 5

## Executed

| Command | Result |
| --- | --- |
| flutter test --no-pub --reporter expanded --concurrency=4 --timeout 45s | Exit 0, 204 passed, 0 failed. Log: build/final-beta5-tests.log |
| dart format on modified Dart files | Completed |
| flutter analyze --no-pub | Exit 1, 382 informational findings, 0 warnings, 0 errors. Log: build/final-beta5-analyze.log |
| powershell -ExecutionPolicy Bypass -File tools/build-local-beta.ps1 | Exit 0. Log: build/final-beta5-build.log |
| git diff --check | Exit 0, line-ending notices reported |

The full suite included new membership display, link parsing and outbox scheduling tests. Existing localization warnings appeared for chat.title, network.offline_banner and network.reconnected_banner. Two minor lint cleanups followed the test run. The APK build succeeded after these cleanups.

## Firebase and device verification

No emulator security tests or live Firebase integration tests were executed. Permission and ownership work is blocked as described in the completion report. Manual device testing remains necessary. No production deployment was performed.

## Android artifacts

The build used split-per-ABI release mode. AAPT inspection confirmed com.teamna.app and version name 1.0.0-beta.5. The three nonempty APKs and SHA256SUMS.txt are in dist/product-beta5-20261222-215946-0da841ba/. Build metadata and release notes are alongside them. The release build used the existing local signing configuration. No signing credentials were changed.

## Earlier beta 4 record

# Final product test report

## Flutter regression

`flutter test --no-pub --reporter expanded --concurrency=4 --timeout 45s`

Exit 0. 197 passed, 0 failed. Final log is build/final-product-tests-delivery.log. Existing widget tests emitted localization warnings for chat.title. The suite includes Home sorting, profile membership UI, direct conversation helpers, search ranking, notification behavior and task identity tests.

`flutter test --no-pub test/core/product/product_completion_test.dart --reporter expanded`

Exit 0. 5 passed, 0 failed. Covers project image parsing and selection, share URL and routing, avatar preview and clipboard interaction. These tests are also included in the full suite.

## Analysis

`flutter analyze --no-pub`

Exit 1. 383 informational findings, 0 warnings, 0 errors. The largest group is 323 deprecated_member_use findings, predominantly Flutter material imports under the installed SDK. Other categories include control-flow braces, initializing formals and null-aware elements. Final log is build/final-product-analyze-delivery.log. The preceding report recorded 379 infos. The repository is not analyzer-clean.

## Android

`flutter build apk --release --split-per-abi --no-pub`

First attempt failed at Java compilation because the generated registrant referenced the development-only integration_test plugin. After temporarily removing that generated registration, the final build exited 0 and produced all three APKs. The generated file was restored afterward. Final log is build/final-product-android-build-final.log.

Each artifact was checked for nonzero size, hashed using SHA-256, and inspected with Android build-tools 36.1.0 aapt dump badging. All report com.teamna.app and 1.0.0-beta.4. No device install was performed.

## Firebase and other integration

Firebase Emulator tests were not executed. Access-control tests and permission enforcement were outside the work performed. No production services were accessed for validation. The full Flutter suite does not establish live persistence, external delivery, native share behavior or platform link verification. Dedicated ownership transfer and meeting delegation tests were not added.

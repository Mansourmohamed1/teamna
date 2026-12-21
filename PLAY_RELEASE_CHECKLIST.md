# Teamna Google Play release checklist

## Latest local verification (21 December 2026)

- Firebase project `t2mna-f4ab0` and Android client `com.teamna.app` are present in the local `google-services.json`; Android `FirebaseOptions` matches the same project/App ID.
- `flutter clean`, `flutter pub get`, `flutter build apk --release`, and `flutter build appbundle --release` completed successfully. APK: 92,414,386 bytes (about 88.1 MiB). AAB: 90,175,317 bytes (about 86.0 MiB). The APK installed/launched on Android 13 emulator `emulator-5554`; App Links verification for `t2mna-f4ab0.web.app` passed and `/p/test123` was delivered to the app. Authenticated sign-in/Explore were not tested.
- The upload certificate SHA-256 was verified with `keytool` and matches the second fingerprint already in `landing/public/.well-known/assetlinks.json`. The first (debug) fingerprint remains present. Add the Play App Signing certificate SHA-256 after Play Console setup.
- Test run: 139 passed, 31 failed. No failure implicated the package/Firebase configuration; failures are in widget expectation/state/layout tests or test files lacking `main()`. Clean baseline provenance is unavailable; see `PROJECT_STATUS.md` for the count and classification.
- Local browser checks covered English/Arabic, light/dark, 360/768/1280 px home layouts, `/p/test123`, `/invite`, `/privacy`, and `/delete-account`; no overflow was observed. Screenshots were absent from `landing/public/img/screens-src/`, so the app gallery remains placeholders. Mobile Lighthouse: Performance 87, Accessibility 100, Best Practices 100, SEO 100. Desktop scores were 100 in all four categories.
- Hosting was deployed with approval. Live `/`, `/p/test123`, `/invite`, `/privacy`, and `/delete-account` returned 200; `assetlinks.json` returned `application/json` with both fingerprints. `landing/public/config.js` still has an empty `apkUrl`. `gh` was not found on PATH; install GitHub CLI and run `gh auth login` before publishing the APK release.

## Store listing draft

**App name:** Teamna — Find Your Team

**Short description (EN, 43/80 characters):** Find teammates and build real projects together.

**الوصف المختصر (AR، أقل من 80 حرفًا):** كوّن فريقك واعملوا معًا على مشاريع حقيقية.

**Full description (EN):**

Find your people. Build real teams.

Teamna helps students and early-career builders find teammates and turn ideas into real projects. Explore projects, discover people by their skills, and collaborate from the first idea to a finished result.

• Explore projects and the roles teams need.
• Create a project and invite collaborators.
• Apply to join a team and follow your application.
• Organize team work with tasks and shared project spaces.
• Keep up with project activity and invitations.
• Use Teamna in English or Arabic.

Designed for students from DEPI, NTI, ITI and universities, and for anyone who wants hands-on experience building with a team.

**الوصف الكامل (AR):**

اعثر على الأشخاص المناسبين وابنِ فريقًا حقيقيًا.

يساعدك Teamna على تكوين فريق وتحويل الأفكار إلى مشاريع حقيقية. استكشف المشاريع، وابحث عن أشخاص حسب مهاراتهم، وتعاون مع فريقك من أول فكرة حتى إنجاز العمل.

• استكشف المشاريع والأدوار التي تحتاجها الفرق.
• أنشئ مشروعًا وادعُ المتعاونين.
• قدّم للانضمام إلى فريق وتابع حالة طلبك.
• نظّم العمل باستخدام المهام ومساحات المشروع المشتركة.
• تابع تحديثات المشروع والدعوات.
• استخدم Teamna بالعربية أو الإنجليزية.

مناسب لطلاب DEPI وNTI وITI والجامعات ولكل من يريد اكتساب خبرة عملية من خلال بناء المشاريع مع فريق.

## Graphics and screenshots

- App icon: provide a 512×512 PNG in Play Console (the landing logo is available at `landing/public/img/logo.png`; confirm it meets Play’s icon treatment requirements before upload).
- Feature graphic: `landing/public/img/play-feature-graphic.png`, 1024×500. Generated in the Teamna brand palette; review text legibility in Play Console before upload.
- Phone screenshots: upload at least two genuine current app screenshots (recommended 9:16 portrait, minimum 320 px and maximum 3840 px). Current landing gallery assets are placeholders, so capture approved demo data after setting up a fake account and replace them before listing submission.
- Avoid showing personal data, debug overlays, or emulator status/navigation bars.

## App content and policy forms

- **Category:** Social (review against the actual primary use in Play Console); alternatively Productivity if the shipped app is positioned mainly around team project management.
- **Content rating:** answer the IARC questionnaire from actual app behavior. Expected audience is general student collaboration; do not select ratings before reviewing user-generated content, chat/contact features, and moderation/reporting controls.
- **Target audience:** likely 18+ unless the owner intends to market to minors. Confirm age targeting and complete Families requirements if anyone under 18 is included.
- **Ads:** no ad SDK was found in `pubspec.yaml`; confirm the final dependency tree before declaring “No”.
- **Data safety:** derive answers from code and SDK behavior. Firebase Auth uses account identifiers/email and Google sign-in may provide profile fields; Firestore stores user profile and project/team activity; Storage is used for uploaded media/files; FCM uses device registration tokens and notification payloads. Confirm retention, sharing, collection optionality, deletion, and encryption answers with Firebase/Google SDK disclosures before submitting. Analytics and Crashlytics dependencies were not found in `pubspec.yaml`.
- **Privacy policy URL:** `https://t2mna-f4ab0.web.app/privacy` (available after Hosting deploy; policy currently has TODOs).
- **Account deletion URL:** `https://t2mna-f4ab0.web.app/delete-account` (available after Hosting deploy; app-side deletion is not implemented yet).

## Release requirements and owner actions

- Android package is set to `com.teamna.app`; register this package as an Android app under Firebase project `t2mna-f4ab0`, add debug and upload-certificate SHA fingerprints, download the matching `google-services.json`, and run `flutterfire configure` for the project/platforms in use.
- Save the local upload keystore and `android/key.properties` in a secure backup. Never commit either file. Configure Play App Signing and later add its SHA-256 fingerprint to Digital Asset Links.
- Firebase configuration is in place and both release artifacts build. Install the APK on a real device and verify sign-in, Explore, the `/p/<id>` Android App Link and in-app behavior before publishing.
- Check the live Play Console target API requirement on submission day. Current Google policy states that from **31 August 2026**, new apps and updates must target Android 16 / API 36 (with stated exceptions/extensions); this project uses Flutter’s `flutter.targetSdkVersion`, so record the resolved value from the final build.
- Google Play’s current closed-test gate applies to personal developer accounts created after 13 November 2023: at least 12 opted-in testers for 14 continuous days before applying for production access. Confirm account type and current Console checklist.
- Complete store listing, app access instructions, content rating, target audience, Data safety, privacy, deletion, and testing declarations in Play Console.
- Run a closed test using a release-signed build and verify sign-in, explore, `/p/<id>` App Link, notifications, account deletion readiness, and accessibility on supported devices.

## Not ready to submit

1. Deploy and end-to-end test the local account deletion implementation after confirming Blaze billing and approving deployment; resolve Cloudinary media deletion/retention.
2. Replace privacy-policy TODOs and `support@example.com` with owner-approved contact details and verified retention/sharing practices.
3. Review repository treatment of the tracked `android/app/google-services.json`; it contains Firebase client configuration and was not staged in this follow-up.
4. Capture real screenshots using safe demo accounts and finish visual/browser/Lighthouse checks.
5. Triage the 31 failing Flutter tests and complete release-device verification.
6. Deploy Hosting only after owner approval, then verify routes, content type, downloads, and App Links fingerprints.


## Account deletion follow-up (21 December 2026)

- A callable v2 backend and authenticated in-app deletion flow are now present in local source. This is **not live or end-to-end verified**. Firebase Functions deployment requires switching this Firebase project from Spark to Blaze and separate owner approval; no deployment was run.
- Shared owned projects require a transfer to an active member or explicit project deletion; projects without other active members are deleted. Other retained authored content is anonymized as “Deleted user”. Firebase Storage user and verification prefixes are deleted. Current unsigned Cloudinary uploads cannot be securely deleted by the backend and may remain; do not claim complete media erasure until this is addressed.
- Function unit tests passed (14); Firestore rules emulator tests passed (8). These do not substitute for a deployed two-account test. Full Flutter suite’s last recorded result is 139 passing/31 failing, with no clean historical baseline to prove those failures pre-existing. Full analyzer completed with 355 informational findings and zero errors/warnings; changed deletion Dart files have one informational SDK deprecation and no errors/warnings.
- `support@example.com` remains a placeholder in `landing/public/config.js`, privacy/deletion pages, and this checklist. Owner must provide a monitored address before public release.

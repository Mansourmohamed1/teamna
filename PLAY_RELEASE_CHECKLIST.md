# Teamna Google Play release checklist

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
- Current release APK and AAB builds are blocked until Firebase has a `com.teamna.app` client. Rebuild and install-test the release APK after replacing the local Firebase config.
- Check the live Play Console target API requirement on submission day. Current Google policy states that from **31 August 2026**, new apps and updates must target Android 16 / API 36 (with stated exceptions/extensions); this project uses Flutter’s `flutter.targetSdkVersion`, so record the resolved value from the final build.
- Google Play’s current closed-test gate applies to personal developer accounts created after 13 November 2023: at least 12 opted-in testers for 14 continuous days before applying for production access. Confirm account type and current Console checklist.
- Complete store listing, app access instructions, content rating, target audience, Data safety, privacy, deletion, and testing declarations in Play Console.
- Run a closed test using a release-signed build and verify sign-in, explore, `/p/<id>` App Link, notifications, account deletion readiness, and accessibility on supported devices.

## Not ready to submit

1. Implement an authenticated in-app account deletion flow with Auth reauthentication and complete Firestore/Storage cleanup; verify its linked web instructions.
2. Replace privacy-policy TODOs and `support@example.com` in `landing/public/config.js` with owner-approved contact details and verified retention/sharing practices.
3. Register the Android app in Firebase and regenerate/download local Android config.
4. Capture real screenshots using safe demo accounts and finish visual/browser/Lighthouse checks.
5. Resolve the failing Flutter tests and complete release build/device verification.
6. Deploy Hosting only after owner approval, then verify routes, content type, downloads, and App Links fingerprints.


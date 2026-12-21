# Teamna Android release steps

The Android application ID is `com.teamna.app`. Build and test from the repository root.

1. Confirm `android/app/google-services.json` contains the Firebase Android client registered for `com.teamna.app` and project `t2mna-f4ab0`.
2. Keep `android/app/teamna-upload.jks` and `android/key.properties` backed up securely. Both are ignored by Git; never commit either or share their passwords.
3. Run `flutter analyze` and `flutter test` and resolve or document failures.
4. Build a universal fallback and ABI-specific APKs:

   ```powershell
   flutter build apk --release
   flutter build apk --release --split-per-abi
   flutter build appbundle --release
   ```

   The ABI APKs are in `build/app/outputs/flutter-apk/`. The universal APK is `app-release.apk`; the current arm64 build is `app-arm64-v8a-release.apk`. Prefer arm64 as the public `teamna.apk` for modern Android phones and optionally publish the universal build as `teamna-universal.apk` for compatibility. Keep both artifacts available until real-device coverage confirms the split APK works on the target devices. Current measured sizes (21 December 2026): universal 92,414,386 bytes; arm64 43,451,768 bytes; armeabi-v7a 42,022,004 bytes; x86_64 44,949,324 bytes. Recheck sizes after each release build.
5. Install the release APK on a real device and verify sign-in, Explore, project application, push behavior, and an HTTPS project link.
6. Keep the debug and upload certificate SHA-256 fingerprints in `landing/public/.well-known/assetlinks.json`. After Play App Signing is enabled, add its app-signing certificate fingerprint too.
7. After owner approval, publish the arm64 APK as `teamna.apk` and optionally the universal APK as `teamna-universal.apk` on GitHub Releases:

   ```powershell
   gh release create v1.0.0 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk#teamna.apk build/app/outputs/flutter-apk/app-release.apk#teamna-universal.apk --title "Teamna v1.0.0" --generate-notes
   ```

8. Set `apkUrl` in `landing/public/config.js` to `https://github.com/Mansourmohamed1/teamna/releases/latest/download/teamna.apk`, and verify the public download and displayed file size.

The repository is public as last checked on 21 December 2026. GitHub CLI is not available on the current environment PATH; install it and run `gh auth login` before publishing. Do not create the release until the owner approves and release APK testing is complete.

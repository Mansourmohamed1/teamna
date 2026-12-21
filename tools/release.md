# Teamna Android release steps

The Android application ID is `com.teamna.app`. Build and test from the repository root.

1. Confirm `android/app/google-services.json` contains the Firebase Android client registered for `com.teamna.app`.
2. Keep `android/app/teamna-upload.jks` and `android/key.properties` backed up securely. Both are ignored by Git; never commit them.
3. Run `flutter analyze` and `flutter test`.
4. Build artifacts:

   ```powershell
   flutter build apk --release
   flutter build appbundle --release
   ```

5. Install `build/app/outputs/flutter-apk/app-release.apk` and verify sign-in, Explore, and an HTTPS project link.
6. Update `landing/public/.well-known/assetlinks.json` with the upload certificate SHA-256. When Play App Signing is enabled, add the Play app-signing certificate fingerprint too.
7. Create a version tag and publish the APK as `teamna.apk` on GitHub Releases:

   ```powershell
   gh release create v1.0.0 build/app/outputs/flutter-apk/app-release.apk#teamna.apk --title "Teamna v1.0.0" --generate-notes
   ```

8. Set `apkUrl` in `landing/public/config.js` to `https://github.com/Mansourmohamed1/teamna/releases/latest/download/teamna.apk`, then verify the public download.

The repository is public as checked on 2026-12-21. GitHub CLI (`gh`) is not installed in the current environment. Install it and run `gh auth login` before publishing. Do not publish until the release APK has been built and tested.

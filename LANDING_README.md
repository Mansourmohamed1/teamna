# Landing page + App Links (Firebase Hosting, free)

Link host (default site of your Firebase project): https://t2mna-f4ab0.web.app

## Layout
- landing/public/index.html   -> the page (EN/AR), handles /p/<id> and /invite
- landing/public/config.js    -> package name + download buttons (edit this)
- landing/public/.well-known/assetlinks.json -> Android verification (fill 2 values)
- firebase.json               -> now has a "hosting" block (public = landing/public)
- android/app/src/main/AndroidManifest.xml -> intent-filter for /p/ and /invite
- lib/core/constants/app_links.dart -> all link building/parsing in one place
- tools/set_host.py           -> change the host everywhere later (custom domain)

## Steps (PowerShell)
1. Get your package name: android/app/build.gradle(.kts) -> applicationId
   NOTE: Google Play rejects ids starting with com.example. Decide the final id
   BEFORE you publish links, because assetlinks.json is tied to it.
2. Get the SHA-256 of the key that signs the APK people install:
      cd android
      .\gradlew signingReport
   Copy "SHA-256" of the variant you use (debug for now, release later).
   You can list several fingerprints in assetlinks.json (debug + release + Play).
3. Fill REPLACE_* in landing/public/.well-known/assetlinks.json and
   androidPackage in landing/public/config.js.
4. Deploy:
      npm i -g firebase-tools   (once)
      firebase login
      firebase deploy --only hosting
5. Check: open https://t2mna-f4ab0.web.app/.well-known/assetlinks.json in a browser.
6. Install the app AFTER step 4 (Android verifies at install time), then:
      adb shell pm get-app-links <your.package>      # should say: verified
   If not verified:  adb shell pm verify-app-links --re-verify <your.package>
7. Test:
      adb shell am start -a android.intent.action.VIEW -d "https://t2mna-f4ab0.web.app/p/test123"
   Then send the link to yourself on WhatsApp and tap it.

## Optional: nicer free name (teamna.web.app)
      firebase hosting:sites:create teamna
   add  "site": "teamna"  inside "hosting" in firebase.json, then
      python tools/set_host.py teamna.web.app
   Do it BEFORE sharing links with anyone.

## Download button
- config.js playUrl (Play listing / closed-test opt-in link) wins over apkUrl.
- Do not host the APK on Firebase Hosting (free plan: ~360 MB/day transfer).
  Use GitHub Releases or similar for apkUrl.


## Download button and GitHub Releases

The landing page links itself to the latest GitHub Release of `config.js -> githubRepo`.

1. Create a release (tag like `v1.1.0`) in the repository and upload the APK named exactly `teamna.apk`
   (extra files such as `teamna-universal.apk` are fine; `teamna.apk` is preferred, then any `arm64` APK, then `universal`).
2. Open the landing page: the button shows "Download APK - v1.1.0 - NN MB" by itself. No Hosting redeploy is needed for new versions.
3. No release yet (HTTP 404 from GitHub) -> the button stays "soon". GitHub API unreachable or rate-limited -> it falls back to
   `https://github.com/<repo>/releases/latest/download/teamna.apk`.
4. The repository must be PUBLIC (or use a separate public releases-only repo), otherwise visitors cannot download the asset.
5. When the app is on Google Play, set `playUrl` in `config.js` and redeploy Hosting; both buttons will show.

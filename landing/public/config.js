// Teamna landing-page settings. Edit this file only; index.html reads it.
// After editing, redeploy with:  firebase deploy --only hosting
window.TEAMNA_CONFIG = {
  appName: 'Teamna',

  // Must match `applicationId` in android/app/build.gradle(.kts).
  androidPackage: 'com.example.t2mna',

  // Google Play listing (leave '' until the app is published).
  playUrl: '',

  // Direct APK link until Play is ready. Upload the APK to GitHub Releases
  // and use a link that never changes between versions, e.g.:
  // 'https://github.com/<user>/<repo>/releases/latest/download/teamna.apk'
  // Do NOT host the APK on Firebase Hosting (free plan: ~360 MB/day transfer).
  apkUrl: '',

  iosUrl: '',
  accountDeletionEmail: 'support@example.com' // Replace with a monitored address before publishing.
};


// Teamna landing-page settings. Edit this file only; index.html reads it.
// After editing, redeploy with:  firebase deploy --only hosting
window.TEAMNA_CONFIG = {
  appName: 'Teamna',

  // Must match `applicationId` in android/app/build.gradle(.kts).
  androidPackage: 'com.teamna.app',

  // Google Play listing (leave '' until the app is published).
  playUrl: '',

  // Download channel: 'beta' | 'stable' | 'play'
  downloadChannel: 'beta',

  // Friends-beta release configuration (takes priority over /releases/latest).
  betaVersion: 'v1.0.0-beta.1',
  betaApkUrl: 'https://github.com/Mansourmohamed1/teamna/releases/download/v1.0.0-beta.1/teamna.apk',
  betaReleaseNotes: 'Friends beta release for Android testing.',

  // Direct stable APK link fallback.
  // Do NOT host the APK on Firebase Hosting (free plan: ~360 MB/day transfer).
  apkUrl: '',

  // GitHub repository that holds the Releases (owner/name). When set, the
  // Download button automatically points to the APK of the LATEST published
  // release (name it teamna.apk) and shows its version and size. No Hosting
  // redeploy is needed for new versions. Leave '' to use apkUrl only.
  githubRepo: 'Mansourmohamed1/teamna',

  iosUrl: '',
  accountDeletionEmail: '' // Set a monitored owner address before publishing.
};


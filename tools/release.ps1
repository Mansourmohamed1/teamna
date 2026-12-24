# Builds local Android beta artifacts only. No publishing commands are supported.
param(
  [switch]$Universal,
  [switch]$DryRun,
  [switch]$AllowDirty
)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter is required.' }
if (-not $AllowDirty) {
  $dirty = git status --porcelain --untracked-files=no
  if ($LASTEXITCODE -ne 0) { throw 'Could not read Git status.' }
  if ($dirty) { throw 'Working tree has changes. Use -AllowDirty to build them locally.' }
}
$version = Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)\+([0-9]+)\s*$' | Select-Object -First 1
if (-not $version) { throw 'Expected a version in pubspec.yaml including a build number.' }
$versionName = $version.Matches[0].Groups[1].Value
$buildNumber = $version.Matches[0].Groups[2].Value
$tag = "v$versionName"
if ($tag -ne 'v1.0.0-beta.2' -or $buildNumber -ne '2') { throw "Unexpected release metadata: $tag+$buildNumber" }
if ($DryRun) {
  Write-Host "Local build planned for $tag ($buildNumber), package com.teamna.app."
  return
}
Write-Host "Building $tag ($buildNumber) locally"
flutter build apk --release --split-per-abi
if ($LASTEXITCODE -ne 0) { throw 'Split APK build failed.' }
$out = 'build/app/outputs/flutter-apk'
$dist = Join-Path 'dist' ("beta.2-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + "-" + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $dist | Out-Null
foreach ($abi in @('arm64-v8a', 'armeabi-v7a', 'x86_64')) {
  $source = Join-Path $out "app-$abi-release.apk"
  if (-not (Test-Path $source)) { throw "Missing $source" }
  $name = switch ($abi) {
    'arm64-v8a' { 'teamna.apk' }
    'armeabi-v7a' { 'teamna-armv7.apk' }
    'x86_64' { 'teamna-x86_64.apk' }
  }
  Copy-Item $source (Join-Path $dist $name)
}
if ($Universal) {
  flutter build apk --release
  if ($LASTEXITCODE -ne 0) { throw 'Universal APK build failed.' }
  Copy-Item (Join-Path $out 'app-release.apk') (Join-Path $dist 'teamna-universal.apk')
}

# ---- verify signing certificate against assetlinks.json ------------------
Step 'Verifying the APK signing certificate matches assetlinks.json'
$assetFile = 'landing\public\.well-known\assetlinks.json'
$keytool = Get-Command keytool -ErrorAction SilentlyContinue
if ($keytool -and (Test-Path $assetFile)) {
  $allowed = @()
  foreach ($entry in (Get-Content $assetFile -Raw | ConvertFrom-Json)) {
    foreach ($fp in $entry.target.sha256_cert_fingerprints) { $allowed += $fp.ToUpper() }
  }
  $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  $cert = & keytool -printcert -jarfile (Join-Path $dist 'teamna.apk') 2>&1 | Select-String 'SHA256:' | Select-Object -First 1
  $ErrorActionPreference = $old
  if (-not $cert) { Fail 'Could not read the signing certificate from the APK' }
  $sha = ($cert.ToString() -replace '.*SHA256:\s*', '').Trim().ToUpper()
  Write-Host "APK certificate SHA-256: $sha"
  if ($allowed -notcontains $sha) {
    Fail "This APK is signed with a certificate that is NOT in assetlinks.json. App Links would not verify. Add the fingerprint to landing\public\.well-known\assetlinks.json and deploy Hosting first."
  }
  Write-Host 'Certificate is listed in assetlinks.json.' -ForegroundColor Green
} else {
  Write-Host 'keytool or assetlinks.json not found: skipped the certificate check (verify it manually).' -ForegroundColor Yellow
}


$lines = @()
foreach ($file in Get-ChildItem $dist -Filter *.apk) {
  $hash = (Get-FileHash $file.FullName -Algorithm SHA256).Hash.ToLower()
  $lines += "$($file.Name)  $hash"
}
$lines | Set-Content (Join-Path $dist 'SHA256SUMS.txt') -Encoding UTF8
@("Release: $tag", "Build: $buildNumber", "Package: com.teamna.app") |
  Set-Content (Join-Path $dist 'release-metadata.txt') -Encoding UTF8
Write-Host "Local artifacts: $dist"
$lines | ForEach-Object { Write-Host $_ }

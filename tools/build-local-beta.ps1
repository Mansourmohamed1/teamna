# Local Android validation only. Requires an already configured Flutter environment.
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
$registrant = 'android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java'
$original = $null
try {
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Dependency resolution failed.' }
    if (Test-Path -LiteralPath $registrant) {
        $original = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $registrant))
        # Some Flutter SDK versions register the development-only integration_test
        # plugin in the release registrant without including its Android library.
        $pattern = '(?m)^    try \{\r?\n      flutterEngine\.getPlugins\(\)\.add\(new dev\.flutter\.plugins\.integration_test\.IntegrationTestPlugin\(\)\);\r?\n    \} catch \(Exception e\) \{\r?\n      Log\.e\(TAG, "Error registering plugin integration_test,[^\r\n]+\r?\n    \}\r?\n'
        $patched = [regex]::Replace($original, $pattern, '')
        if ($patched -ne $original) {
            [System.IO.File]::WriteAllText((Resolve-Path -LiteralPath $registrant), $patched, [System.Text.UTF8Encoding]::new($false))
        }
    }
    flutter build apk --release --split-per-abi --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'Android split APK build failed.' }
} finally {
    if ($null -ne $original) {
        [System.IO.File]::WriteAllText((Resolve-Path -LiteralPath $registrant), $original, [System.Text.UTF8Encoding]::new($false))
    }
    Pop-Location
}

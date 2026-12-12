param(
    [Parameter(Mandatory = $true)][string]$ApiUrl,
    [string]$Flutter = 'flutter',
    [switch]$Release
)
$ErrorActionPreference = 'Stop'
$endpoint = $null
if (-not [Uri]::TryCreate($ApiUrl, [UriKind]::Absolute, [ref]$endpoint) -or $endpoint.Scheme -notin @('http','https')) {
    throw 'ApiUrl must be a complete HTTP(S) API endpoint.'
}
if ($Release -and ($endpoint.Scheme -ne 'https' -or $endpoint.IsLoopback)) {
    throw 'Release APKs require an online HTTPS API URL.'
}
if ($Release -and -not (Test-Path -LiteralPath "$PSScriptRoot/../android/key.properties")) {
    throw 'Configure android/key.properties and keep the same private signing key for app updates.'
}
# Android builds do not need desktop symlinks. Scope these flags to this command.
$previousWindowsFlag = $env:FLUTTER_WINDOWS
$previousLinuxFlag = $env:FLUTTER_LINUX
$env:FLUTTER_WINDOWS = 'false'
$env:FLUTTER_LINUX = 'false'
Push-Location "$PSScriptRoot/.."
try {
    & $Flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Dependency/plugin generation failed. Do not build with --no-pub until pub get succeeds.' }
    if (-not (Test-Path -LiteralPath 'android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java')) {
        throw 'Android plugin registration is missing. Run flutter pub get successfully before building.'
    }
    $mode = if ($Release) { '--release' } else { '--debug' }
    & $Flutter build apk $mode "--dart-define=API_URL=$ApiUrl"
    if ($LASTEXITCODE -ne 0) { throw 'APK build failed. Check the build output.' }
} finally {
    Pop-Location
    $env:FLUTTER_WINDOWS = $previousWindowsFlag
    $env:FLUTTER_LINUX = $previousLinuxFlag
}

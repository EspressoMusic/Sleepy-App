# Build debug APK and install on first connected Android device (ASCII path workaround for Windows).
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root

flutter build apk --debug
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$destDir = Join-Path $env:USERPROFILE "sleepy_install"
New-Item -ItemType Directory -Force -Path $destDir | Out-Null
$apk = Join-Path $root "build\app\outputs\flutter-apk\app-debug.apk"
$destApk = Join-Path $destDir "app-debug.apk"
Copy-Item -LiteralPath $apk -Destination $destApk -Force

$adb = Join-Path $env:LOCALAPPDATA "Android\sdk\platform-tools\adb.exe"
if (-not (Test-Path -LiteralPath $adb)) {
    Write-Warning "adb not found at $adb"
    exit 1
}

$serial = $null
foreach ($line in (& $adb devices 2>&1)) {
    $m = [regex]::Match($line, '^(\S+)\s+device\s*$')
    if ($m.Success) {
        $serial = $m.Groups[1].Value
        break
    }
}
if (-not $serial) {
    Write-Warning "No Android device in adb devices"
    exit 1
}

& $adb -s $serial install -r $destApk
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "Installed on $serial"

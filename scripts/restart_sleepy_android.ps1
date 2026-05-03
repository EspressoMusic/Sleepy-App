# Restarts Sleepy on a connected Android device (ANDROID_SERIAL if set and online, else first device).
$ErrorActionPreference = "Continue"
$package = "com.shilohdhd.sleepy"
$adb = Join-Path $env:LOCALAPPDATA "Android\sdk\platform-tools\adb.exe"
if (-not (Test-Path -LiteralPath $adb)) {
    Write-Warning "adb not found at $adb — skip restart."
    exit 0
}

$lines = @(& $adb devices 2>&1)
$serials = New-Object System.Collections.Generic.List[string]
foreach ($line in $lines) {
    $m = [regex]::Match($line, '^(\S+)\s+device\s*$')
    if ($m.Success) {
        [void]$serials.Add($m.Groups[1].Value)
    }
}

$preferred = if ($env:ANDROID_SERIAL) { $env:ANDROID_SERIAL.Trim() } else { "" }
$serial = $null
if ($preferred -and $serials -contains $preferred) {
    $serial = $preferred
} elseif ($serials.Count -gt 0) {
    $serial = $serials[0]
}

if ([string]::IsNullOrWhiteSpace($serial)) {
    Write-Warning "No Android device in 'adb devices' — skip restart."
    exit 0
}

& $adb -s $serial shell am force-stop $package 2>&1 | Out-Null
Start-Sleep -Milliseconds 350
& $adb -s $serial shell monkey -p $package -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Write-Output ("Sleepy restarted on " + $serial)

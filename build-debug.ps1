param(
    [switch]$Install,
    [switch]$Fresh,
    [string]$Serial = ''
)

$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $projectDir

# -Fresh means: uninstall the old app from the chosen device, then install.
if ($Fresh -and -not $Install) { $Install = $true }

Write-Host '=== Hide Android build ===' -ForegroundColor Cyan
Write-Host "Project: $projectDir"

if (-not (Test-Path (Join-Path $projectDir 'gradlew.bat'))) {
    throw "gradlew.bat not found. Run this script from inside the app 2 project folder."
}

# Android SDK path
$sdk = $env:ANDROID_HOME
if (-not $sdk) { $sdk = $env:ANDROID_SDK_ROOT }
if (-not $sdk) { $sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
if (-not (Test-Path $sdk)) {
    throw "Android SDK not found. Open the project once in Android Studio or set ANDROID_HOME. Tried: $sdk"
}
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
Write-Host "Android SDK: $sdk"

# gradle.properties pins JDK 21 for Gradle; keep the shell JAVA_HOME consistent if available.
$properties = Get-Content (Join-Path $projectDir 'gradle.properties') -Raw
if ($properties -match '(?m)^\s*org\.gradle\.java\.home\s*=\s*(.+?)\s*$') {
    $pinnedJdk = $Matches[1].Replace('/', '\')
    if (Test-Path (Join-Path $pinnedJdk 'bin\java.exe')) {
        $env:JAVA_HOME = $pinnedJdk
        Write-Host "Gradle JDK: $pinnedJdk"
    } else {
        Write-Warning "Pinned JDK not found at $pinnedJdk. Update org.gradle.java.home in gradle.properties."
    }
}

Write-Host ''
Write-Host 'Running assembleDebug...' -ForegroundColor Yellow
& .\gradlew.bat assembleDebug --no-daemon --console=plain
if ($LASTEXITCODE -ne 0) {
    throw "Build failed (Gradle exit code $LASTEXITCODE). See the error above."
}

$builtApk = Join-Path $projectDir 'app\build\outputs\apk\debug\app-debug.apk'
if (-not (Test-Path $builtApk)) {
    throw "Build finished but APK was not found: $builtApk"
}

$outApk = Join-Path $projectDir 'Hide-debug.apk'
Copy-Item $builtApk $outApk -Force
Write-Host ''
Write-Host 'BUILD SUCCESSFUL' -ForegroundColor Green
Write-Host "APK: $outApk" -ForegroundColor Green

if ($Install) {
    $adb = Join-Path $sdk 'platform-tools\adb.exe'
    if (-not (Test-Path $adb)) {
        throw "adb not found at $adb. Install Android SDK Platform-Tools."
    }

    Write-Host ''
    Write-Host 'Checking connected Android devices...' -ForegroundColor Yellow
    $deviceRows = @()
    $deviceLines = & $adb devices 2>&1
    foreach ($line in $deviceLines) {
        if ($line -match '^(\S+)\s+(device|unauthorized|offline|recovery|sideload)$') {
            $deviceRows += [pscustomobject]@{ Serial = $Matches[1]; State = $Matches[2] }
        }
    }

    if ($Serial) {
        $target = $deviceRows | Where-Object { $_.Serial -eq $Serial } | Select-Object -First 1
        if (-not $target) {
            $seen = if ($deviceRows.Count -gt 0) { ($deviceRows | ForEach-Object { $_.Serial }) -join ', ' } else { 'none' }
            throw "Device '$Serial' was not found. Connected devices: $seen"
        }
        if ($target.State -ne 'device') {
            throw "Device '$Serial' is '$($target.State)'. Unlock the phone and accept the USB debugging prompt, then retry."
        }
    } else {
        $online = @($deviceRows | Where-Object { $_.State -eq 'device' })
        if ($online.Count -eq 0) {
            if ($deviceRows.Count -gt 0) {
                $bad = ($deviceRows | ForEach-Object { "$($_.Serial) ($($_.State))" }) -join ', '
                throw "Device found but not ready: $bad. Unlock the phone and accept the 'Allow USB debugging' prompt, then retry."
            }
            throw 'No Android phone or emulator found. Connect the phone with USB debugging on, check it appears in "adb devices -l", then retry.'
        }
        if ($online.Count -gt 1) {
            $list = ($online | ForEach-Object { "  - $($_.Serial)" }) -join "`n"
            throw "Multiple devices are connected. Pick the right one with -Serial:`n$list`nExample: .\build-debug.ps1 -Install -Serial $($online[0].Serial)"
        }
        $Serial = $online[0].Serial
    }

    Write-Host "Target device: $Serial"

    if ($Fresh) {
        Write-Host 'Uninstalling the old com.sectorzero.app from the device (local app data will be removed)...' -ForegroundColor Yellow
        & $adb -s $Serial uninstall com.sectorzero.app 2>&1 | ForEach-Object { Write-Host "  $_" }
    }

    Write-Host 'Installing APK...' -ForegroundColor Yellow
    $installOutput = & $adb -s $Serial install -r $outApk 2>&1
    $installOutput | ForEach-Object { Write-Host "  $_" }
    $installExit = $LASTEXITCODE
    $installText = ($installOutput | Out-String)
    if ($installExit -ne 0 -or $installText -match 'Failure \[') {
        if ($installText -match 'INSTALL_FAILED_UPDATE_INCOMPATIBLE|signatures do not match') {
            throw "Install failed: the phone has an older Hide build signed with a different key. Run this once (old local app data will be cleared):`n  .\build-debug.ps1 -Install -Fresh -Serial $Serial"
        }
        if ($installText -match 'INSTALL_FAILED_USER_RESTRICTED') {
            throw 'Install blocked by the phone. In Developer options enable "Install via USB" (and disable "Verify apps over USB" / MIUI optimization if present), then retry.'
        }
        if ($installText -match 'INSTALL_FAILED_INSUFFICIENT_STORAGE') {
            throw 'Phone storage is full. Free some space and retry.'
        }
        if ($installText -match 'INSTALL_FAILED_VERSION_DOWNGRADE') {
            throw 'A newer version is already installed on this phone. Run with -Fresh to remove it first (local app data will be cleared).'
        }
        throw 'adb install failed. Read the message above, or paste the terminal output for further diagnosis.'
    }
    Write-Host 'Installed successfully.' -ForegroundColor Green
}

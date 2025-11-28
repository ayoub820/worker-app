<#
PowerShell helper to configure a JDK 11+ for Gradle and optionally run a Flutter build.

Usage:
  # Interactive: will try to detect an installed JDK or prompt for path
  .\scripts\configure-java-and-build.ps1

  # Provide an explicit JDK path (must contain bin\java.exe)
  .\scripts\configure-java-and-build.ps1 -JdkPath 'C:\\Program Files\\Java\\jdk-17'

Notes:
- This script only edits `android/gradle.properties` to set `org.gradle.java.home` and
  sets `JAVA_HOME` in the current session. It cannot install Java automatically on all
  systems. It will provide suggested winget/choco commands if no suitable JDK is found.
#>

param(
    [string]$JdkPath,
    [switch]$RunFlutterBuild
)

function Test-JdkVersion {
    param([string]$javaExe)
    try {
        $p = & $javaExe -version 2>&1
        $first = $p[0]
        if ($first -match '"(?<ver>\d+)(?:\.|$)') {
            $major = [int]$Matches['ver']
            return $major -ge 11
        }
    } catch {
        return $false
    }
    return $false
}

$projectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$gradleProps = Join-Path $projectRoot 'android\gradle.properties'

Write-Host "Project root: $projectRoot"

if ($JdkPath) {
    $candidate = Join-Path $JdkPath 'bin\java.exe'
    if (-not (Test-Path $candidate)) {
        Write-Host "Provided JdkPath does not contain bin\\java.exe: $candidate" -ForegroundColor Yellow
        exit 1
    }
    if (-not (Test-JdkVersion -javaExe $candidate)) {
        Write-Host "Java at $candidate is older than 11." -ForegroundColor Yellow
        exit 1
    }
    $found = $candidate
} else {
    # common locations to probe
    $candidatesDirs = @(
        'C:\\Program Files\\Eclipse Adoptium',
        'C:\\Program Files\\Java',
        'C:\\Program Files (x86)\\Java',
        'C:\\Program Files\\Amazon Corretto',
        'C:\\Program Files\\Zulu',
        'C:\\Program Files\\OpenJDK'
    )

    $found = $null
    foreach ($d in $candidatesDirs) {
        if (-not (Test-Path $d)) { continue }
        Get-ChildItem -Path $d -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            $javaExe = Join-Path $_.FullName 'bin\java.exe'
            if (Test-Path $javaExe) {
                if (Test-JdkVersion -javaExe $javaExe) {
                    $found = $javaExe
                    return
                }
            }
        }
        if ($found) { break }
    }
}

if (-not $found) {
    Write-Host "No JDK 11+ detected on the system." -ForegroundColor Yellow
    Write-Host "Suggested install commands (choose one):`n" -ForegroundColor Cyan
    Write-Host "winget (recommended if available):`n  winget install --id EclipseAdoptium.Temurin.17 -e" -ForegroundColor White
    Write-Host "choco (if you have Chocolatey):`n  choco install temurin17 -y" -ForegroundColor White
    Write-Host "Or install a JDK from https://adoptium.net/ or Android Studio (bundled JDK)." -ForegroundColor White
    exit 2
}

Write-Host "Using JDK: $found" -ForegroundColor Green

$jdkHome = Split-Path -Parent $found

# Update gradle.properties with org.gradle.java.home
if (-not (Test-Path $gradleProps)) {
    Write-Host "Could not find android/gradle.properties at: $gradleProps" -ForegroundColor Red
    exit 1
}

$escaped = $jdkHome -replace '\\', '\\\\'
$line = "org.gradle.java.home=$escaped"

$content = Get-Content $gradleProps -Raw
$doWrite = $false
$replaceExisting = $false
if ($content -match '(^|\n)\s*org.gradle.java.home\s*=') {
    $resp = Read-Host "`nThe file android/gradle.properties already contains an 'org.gradle.java.home' entry.`nReplace it with: $line ? (Y/n)"
    if ($resp -in @('', 'y', 'Y')) {
        # prepare replacement
        $new = $content -replace '(^|\n)\s*org.gradle.java.home\s*=.*', "`$1$line"
        $doWrite = $true
        $replaceExisting = $true
    } else {
        Write-Host "Skipping update to android/gradle.properties (existing org.gradle.java.home preserved)." -ForegroundColor Yellow
    }
} else {
    $resp = Read-Host "`nNo 'org.gradle.java.home' entry found in android/gradle.properties.`nAppend the following line?`n$line`nAppend? (Y/n)"
    if ($resp -in @('', 'y', 'Y')) {
        $doWrite = $true
    } else {
        Write-Host "Skipping append to android/gradle.properties." -ForegroundColor Yellow
    }
}

if ($doWrite) {
    if ($replaceExisting) {
        Set-Content -Path $gradleProps -Value $new -Encoding UTF8
        Write-Host "Updated org.gradle.java.home in android/gradle.properties" -ForegroundColor Green
    } else {
        Add-Content -Path $gradleProps -Value "`n# Set by scripts/configure-java-and-build.ps1`n$line"
        Write-Host "Appended org.gradle.java.home to android/gradle.properties" -ForegroundColor Green
    }
} else {
    Write-Host "No changes made to android/gradle.properties." -ForegroundColor Cyan
}

# Set JAVA_HOME for current session
$env:JAVA_HOME = $jdkHome
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
Write-Host "JAVA_HOME set to $env:JAVA_HOME for current session" -ForegroundColor Green

if ($RunFlutterBuild) {
    Write-Host "Running flutter clean && flutter pub get && flutter run ..." -ForegroundColor Cyan
    Push-Location $projectRoot
    & flutter clean
    & flutter pub get
    & flutter run
    Pop-Location
}

Write-Host "Done. You can now run 'flutter run' from the project root." -ForegroundColor Green
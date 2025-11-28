<#
Attempt to install Temurin JDK 17 using winget or Chocolatey, then configure Gradle and run Flutter build.

Usage (run from project root):
  # Try automatic install and build (will prompt before making changes)
  .\scripts\install-temurin-and-build.ps1

Notes:
- This script will try winget first, then Chocolatey. If neither is available it will stop
  and print manual install instructions.
- Installing system software may require admin rights. The script will prompt before
  running installers.
- After successful install, the script calls `configure-java-and-build.ps1 -RunFlutterBuild`.
#>

function Run-Command($cmd, $args) {
    Write-Host "Running: $cmd $args"
    & $cmd $args
    return $LASTEXITCODE
}

Write-Host "Checking current Java version..."
$javaOut = & java -version 2>&1
if ($LASTEXITCODE -eq 0) {
    $verLine = $javaOut[0]
    if ($verLine -match '"(?<ver>\d+)(?:\.|$)') {
        $major = [int]$Matches['ver']
        if ($major -ge 11) {
            Write-Host "Detected Java $major already installed. Proceeding to configure Gradle and build." -ForegroundColor Green
            .\scripts\configure-java-and-build.ps1 -RunFlutterBuild
            exit 0
        }
    }
}

Write-Host "No suitable Java 11+ detected. Will attempt to install Temurin 17." -ForegroundColor Yellow

# Check for winget
$winget = Get-Command winget -ErrorAction SilentlyContinue
if ($winget) {
    $consent = Read-Host "winget found. Install Temurin 17 via winget now? (Requires internet & may need elevation) (Y/n)"
    if ($consent -in @('', 'y', 'Y')) {
        Write-Host "Installing Temurin 17 via winget..." -ForegroundColor Cyan
        $rc = Run-Command winget 'install --id EclipseAdoptium.Temurin.17 -e --silent'
        if ($rc -eq 0) {
            Write-Host "winget install finished. Verifying Java..." -ForegroundColor Green
            Start-Sleep -Seconds 3
            & .\scripts\configure-java-and-build.ps1 -RunFlutterBuild
            exit 0
        } else {
            Write-Host "winget install failed (exit $rc)." -ForegroundColor Red
        }
    }
}

# Check for choco
$choco = Get-Command choco -ErrorAction SilentlyContinue
if ($choco) {
    $consent = Read-Host "Chocolatey found. Install Temurin 17 via choco now? (Requires elevation) (Y/n)"
    if ($consent -in @('', 'y', 'Y')) {
        Write-Host "Installing Temurin 17 via choco..." -ForegroundColor Cyan
        $rc = Run-Command choco 'install temurin17 -y'
        if ($rc -eq 0) {
            Write-Host "choco install finished. Verifying Java..." -ForegroundColor Green
            Start-Sleep -Seconds 3
            & .\scripts\configure-java-and-build.ps1 -RunFlutterBuild
            exit 0
        } else {
            Write-Host "choco install failed (exit $rc)." -ForegroundColor Red
        }
    }
}

Write-Host "Automatic installers not available or were declined. Please install a JDK 11+ manually." -ForegroundColor Yellow
Write-Host "Recommended: Temurin 17 from https://adoptium.net/ or install via winget/choco if you add those tools." -ForegroundColor White
Write-Host "After installing, re-run: .\scripts\configure-java-and-build.ps1 -RunFlutterBuild" -ForegroundColor Cyan
exit 1

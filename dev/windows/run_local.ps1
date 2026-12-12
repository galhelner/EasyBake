param(
  [switch]$Build,
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$FlutterArgs
)

function Write-Banner {
  param([string]$Title)
  Write-Host ""
  Write-Host "========================================" -ForegroundColor Cyan
  Write-Host "  $Title" -ForegroundColor Cyan
  Write-Host "========================================" -ForegroundColor Cyan
}

function Write-Section {
  param([string]$Title)
  Write-Host ""
  Write-Host $Title -ForegroundColor Cyan
}

function Write-Info {
  param([string]$Label, [string]$Value, [string]$ValueColor = "White")
  Write-Host ("  - {0,-14}: " -f $Label) -NoNewline -ForegroundColor Gray
  Write-Host $Value -ForegroundColor $ValueColor
}

function Write-Fail {
  param([string]$Message, [string]$Hint = "")
  Write-Host ""
  Write-Host "  [ERROR] $Message" -ForegroundColor Red
  if (-not [string]::IsNullOrWhiteSpace($Hint)) {
    Write-Host "          $Hint" -ForegroundColor DarkGray
  }
}

# Read app secret from environment so this script is safe to commit.
$internalAppSecret = $env:INTERNAL_APP_SECRET

if ([string]::IsNullOrWhiteSpace($internalAppSecret)) {
  Write-Fail "INTERNAL_APP_SECRET is not set in the environment." "Set it first, e.g.: `$env:INTERNAL_APP_SECRET = 'your-secret'"
  exit 1
}

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$mobileAppPath = Join-Path $repoRoot "apps\easy_bake_mobile"
$startServicesScript = Join-Path $repoRoot "scripts\windows\start-services.ps1"
$stopServicesScript = Join-Path $repoRoot "scripts\windows\stop-services.ps1"

if (-not (Test-Path $mobileAppPath)) {
  Write-Fail "Could not find Flutter app at path: $mobileAppPath"
  exit 1
}

if (-not (Test-Path $startServicesScript)) {
  Write-Fail "Could not find services startup script at path: $startServicesScript"
  exit 1
}

if (-not (Test-Path $stopServicesScript)) {
  Write-Fail "Could not find services shutdown script at path: $stopServicesScript"
  exit 1
}

$cleanupDone = $false

function Invoke-Cleanup {
  if ($cleanupDone) {
    return
  }

  $script:cleanupDone = $true
  Write-Section "[Cleanup]"
  & $stopServicesScript -Embedded

  if ($LASTEXITCODE -ne $null -and $LASTEXITCODE -ne 0) {
    Write-Host "  ! Cleanup exited with code $LASTEXITCODE" -ForegroundColor Yellow
  }
}

trap [System.Management.Automation.PipelineStoppedException] {
  Write-Host ""
  Write-Host "  ! Interrupted by user. Cleaning up..." -ForegroundColor Yellow
  Invoke-Cleanup
  exit 130
}

Write-Banner "EasyBake - Local Development"

Write-Section "[1/3] Backend Services"
if ($Build) {
  & $startServicesScript -Build -Embedded
}
else {
  & $startServicesScript -Embedded
}

if ($LASTEXITCODE -ne $null -and $LASTEXITCODE -ne 0) {
  Write-Fail "Failed to start backend services (exit code: $LASTEXITCODE)."
  exit $LASTEXITCODE
}

# Resolve active local IP address dynamically to prevent stale hardcoded IPs.
$localIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "172.*" -and $_.IPAddress -notlike "169.254.*" } | Select-Object -First 1).IPAddress
$ipSource = "auto-detected"
if ([string]::IsNullOrWhiteSpace($localIP)) {
  $localIP = "10.231.1.140"
  $ipSource = "fallback"
}

$apiBaseUrl = "http://${localIP}:4000"
$chatBaseUrl = "http://${localIP}:4001"

Write-Section "[2/3] Network Configuration"
Write-Info "Local Host IP" "$localIP ($ipSource)"
Write-Info "Recipe API" $apiBaseUrl
Write-Info "Chat Service" $chatBaseUrl

Write-Section "[3/3] Flutter App"
Write-Info "Mode" "Local (DEV_MODE=true)" "Green"
if ($FlutterArgs -and $FlutterArgs.Count -gt 0) {
  Write-Info "Flutter Args" ($FlutterArgs -join " ")
}
Write-Host "  - Launching flutter run..." -ForegroundColor Gray
Write-Host "----------------------------------------" -ForegroundColor DarkGray

Push-Location $mobileAppPath
$flutterExitCode = 0
try {
  flutter run --dart-define "INTERNAL_APP_SECRET=$internalAppSecret" --dart-define "DEV_MODE=true" --dart-define "LOCAL_API_BASE_URL=$apiBaseUrl" --dart-define "LOCAL_CHAT_BASE_URL=$chatBaseUrl" @FlutterArgs
  if ($LASTEXITCODE -ne $null) {
    $flutterExitCode = $LASTEXITCODE
  }
}
finally {
  Pop-Location
  Invoke-Cleanup
}

if ($flutterExitCode -ne 0) {
  exit $flutterExitCode
}

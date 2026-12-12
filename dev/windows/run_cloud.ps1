param(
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

if (-not (Test-Path $mobileAppPath)) {
  Write-Fail "Could not find Flutter app at path: $mobileAppPath"
  exit 1
}

Write-Banner "EasyBake - Cloud Development"
Write-Host ""
Write-Host "[1/1] Flutter App" -ForegroundColor Cyan
Write-Info "Mode" "Cloud (Azure)" "Green"
if ($FlutterArgs -and $FlutterArgs.Count -gt 0) {
  Write-Info "Flutter Args" ($FlutterArgs -join " ")
}
Write-Host "  - Launching flutter run..." -ForegroundColor Gray
Write-Host "----------------------------------------" -ForegroundColor DarkGray

Push-Location $mobileAppPath
$flutterExitCode = 0
try {
  flutter run --dart-define "INTERNAL_APP_SECRET=$internalAppSecret" @FlutterArgs
  if ($LASTEXITCODE -ne $null) {
    $flutterExitCode = $LASTEXITCODE
  }
}
finally {
  Pop-Location
}

if ($flutterExitCode -ne 0) {
  exit $flutterExitCode
}
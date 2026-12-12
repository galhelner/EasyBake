param(
  [switch]$Embedded
)

# Stop EasyBake services
if (-not $Embedded) {
  Write-Host "Stopping EasyBake backend services..." -ForegroundColor Yellow
}
else {
  Write-Host "  - Stopping backend containers..." -ForegroundColor Yellow
}

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $repoRoot
try {
  docker compose down
  $exitCode = $LASTEXITCODE
}
finally {
  Pop-Location
}

if ($exitCode -ne 0) {
  exit $exitCode
}

Write-Host "  [OK] Backend services stopped." -ForegroundColor Green

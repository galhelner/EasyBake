# Start EasyBake services in detached mode with rebuilds
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
  Write-Error "Docker CLI not found in PATH. Please install Docker Desktop."
  exit 1
}

function Test-DockerEngine {
  docker info 2>&1 | Out-Null
  return ($LASTEXITCODE -eq 0)
}

if (-not (Test-DockerEngine)) {
  Write-Host "Docker engine is not running. Starting Docker engine in headless mode..." -ForegroundColor Yellow

  $dockerProcess = Get-Process -Name "com.docker.backend", "Docker Desktop" -ErrorAction SilentlyContinue
  if (-not $dockerProcess) {
    $backendCandidatePaths = @(
      (Join-Path $env:ProgramFiles "Docker\Docker\resources\com.docker.backend.exe"),
      (Join-Path $env:ProgramFiles "Docker\Docker\com.docker.backend.exe"),
      (Join-Path ${env:ProgramFiles(x86)} "Docker\Docker\resources\com.docker.backend.exe"),
      (Join-Path $env:LocalAppData "Programs\Docker\Docker\resources\com.docker.backend.exe")
    ) | Where-Object { $_ -and (Test-Path $_) }

    $dockerBackendPath = $backendCandidatePaths | Select-Object -First 1
    if ($dockerBackendPath) {
      Start-Process -FilePath $dockerBackendPath -ArgumentList "-with-frontend=false" -WindowStyle Hidden
    }
    else {
      $desktopCandidatePaths = @(
        (Join-Path $env:ProgramFiles "Docker\Docker\Docker Desktop.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Docker\Docker\Docker Desktop.exe"),
        (Join-Path $env:LocalAppData "Programs\Docker\Docker\Docker Desktop.exe")
      ) | Where-Object { $_ -and (Test-Path $_) }

      $dockerDesktopPath = $desktopCandidatePaths | Select-Object -First 1
      if (-not $dockerDesktopPath) {
        Write-Error "Could not find Docker backend or Docker Desktop executable. Please start Docker manually."
        exit 1
      }

      Start-Process -FilePath $dockerDesktopPath -ArgumentList "--unattended", "--background" -WindowStyle Hidden
    }
  }

  Write-Host "Waiting for Docker engine to be ready..." -ForegroundColor Yellow
  $timeoutSeconds = 120
  $elapsed = 0
  $pollInterval = 2

  while (-not (Test-DockerEngine)) {
    if ($elapsed -ge $timeoutSeconds) {
      Write-Error "Timed out after $timeoutSeconds seconds waiting for Docker engine to start."
      exit 1
    }
    Start-Sleep -Seconds $pollInterval
    $elapsed += $pollInterval
  }

  Write-Host "Docker engine is ready." -ForegroundColor Green
}

Write-Host "Starting EasyBake services..." -ForegroundColor Green
Set-Location (Split-Path $PSCommandPath)
Set-Location ../..
docker compose up -d --build
if ($LASTEXITCODE -ne 0) {
  exit $LASTEXITCODE
}
Write-Host "Services started. Run 'docker compose ps' to check status." -ForegroundColor Green

param(
  [switch]$Build,
  [switch]$Embedded
)

function Write-Step {
  param([string]$Message, [string]$Color = "Gray")
  Write-Host "  - $Message" -ForegroundColor $Color
}

function Write-Success {
  param([string]$Message)
  Write-Host "  [OK] $Message" -ForegroundColor Green
}

function Write-Failure {
  param([string]$Message)
  Write-Host "  [ERROR] $Message" -ForegroundColor Red
}

# Start EasyBake services in detached mode (pass -Build to force image rebuilds)
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
  Write-Failure "Docker CLI not found in PATH. Please install Docker Desktop."
  exit 1
}

function Test-DockerEngine {
  docker info 2>&1 | Out-Null
  return ($LASTEXITCODE -eq 0)
}

if (-not (Test-DockerEngine)) {
  Write-Step "Docker engine is not running. Starting Docker Desktop..." "Yellow"

  $dockerProcess = Get-Process -Name "com.docker.backend", "Docker Desktop" -ErrorAction SilentlyContinue
  if (-not $dockerProcess) {
    $desktopCandidatePaths = @(
      (Join-Path $env:ProgramFiles "Docker\Docker\Docker Desktop.exe"),
      (Join-Path ${env:ProgramFiles(x86)} "Docker\Docker\Docker Desktop.exe"),
      (Join-Path $env:LocalAppData "Programs\Docker\Docker\Docker Desktop.exe")
    ) | Where-Object { $_ -and (Test-Path $_) }

    $dockerDesktopPath = $desktopCandidatePaths | Select-Object -First 1
    if (-not $dockerDesktopPath) {
      Write-Failure "Could not find Docker Desktop executable. Please start Docker manually."
      exit 1
    }

    Start-Process -FilePath $dockerDesktopPath -WindowStyle Hidden
  }

  Write-Step "Waiting for Docker engine to be ready..." "Yellow"
  $timeoutSeconds = 120
  $elapsed = 0
  $pollInterval = 2

  while (-not (Test-DockerEngine)) {
    if ($elapsed -ge $timeoutSeconds) {
      Write-Failure "Timed out after $timeoutSeconds seconds waiting for Docker engine to start."
      exit 1
    }
    Start-Sleep -Seconds $pollInterval
    $elapsed += $pollInterval
  }

  Write-Success "Docker engine is ready."
}

function Get-ServiceRebuildReason {
  param(
    [string]$ServiceName,
    [string]$ServicePath
  )

  $imageName = "easybake-$ServiceName"
  $createdRaw = docker image inspect $imageName --format "{{.Created}}" 2>$null
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($createdRaw)) {
    return "image not found"
  }

  $imageCreatedUtc = ([datetime]::Parse($createdRaw.Trim(), [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind)).ToUniversalTime()

  $ignoredPattern = '\\(node_modules|dist|venv|\.venv|__pycache__|logs|tmp|\.git|\.pytest_cache|\.ruff_cache)(\\|$)'
  $newerFile = Get-ChildItem -Path $ServicePath -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch $ignoredPattern -and $_.LastWriteTimeUtc -gt $imageCreatedUtc } |
    Select-Object -First 1

  if ($newerFile) {
    return "$($newerFile.Name) newer than image"
  }

  return $null
}

if (-not $Embedded) {
  Write-Host "Starting EasyBake backend services..." -ForegroundColor Cyan
}

$env:DOCKER_BUILDKIT = "1"
$env:COMPOSE_DOCKER_CLI_BUILD = "1"

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $repoRoot
try {
  if ($Build) {
    Write-Step "Building and starting all containers..." "Cyan"
    docker compose up -d --build
  }
  else {
    $services = @("ai-service", "recipe-service", "chat-service")
    $servicesToRebuild = @()

    foreach ($service in $services) {
      $servicePath = Join-Path "services" $service
      $reason = Get-ServiceRebuildReason -ServiceName $service -ServicePath $servicePath
      if ($reason) {
        Write-Step "${service}: rebuild needed ($reason)" "Yellow"
        $servicesToRebuild += $service
      }
    }

    if ($servicesToRebuild.Count -gt 0) {
      Write-Step "Rebuilding: $($servicesToRebuild -join ', ')" "Cyan"
      docker compose build @servicesToRebuild
      if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
      }
    }
    else {
      Write-Step "All service images are up to date." "DarkGray"
    }

    Write-Step "Starting containers..." "Gray"
    docker compose up -d
  }

  if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
  }

  if ($Embedded) {
    Write-Success "Backend services are running."
  }
  else {
    Write-Success "Services started. Run 'docker compose ps' to check status."
  }
}
finally {
  Pop-Location
}

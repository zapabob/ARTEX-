$ErrorActionPreference = 'Stop'

$Root = 'C:\Users\downl\Documents\New project\artex-mirror'
$HermesEnv = 'C:\Users\downl\.hermes\.env'
$DockerDesktop = 'H:\Hermes\DockerDesktop\Docker Desktop.exe'
$LogDir = Join-Path $Root 'data'
$StartupLog = Join-Path $LogDir 'startup.log'

New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Write-StartupLog([string]$Message) {
    $line = "$(Get-Date -Format o) $Message"
    Add-Content -LiteralPath $StartupLog -Value $line -Encoding UTF8
}

function Test-Http([string]$Uri) {
    try {
        $response = Invoke-WebRequest -UseBasicParsing -Uri $Uri -TimeoutSec 3
        return $response.StatusCode -eq 200
    } catch {
        return $false
    }
}

Write-StartupLog 'ARTEX/Hermes MoA startup begin'

if (-not (Test-Http 'http://127.0.0.1:8642/health')) {
    Write-StartupLog 'Starting Hermes gateway'
    & hermes gateway start | Out-Null
}

$gatewayReady = $false
for ($i = 0; $i -lt 60; $i++) {
    if (Test-Http 'http://127.0.0.1:8642/health') {
        $gatewayReady = $true
        break
    }
    Start-Sleep -Seconds 2
}
if (-not $gatewayReady) {
    throw 'Hermes Gateway API did not become ready on 127.0.0.1:8642.'
}

& docker info *> $null
if ($LASTEXITCODE -ne 0) {
    if (-not (Test-Path -LiteralPath $DockerDesktop)) {
        throw "Docker Desktop not found: $DockerDesktop"
    }
    Write-StartupLog 'Starting Docker Desktop'
    Start-Process -FilePath $DockerDesktop
}

$dockerReady = $false
for ($i = 0; $i -lt 90; $i++) {
    & docker info *> $null
    if ($LASTEXITCODE -eq 0) {
        $dockerReady = $true
        break
    }
    Start-Sleep -Seconds 2
}
if (-not $dockerReady) {
    throw 'Docker did not become ready.'
}

Push-Location $Root
try {
    & docker compose up -d postgres | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw 'PostgreSQL container startup failed.'
    }
} finally {
    Pop-Location
}

$postgresReady = $false
for ($i = 0; $i -lt 60; $i++) {
    $state = & docker inspect --format '{{.State.Health.Status}}' artex-mirror-postgres-1 2>$null
    if ($state -eq 'healthy') {
        $postgresReady = $true
        break
    }
    Start-Sleep -Seconds 2
}
if (-not $postgresReady) {
    throw 'PostgreSQL did not become healthy.'
}

$apiServerKey = $null
if (Test-Path -LiteralPath $HermesEnv) {
    foreach ($line in Get-Content -LiteralPath $HermesEnv -Encoding UTF8) {
        if ($line -match '^\s*API_SERVER_KEY\s*=\s*(.+?)\s*$') {
            $apiServerKey = $Matches[1].Trim().Trim('"').Trim("'")
            break
        }
    }
}
if ([string]::IsNullOrWhiteSpace($apiServerKey)) {
    throw 'API_SERVER_KEY is unavailable in the active Hermes profile.'
}

$env:OPENAI_API_KEY = $apiServerKey
$env:ARTEX_LLM_PROVIDER = 'openai'
$env:ARTEX_LLM_MODEL = 'hermes-agent'
$env:ARTEX_LLM_BASE_URL = 'http://127.0.0.1:8642/v1'
$env:ARTEX_LLM_PROXY = ''
$env:ARTEX_PROXY = ''
$env:ARTEX_SKILL_DIR = Join-Path $Root 'skills'

$existing = Get-Process -Name artex -ErrorAction SilentlyContinue
if (-not $existing) {
    Write-StartupLog 'Starting ARTEX on 127.0.0.1:8790 through Hermes MoA'
    $artexLog = Join-Path $LogDir 'artex.log'
    $artexErr = Join-Path $LogDir 'artex-error.log'
    Start-Process -FilePath (Join-Path $Root 'artex.exe') `
        -WorkingDirectory $Root `
        -ArgumentList @('--addr', '127.0.0.1:8790', '--proxy', '""') `
        -RedirectStandardOutput $artexLog `
        -RedirectStandardError $artexErr `
        -WindowStyle Hidden
}

$artexReady = $false
for ($i = 0; $i -lt 60; $i++) {
    if (Test-Http 'http://127.0.0.1:8790/api/health') {
        $artexReady = $true
        break
    }
    Start-Sleep -Seconds 2
}
if (-not $artexReady) {
    throw 'ARTEX did not become ready on 127.0.0.1:8790.'
}

Write-StartupLog 'ARTEX/Hermes MoA startup verified'

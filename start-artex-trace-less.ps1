# Trace-less ARTEX startup script
# Ensures no VPN/proxy/route logging

$ErrorActionPreference = 'Stop'

# Set trace-less environment
$env:ARTEX_PG_DSN = 'postgres://artex:artex-secure-password-2026@127.0.0.1:5432/artex?sslmode=disable'
$env:ARTEX_SKILL_DIR = 'C:\Users\downl\Documents\New project\artex-mirror\skills'
$env:ARTEX_PROXY = ''
$env:ARTEX_ADDR = ':8787'
$env:DOCKER_DATA_ROOT = 'H:/Hermes/DockerData/disk'

# Verify no proxy environment variables
$proxyVars = @('http_proxy', 'HTTP_PROXY', 'https_proxy', 'HTTPS_PROXY', 'docker_proxy', 'DOCKER_PROXY')
foreach ($var in $proxyVars) {
    if ([Environment]::GetEnvironmentVariable($var)) {
        Write-Warning "Proxy variable $var is set: $env:$var"
    }
}

Write-Host "Starting ARTEX with trace-less configuration..." -ForegroundColor Green
Write-Host "PostgreSQL: $env:ARTEX_PG_DSN" -ForegroundColor Cyan
Write-Host "Skills dir: $env:ARTEX_SKILL_DIR" -ForegroundColor Cyan
Write-Host "LLM backend: Ollama with bonsai-2 (PrismL Q2_0)" -ForegroundColor Cyan
Write-Host "Listening on: $env:ARTEX_ADDR" -ForegroundColor Cyan
Write-Host ""

# Change to artex directory
Set-Location 'C:\Users\downl\Documents\New project\artex-mirror'

# Start artex
& .\artex.exe

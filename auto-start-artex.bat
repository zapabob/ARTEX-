@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "C:\Users\downl\Documents\New project\artex-mirror"
set "PATH=H:\Hermes\DockerDesktop\resources\bin;%PATH%"

start "Strata ARTEX Bridge" /min cmd.exe /c ""C:\Users\downl\Documents\New project\artex-mirror\Start-StrataArtexBridge.bat""
for /l %%I in (1,1,120) do (
  curl.exe -fsS --max-time 2 http://127.0.0.1:8080/health >nul 2>&1 && goto strata_ready
  timeout /t 2 /nobreak >nul
)
exit /b 3

:strata_ready
docker desktop start --timeout 120
docker compose --env-file .env up -d postgres lab-target artex

@echo off
setlocal EnableExtensions DisableDelayedExpansion
for /f "usebackq tokens=1,* delims==" %%A in ("C:\Users\downl\.hermes\.env") do (
  if "%%A"=="STRATA_API_KEY" set "STRATA_API_KEY=%%B"
)
if not defined STRATA_API_KEY exit /b 2
call "C:\Users\downl\AppData\Local\Programs\Strata\control\bin\strata.cmd" serve --profile "C:\Users\downl\AppData\Local\Strata\install\strata-inkling-2-mini-unbound-v3.1-iq3_xxs.json" --host 0.0.0.0 --port 8080 --offline --quiet

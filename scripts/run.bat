@echo off
cd /d "%~dp0"
REM Launcher only: bypass execution policy and delegate all work to run.ps1
REM Forward any arguments, e.g.  scripts\run.bat -DryRun  (self-check without starting services)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0run.ps1" %*
if "%~1"=="" pause

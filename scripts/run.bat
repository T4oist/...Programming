@echo off
cd /d "%~dp0"
REM Launcher only: bypass execution policy and delegate all work to run.ps1
REM Forward any arguments, e.g.  scripts\run.bat -DryRun   (self-check without starting services)
REM                               scripts\run.bat -Tunnel  (start public tunnel without asking)
REM                               scripts\run.bat -NoTunnel (skip the tunnel question, local only)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0run.ps1" %*
set "RC=%errorlevel%"
REM Keep the window open on double-click, and also on errors when run with arguments.
if "%~1"=="" goto endpause
if not "%RC%"=="0" goto endpause
exit /b %RC%

:endpause
pause
exit /b %RC%

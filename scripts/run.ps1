# ==============================================================================
# One-click launcher (Windows PowerShell)
# Usage:  .\scripts\run.ps1            start backend + frontend in separate windows
#         .\scripts\run.ps1 -DryRun    load config and self-check only, no services
# Also called by scripts\run.bat (double-click).
# NOTE: ASCII-only content on purpose, so it works regardless of console code page.
# ==============================================================================
param([switch]$DryRun)
$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptDir   # scripts/ 的上一级就是项目根目录
Set-Location $root

Write-Host '==============================================' -ForegroundColor Cyan
Write-Host ' Activity System - One-click Start' -ForegroundColor Cyan
Write-Host '==============================================' -ForegroundColor Cyan

# ---------- 1. Prepare .env ----------
$envPath = Join-Path $root '.env'
$examplePath = Join-Path $root '.env.example'
if (-not (Test-Path $envPath)) {
    if (-not (Test-Path $examplePath)) {
        Write-Host '[ERROR] .env.example not found.' -ForegroundColor Red
        Read-Host 'Press Enter to exit'
        exit 1
    }
    Copy-Item $examplePath $envPath
    Write-Host '[TIP] .env was missing; created from .env.example.' -ForegroundColor Yellow
    Write-Host '[TIP] First run: edit .env (DB_PASSWORD, JWT_SECRET, QR_SECRET).'
    Write-Host '       Make sure MySQL is running and schema.sql/data.sql are applied.'
    Write-Host '       Opening .env in Notepad; save & close, then run this again.'
    Start-Process notepad -ArgumentList $envPath -Wait
}

# ---------- 2. Load .env into process environment ----------
foreach ($line in (Get-Content -LiteralPath $envPath -Encoding UTF8)) {
    if ($line -match '^\s*#') { continue }
    if ($line -notmatch '=') { continue }
    $idx = $line.IndexOf('=')
    $key = $line.Substring(0, $idx).Trim()
    $val = $line.Substring($idx + 1).Trim()
    if ($val.Length -ge 2 -and (($val.StartsWith('"') -and $val.EndsWith('"')) -or ($val.StartsWith("'") -and $val.EndsWith("'")))) {
        $val = $val.Substring(1, $val.Length - 2)
    }
    if ($key) { [Environment]::SetEnvironmentVariable($key, $val, 'Process') }
}
Write-Host '[OK] Loaded .env into environment.' -ForegroundColor Green
$backendPort = [Environment]::GetEnvironmentVariable('SERVER_PORT', 'Process')
if (-not $backendPort) { $backendPort = '8080' }
if ($DryRun) {
    Write-Host '[DryRun] Self-check of parsed values:' -ForegroundColor Magenta
    foreach ($k in @('SERVER_PORT','DB_URL','DB_USERNAME','DB_PASSWORD','JWT_SECRET','QR_SECRET','PUBLIC_BASE_URL','SQL_LOG_IMPL','VITE_API_TARGET','VITE_API_BASE_URL')) {
        $v = [Environment]::GetEnvironmentVariable($k, 'Process')
        $shown = if ($v.Length -gt 12) { $v.Substring(0, 12) + '...' } else { $v }
        Write-Host ('  {0} = {1} (len={2})' -f $k, $shown, $v.Length)
    }
    exit 0
}

# ---------- 3. Check dependencies ----------
$backendDir = Join-Path $root 'backend'
$frontendDir = Join-Path $root 'frontend'
if (-not (Test-Path (Join-Path $frontendDir 'node_modules'))) {
    Write-Host '[SETUP] Installing frontend deps (npm install) ...' -ForegroundColor Yellow
    Push-Location $frontendDir
    try { & npm install } finally { Pop-Location }
}
Write-Host '[OK] Dependencies ready.' -ForegroundColor Green

# ---------- 4. Start backend and frontend in separate windows ----------
# Child processes inherit the env vars set above, so ${DB_URL} etc. resolve.
Write-Host "[START] Opening two windows: backend $backendPort / frontend 5173" -ForegroundColor Cyan
Write-Host '[TIP] Close a window to stop that service. MySQL must be ready.'

# Start-Process has no -WindowTitle in Windows PowerShell 5.1.
# Set the title inside the child process instead, and keep ArgumentList a single
# quoted string so paths with spaces are passed correctly.
function Start-ServiceWindow {
    param(
        [string]$Title,
        [string]$WorkingDirectory,
        [string]$Command
    )
    $safeTitle = $Title.Replace("'", "''")
    $safeDir = $WorkingDirectory.Replace("'", "''")
    $innerCommand = '$Host.UI.RawUI.WindowTitle = ''{0}''; Set-Location -LiteralPath ''{1}''; {2}' -f $safeTitle, $safeDir, $Command
    $argumentLine = '-NoExit -Command "{0}"' -f $innerCommand
    Start-Process -FilePath powershell.exe -ArgumentList $argumentLine -WorkingDirectory $WorkingDirectory
}

Start-ServiceWindow -Title 'ActivitySystem-Backend' -WorkingDirectory $backendDir -Command '& .\mvnw.cmd spring-boot:run'
Start-ServiceWindow -Title 'ActivitySystem-Frontend' -WorkingDirectory $frontendDir -Command '& npm run dev'

Write-Host '[DONE] Backend and frontend started in new windows.' -ForegroundColor Green
Write-Host "       Backend : http://localhost:$backendPort"
Write-Host '       Frontend: http://localhost:5173'

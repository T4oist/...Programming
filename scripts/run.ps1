# ==============================================================================
# One-click launcher (Windows PowerShell)
# Usage:  .\scripts\run.ps1              start backend + frontend in separate windows
#         .\scripts\run.ps1 -DryRun      load config and self-check only, no services
#         .\scripts\run.ps1 -Tunnel      also start a Cloudflare quick tunnel (public demo)
#         .\scripts\run.ps1 -NoTunnel    skip the tunnel question and stay local
# Also called by scripts\run.bat (double-click). Without either flag it asks y/N once.
# NOTE: user-facing strings are ASCII-only on purpose, so the console code page
#       (cmd / PowerShell) does not garble them.
# ==============================================================================
param([switch]$DryRun, [switch]$Tunnel, [switch]$NoTunnel)
$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptDir   # parent of scripts/ is the project root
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
        if (-not $v) { $v = '' }
        $shown = if ($v.Length -gt 12) { $v.Substring(0, 12) + '...' } else { $v }
        Write-Host ('  {0} = {1} (len={2})' -f $k, $shown, $v.Length)
    }
    exit 0
}

# ---------- 2b. Tunnel helpers ----------
function Get-CloudflaredPath {
    $cmd = Get-Command cloudflared -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { return $cmd.Source }

    $candidates = @()
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'cloudflared\cloudflared.exe') }
    if (${env:ProgramFiles(x86)}) { $candidates += (Join-Path ${env:ProgramFiles(x86)} 'cloudflared\cloudflared.exe') }
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\cloudflared.exe') }
    foreach ($p in $candidates) {
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    }

    # The installer may have updated PATH in the registry only; refresh this process.
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = (@($env:Path, $machinePath, $userPath) | Where-Object { $_ }) -join ';'
    $cmd = Get-Command cloudflared -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { return $cmd.Source }
    return $null
}

function Install-Cloudflared {
    $wingetPath = $null
    $wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
    if ($wingetCmd -and $wingetCmd.Source) {
        $wingetPath = $wingetCmd.Source
    } elseif ($env:LOCALAPPDATA) {
        $guess = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (Test-Path -LiteralPath $guess) { $wingetPath = $guess }
    }
    if (-not $wingetPath) {
        Write-Host '[WARN] winget not found; cannot install cloudflared automatically.' -ForegroundColor Yellow
        Write-Host '       Install manually: winget install --id Cloudflare.cloudflared'
        return $null
    }

    Write-Host '[SETUP] cloudflared not found; installing via winget ...' -ForegroundColor Yellow
    Write-Host '        A Windows UAC prompt may appear; please allow it.'
    & $wingetPath install --id Cloudflare.cloudflared --exact --source winget --accept-package-agreements --accept-source-agreements | Out-Host

    $cf = Get-CloudflaredPath
    if ($cf) {
        Write-Host '[OK] cloudflared installed.' -ForegroundColor Green
    } else {
        Write-Host '[WARN] cloudflared still not found after winget install.' -ForegroundColor Yellow
        Write-Host '       Install manually: winget install --id Cloudflare.cloudflared'
        Write-Host '       Or download: https://github.com/cloudflare/cloudflared/releases'
    }
    return $cf
}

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
    return Start-Process -FilePath powershell.exe -ArgumentList $argumentLine -WorkingDirectory $WorkingDirectory -PassThru
}

function Start-CloudflaredTunnel {
    param(
        [string]$CloudflaredPath,
        [string]$LogPath
    )
    if (Test-Path -LiteralPath $LogPath) {
        Remove-Item -LiteralPath $LogPath -Force -ErrorAction SilentlyContinue
    }
    # Single-quote paths inside the child command; PowerShell parses this window command fine.
    # Write each line raw with Add-Content: Tee-Object/Out-File would wrap long lines
    # (formatting width 80) and could split a long quick-tunnel hostname.
    $safeCf = $CloudflaredPath.Replace("'", "''")
    $safeLog = $LogPath.Replace("'", "''")
    $cmd = '& ''{0}'' tunnel --url http://127.0.0.1:5173 2>&1 | ForEach-Object {{ $line = $_.ToString(); $line; Add-Content -LiteralPath ''{1}'' -Value $line -Encoding UTF8 }}' -f $safeCf, $safeLog
    $proc = Start-ServiceWindow -Title 'ActivitySystem-Tunnel' -WorkingDirectory $root -Command $cmd

    # cloudflared prints the quick-tunnel URL to its log within a few seconds.
    $url = $null
    $deadline = (Get-Date).AddSeconds(60)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (-not (Test-Path -LiteralPath $LogPath)) { continue }
        $text = ''
        try { $text = Get-Content -LiteralPath $LogPath -Raw -ErrorAction Stop } catch { continue }
        if (-not $text) { continue }
        $m = [regex]::Match($text, 'https://[a-z0-9-]+\.trycloudflare\.com')
        if ($m.Success) { $url = $m.Value; break }
        # Fatal provisioning errors (e.g. 429) will not recover by waiting.
        if ($text -match 'quick Tunnel.*(failed|429)|status 429') { break }
    }
    return @{ Url = $url; Process = $proc }
}

# ---------- 3. Ask whether to start the public tunnel ----------
$wantTunnel = $false
if ($Tunnel) {
    $wantTunnel = $true
} elseif (-not $NoTunnel -and -not [Console]::IsInputRedirected) {
    $answer = Read-Host 'Start public tunnel (Cloudflare quick tunnel) for phone access? (y/N)'
    if ($answer -match '^\s*(y|yes)\s*$') { $wantTunnel = $true }
}

# ---------- 4. Check dependencies ----------
$backendDir = Join-Path $root 'backend'
$frontendDir = Join-Path $root 'frontend'
if (-not (Test-Path (Join-Path $frontendDir 'node_modules'))) {
    Write-Host '[SETUP] Installing frontend deps (npm install) ...' -ForegroundColor Yellow
    Push-Location $frontendDir
    try { & npm install } finally { Pop-Location }
}
Write-Host '[OK] Dependencies ready.' -ForegroundColor Green

# ---------- 5. Optional public tunnel ----------
$publicUrl = $null
$tunnelProc = $null
$tunnelLog = Join-Path $root '.tunnel.log'
if ($wantTunnel) {
    $cloudflared = Get-CloudflaredPath
    if (-not $cloudflared) {
        $cloudflared = Install-Cloudflared
    }
    if ($cloudflared) {
        Write-Host '[TUNNEL] Starting Cloudflare quick tunnel to frontend 5173 ...' -ForegroundColor Cyan
        # NOTE: do NOT name this $tunnel - variable names are case-insensitive and
        # would collide with the [switch]$Tunnel script parameter (type-constrained).
        $tunnelInfo = Start-CloudflaredTunnel -CloudflaredPath $cloudflared -LogPath $tunnelLog
        $publicUrl = $tunnelInfo.Url
        $tunnelProc = $tunnelInfo.Process
    } else {
        Write-Host '[WARN] cloudflared is not available; continuing without a public tunnel.' -ForegroundColor Yellow
    }

    if ($publicUrl) {
        # Backend children inherit the process environment, so this run uses the
        # tunnel URL for QR/share links without editing .env.
        [Environment]::SetEnvironmentVariable('PUBLIC_BASE_URL', $publicUrl, 'Process')
        Write-Host "[OK] Public URL: $publicUrl" -ForegroundColor Green
        Write-Host '[TIP] PUBLIC_BASE_URL was overridden for this run only; .env is unchanged.'
        Write-Host '[TIP] Close the ActivitySystem-Tunnel window to stop the public tunnel.'
    } else {
        if ($tunnelProc) {
            & taskkill.exe /PID $tunnelProc.Id /T /F 2>&1 | Out-Null
        }
        Write-Host '[WARN] Tunnel did not start; continuing with local access only.' -ForegroundColor Yellow
        if (Test-Path -LiteralPath $tunnelLog) {
            Get-Content -LiteralPath $tunnelLog -Tail 15 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "       $_" }
            Write-Host "       Full log: $tunnelLog"
        }
    }
}

# ---------- 6. Start backend and frontend in separate windows ----------
# Child processes inherit the env vars set above, so ${DB_URL} etc. resolve.
Write-Host "[START] Opening two windows: backend $backendPort / frontend 5173" -ForegroundColor Cyan
Write-Host '[TIP] Close a window to stop that service. MySQL must be ready.'

Start-ServiceWindow -Title 'ActivitySystem-Backend' -WorkingDirectory $backendDir -Command '& .\mvnw.cmd spring-boot:run' | Out-Null
Start-ServiceWindow -Title 'ActivitySystem-Frontend' -WorkingDirectory $frontendDir -Command '& npm run dev' | Out-Null

Write-Host '[DONE] Backend and frontend started in new windows.' -ForegroundColor Green
Write-Host "       Backend : http://localhost:$backendPort"
Write-Host '       Frontend: http://localhost:5173'
if ($publicUrl) {
    Write-Host "       Public  : $publicUrl"
}

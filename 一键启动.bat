@echo off
chcp 936 >nul
rem ============================================================
rem  注意：本文件必须保存为 ANSI/GBK 编码 + CRLF 换行，否则中文可能乱码。
rem  高校学生活动全流程管理系统 - Windows 一键启动
rem  用法：双击本文件；也可执行「一键启动.bat tunnel」直接开启公网隧道，
rem        或「一键启动.bat local」强制仅本地运行。
rem ============================================================
setlocal EnableExtensions
title 高校学生活动全流程管理系统 - 一键启动

rem 无论从哪里调用，都切换到本脚本所在目录（项目根目录）
cd /d "%~dp0"

echo.
echo ============================================================
echo   高校学生活动全流程管理系统  一键启动
echo ============================================================
echo.

rem ---------- 0. 检查项目文件位置 ----------
if not exist "backend\pom.xml" goto wrong_dir
if not exist "frontend\package.json" goto wrong_dir

rem ---------- 1. 检查运行环境 ----------
where java >nul 2>nul
if errorlevel 1 goto no_java

where node >nul 2>nul
if errorlevel 1 goto no_node
where npm >nul 2>nul
if errorlevel 1 goto no_node

if not exist "backend\application-local.yml" goto no_local_config

echo [检查] Java、Node.js 环境正常。

rem ---------- 2. 检查 MySQL ----------
netstat -ano | findstr /C:":3306 " | findstr /C:"LISTENING" >nul
if not errorlevel 1 goto mysql_ready

echo [提示] 未检测到 MySQL（localhost:3306 未监听），尝试启动 MySQL80 服务...
net start MySQL80 >nul 2>&1
netstat -ano | findstr /C:":3306 " | findstr /C:"LISTENING" >nul
if not errorlevel 1 goto mysql_ready

echo [警告] MySQL 未能自动启动，后端可能无法连接数据库。
echo        请右键「以管理员身份运行」本脚本，或手动启动 MySQL 服务。
echo        若数据库不在本机/默认端口，请忽略此警告。
goto mysql_done

:mysql_ready
echo [检查] MySQL 正在运行。

:mysql_done

rem ---------- 3. 选择是否开启公网隧道 ----------
if /I "%~1"=="tunnel" goto tunnel_chosen
if /I "%~1"=="local" goto start_backend

echo.
echo [选择] 是否开启公网隧道（Cloudflare Quick Tunnel）？
echo        开启后本系统会临时暴露到公网，拿到地址的人都能访问，
echo        仅建议课堂演示使用，演示结束请关闭「活动系统 - 公网隧道」窗口。
choice /C YN /N /M "是否开启公网隧道 [Y/N]? "
if errorlevel 2 goto start_backend

:tunnel_chosen
where cloudflared >nul 2>nul
if errorlevel 1 goto no_cloudflared

if not defined TEMP set "TEMP=%USERPROFILE%\AppData\Local\Temp"
set "RUN_ID=%RANDOM%%RANDOM%"
set "TUNNEL_LOG_NAME=activity-tunnel-%RUN_ID%.log"
set "TUNNEL_URL_FILE=%TEMP%\activity-tunnel-url-%RUN_ID%.txt"
del /f /q "%TEMP%\%TUNNEL_LOG_NAME%" >nul 2>&1
del /f /q "%TUNNEL_URL_FILE%" >nul 2>&1

echo [隧道] 正在建立公网隧道（约 5-20 秒），请稍候...
start "活动系统 - 公网隧道" /D "%TEMP%" cmd /k "echo 公网隧道运行中，关闭本窗口即断开。 & cloudflared tunnel --url http://localhost:5173 --loglevel info > %TUNNEL_LOG_NAME% 2>&1 & echo. & echo cloudflared 已退出，若未取得公网地址请查看日志：%TEMP%\%TUNNEL_LOG_NAME%"
set "TUNNEL_STARTED=1"

powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; $p=Join-Path $env:TEMP 'activity-tunnel-%RUN_ID%.log'; $deadline=(Get-Date).AddSeconds(60); $out=''; while((Get-Date) -lt $deadline){ if(Test-Path -LiteralPath $p){ $text=Get-Content -LiteralPath $p -Raw -ErrorAction SilentlyContinue; if($text){ $m=[regex]::Match($text,'https://[a-z0-9-]+\.trycloudflare\.com'); if($m.Success){ $out=$m.Value; break }; $f=[regex]::Match($text,'quick tunnel provisioning failed with status (\d+)'); if($f.Success){ if($f.Groups[1].Value -eq '429'){ $out='RATE_LIMIT' } else { $out='FAILED' }; break }; if($text -match 'quick tunnel provisioning failed'){ $out='FAILED'; break }; if(-not (Get-Process cloudflared -ErrorAction SilentlyContinue)){ $out='FAILED'; break } } }; Start-Sleep -Milliseconds 500 }; if(-not $out){ $out='TIMEOUT' }; Write-Output $out" > "%TUNNEL_URL_FILE%"

set /p TUNNEL_RESULT=<"%TUNNEL_URL_FILE%"
del /f /q "%TUNNEL_URL_FILE%" >nul 2>&1
if not defined TUNNEL_RESULT goto tunnel_failed
if /I "%TUNNEL_RESULT%"=="TIMEOUT" goto tunnel_failed
if /I "%TUNNEL_RESULT%"=="RATE_LIMIT" goto tunnel_rate_limited
if /I "%TUNNEL_RESULT%"=="FAILED" goto tunnel_failed
if /I not "%TUNNEL_RESULT:~0,8%"=="https://" goto tunnel_failed

set "TUNNEL_URL=%TUNNEL_RESULT%"
set "PUBLIC_BASE_URL=%TUNNEL_URL%"
set "ACTIVITY_CHECKIN_PUBLIC_BASE_URL=%TUNNEL_URL%"
echo [隧道] 公网地址：%TUNNEL_URL%
goto start_backend

:tunnel_rate_limited
set "TUNNEL_URL="
set "TUNNEL_FAIL_REASON=Cloudflare 临时隧道限流（429），请等待 30-60 分钟后重试"
echo [警告] Cloudflare 临时隧道被限流（HTTP 429 Too Many Requests）。
echo        同一网络短时间内创建临时隧道过多时会触发，通常需等待 30-60 分钟。
echo        请勿反复重试：频繁重试会延长限流时间。稍后可重新运行：一键启动.bat tunnel
echo        如需立刻演示，可换用其他网络（如手机热点）后重试。
echo        隧道日志：%TEMP%\%TUNNEL_LOG_NAME%
goto start_backend

:tunnel_failed
set "TUNNEL_URL="
set "TUNNEL_FAIL_REASON=未能获取隧道地址，请查看上方日志路径"
echo [警告] 未能自动获取公网隧道地址（可能网络受限或 cloudflared 启动失败）。
echo        本次按本地模式启动；可查看隧道窗口或日志：
echo        %TEMP%\%TUNNEL_LOG_NAME%
goto start_backend

:no_cloudflared
echo [警告] 未检测到 cloudflared，无法开启公网隧道，将按本地模式启动。
echo        安装命令（PowerShell）：winget install --id Cloudflare.cloudflared
echo        安装完成后重新运行本脚本即可。
goto start_backend

rem ---------- 4. 启动后端 ----------
:start_backend
netstat -ano | findstr /C:":8080 " | findstr /C:"LISTENING" >nul
if not errorlevel 1 goto backend_running
if defined TUNNEL_URL echo [提示] 后端将使用公网隧道地址生成宣传链接和签到二维码。
echo [1/2] 启动后端 Spring Boot（端口 8080）...
start "活动系统 - 后端 8080" /D "%~dp0backend" cmd /k ".\mvnw.cmd spring-boot:run"
goto start_frontend

:backend_running
echo [1/2] 8080 端口已在监听，跳过启动后端（可能已在运行）。
if defined TUNNEL_URL echo [提示] 后端已在运行，无需重启：二维码/分享链接会按浏览器当前打开的地址自动生成。

rem ---------- 5. 启动前端 ----------
:start_frontend
netstat -ano | findstr /C:":5173 " | findstr /C:"LISTENING" >nul
if not errorlevel 1 goto frontend_running

if exist "frontend\node_modules" goto frontend_ready
echo [2/2] 首次运行，安装前端依赖并启动 Vite（端口 5173）...
start "活动系统 - 前端 5173" /D "%~dp0frontend" cmd /k "npm install && npm run dev"
goto wait_ready

:frontend_ready
echo [2/2] 启动前端 Vite（端口 5173）...
start "活动系统 - 前端 5173" /D "%~dp0frontend" cmd /k "npm run dev"
goto wait_ready

:frontend_running
echo [2/2] 5173 端口已在监听，跳过启动前端（可能已在运行）。

rem ---------- 6. 等待服务就绪并打开浏览器 ----------
:wait_ready
echo.
echo [等待] 正在等待前后端就绪（首次编译/下载依赖可能较慢，最多约 3 分钟）...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; $deadline=(Get-Date).AddSeconds(180); $ok=$false; while(-not $ok -and (Get-Date) -lt $deadline){ try{$b=((Invoke-WebRequest 'http://127.0.0.1:8080/api/public/colleges' -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200)}catch{$b=$false}; try{$f=((Invoke-WebRequest 'http://127.0.0.1:5173/' -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200)}catch{$f=$false}; if($b -and $f){$ok=$true}else{Write-Host -NoNewline '.'; Start-Sleep -Seconds 2} }; Write-Host ''; if($ok){exit 0}else{exit 1}"
if errorlevel 1 goto wait_timeout

echo [完成] 前后端已就绪。
if defined TUNNEL_URL goto open_tunnel
echo 正在打开浏览器...
start "" "http://localhost:5173"
goto done

:open_tunnel
echo 正在打开公网地址（首次打开可能需要几秒）...
"%SystemRoot%\System32\timeout.exe" /t 3 /nobreak >nul
start "" "%TUNNEL_URL%"
goto done

:wait_timeout
echo.
echo [提示] 等待超时：服务可能仍在启动。
echo        请查看「活动系统 - 后端」和「活动系统 - 前端」两个窗口中的日志。
if defined TUNNEL_URL goto timeout_tunnel
echo        也可以稍后手动在浏览器打开 http://localhost:5173
start "" "http://localhost:5173"
goto done

:timeout_tunnel
echo        也可以稍后手动在浏览器打开公网地址：
echo        %TUNNEL_URL%
"%SystemRoot%\System32\timeout.exe" /t 3 /nobreak >nul
start "" "%TUNNEL_URL%"
goto done

rem ---------- 完成 ----------
:done
echo.
echo ============================================================
echo   启动完成
echo ------------------------------------------------------------
echo   前端页面：http://localhost:5173
echo   后端接口：http://localhost:8080
if defined TUNNEL_URL echo   公网地址：%TUNNEL_URL%
if defined TUNNEL_STARTED if not defined TUNNEL_URL echo   公网隧道未就绪：%TUNNEL_FAIL_REASON%
echo   管理员账号：admin / admin123
echo.
if defined TUNNEL_STARTED goto stop_hint_tunnel
echo   停止服务：直接关闭「活动系统 - 后端」和「活动系统 - 前端」两个窗口。
goto stop_hint_end

:stop_hint_tunnel
echo   停止服务：关闭「后端」「前端」「公网隧道」三个窗口。

:stop_hint_end
echo ============================================================
echo.
pause
exit /b 0

rem ---------- 错误处理 ----------
:wrong_dir
echo [错误] 找不到 backend\pom.xml 或 frontend\package.json。
echo        请把本脚本放在项目根目录后再运行。
goto fail

:no_java
echo [错误] 未检测到 Java。请安装 JDK 17 或更高版本，并确保 java 在 PATH 中。
goto fail

:no_node
echo [错误] 未检测到 Node.js / npm。请安装 Node.js 18 或更高版本。
goto fail

:no_local_config
echo [错误] 缺少 backend\application-local.yml（数据库密码等本地配置）。
echo        请先在命令行执行：
echo            copy backend\application-local.yml.example backend\application-local.yml
echo        然后填写 MySQL 密码、JWT 密钥等配置，再重新运行本脚本。
goto fail

:fail
echo.
pause
exit /b 1

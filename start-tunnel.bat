@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion
title 赞赏系统 - Cloudflare 内网穿透
cd /d "%~dp0"

set "PORT=3000"
set "CF=cloudflared.exe"

echo ==========================================
echo    赞赏系统 - 一键内网穿透 (Cloudflare)
echo ==========================================
echo.

rem ---------- 1. 准备 cloudflared ----------
where cloudflared >nul 2>&1
if not errorlevel 1 (
  set "CF=cloudflared"
  goto :cf_ready
)
if exist "%~dp0cloudflared.exe" (
  set "CF=%~dp0cloudflared.exe"
  goto :cf_ready
)

echo [1/3] 未检测到 cloudflared，正在下载（约 20MB）...
echo       来源: GitHub 官方 releases
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $ProgressPreference='SilentlyContinue'; Invoke-WebRequest -Uri 'https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe' -OutFile '%~dp0cloudflared.exe' -UseBasicParsing; exit 0 } catch { exit 1 }"
if errorlevel 1 (
  echo.
  echo [错误] 自动下载失败，请手动下载后放到本目录并重命名为 cloudflared.exe：
  echo   https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe
  echo.
  pause
  exit /b 1
)
set "CF=%~dp0cloudflared.exe"
echo       下载完成
echo.

:cf_ready
rem ---------- 2. 确保本地服务在运行 ----------
echo [2/3] 检查本地服务 127.0.0.1:%PORT% ...
netstat -ano | findstr /C:"LISTENING" | findstr /C:":%PORT%" >nul
if not errorlevel 1 (
  echo       服务已在运行
  goto :start_tunnel
)

echo       服务未启动，正在新窗口启动 server ...
start "赞赏服务" /D "%~dp0server" cmd /k "npm start"

set /a tries=0
:wait_port
timeout /t 1 /nobreak >nul
netstat -ano | findstr /C:"LISTENING" | findstr /C:":%PORT%" >nul
if not errorlevel 1 goto :port_ok
set /a tries+=1
if !tries! lss 25 goto :wait_port

echo.
echo [警告] 等待 25 秒后端口 %PORT% 仍未监听。
echo        请查看「赞赏服务」窗口的报错，处理后再重新运行本脚本。
echo.
pause
exit /b 1

:port_ok
echo       服务已就绪
echo.

:start_tunnel
rem ---------- 3. 启动隧道 ----------
echo [3/3] 启动 Cloudflare 隧道...
echo.
echo   公网地址形如：https://xxxx-xxxx.trycloudflare.com
echo   在下方输出中查找该地址，复制到浏览器即可访问。
echo   按 Ctrl+C 可停止隧道，不会影响本地服务。
echo.

"%CF%" tunnel --url http://127.0.0.1:%PORT% --protocol http2 --no-autoupdate

echo.
echo 隧道已退出。若地址变化，请到管理台「通知设置 - 一键到账」
echo 把 baseUrl 更新为新的公网地址，否则推送中的确认链接会失效。
echo.
pause

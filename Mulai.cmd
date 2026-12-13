@echo off
setlocal
cd /d "%~dp0"
call scripts\node-path.cmd
if errorlevel 1 goto failed
if not exist "tools\Godot_v4.8-stable_win64.exe" goto install
if not exist "tools\ffmpeg.exe" goto install
if not exist "dashboard\dist\index.html" goto install
if not exist "node_modules\ws" goto install
goto start
:install
node.exe scripts\setup.mjs
if errorlevel 1 goto failed
:start
node.exe backend\src\main.ts --game --demo --dashboard
if errorlevel 1 goto failed
exit /b 0
:failed
echo Studio gagal dimulai. Periksa pesan di atas.
pause
exit /b 1

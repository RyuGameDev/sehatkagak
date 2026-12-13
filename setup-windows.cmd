@echo off
setlocal
cd /d "%~dp0"
call scripts\node-path.cmd
if errorlevel 1 exit /b 1
node.exe scripts\setup.mjs
exit /b %errorlevel%

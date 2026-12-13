@echo off
rem Run from the project directory. PATH changes last only for this cmd process.
if exist "tools\node-v24.14.0-win-x64\node.exe" set "PATH=%CD%\tools\node-v24.14.0-win-x64;%PATH%"
node.exe -e "const v=process.versions.node.split('.').map(Number);process.exit(+(v[0]<24||v[0]==24&&v[1]<12))" >nul 2>nul
if not errorlevel 1 exit /b 0
for /d %%D in ("%LOCALAPPDATA%\Author Software\nvm\installs\v2*") do if exist "%%~fD\node.exe" set "PATH=%%~fD;%PATH%"
node.exe -e "const v=process.versions.node.split('.').map(Number);process.exit(+(v[0]<24||v[0]==24&&v[1]<12))" >nul 2>nul
if not errorlevel 1 exit /b 0
if not exist tools mkdir tools
curl.exe -fsSL --retry 3 "https://nodejs.org/dist/v24.14.0/node-v24.14.0-win-x64.zip" -o tools\node-portable.zip
if errorlevel 1 exit /b 1
certutil.exe -hashfile tools\node-portable.zip SHA256 | findstr.exe /i /c:"313fa40c0d7b18575821de8cb17483031fe07d95de5994f6f435f3b345f85c66" >nul
if errorlevel 1 exit /b 1
tar.exe -xf tools\node-portable.zip -C tools
if errorlevel 1 exit /b 1
set "PATH=%CD%\tools\node-v24.14.0-win-x64;%PATH%"
exit /b 0

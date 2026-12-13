param([switch]$NoGame,[switch]$Build,[switch]$NoDemo,[switch]$Demo,[switch]$Dashboard)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (!(Test-Path node_modules) -or !(Test-Path tools/Godot_v4.8-stable_win64.exe)) { & .\setup-windows.ps1 }
. .\scripts\runtime.ps1
if ($Build -or !(Test-Path dashboard/dist/index.html)) {
    npm.cmd run build
    if ($LASTEXITCODE) { throw 'Build gagal' }
}
if ($NoDemo) { $env:DEMO='0' }
$startupOptions = @()
if (!$NoGame) { $startupOptions += '--game' }
if ($Demo) { $startupOptions += '--demo' }
if ($Dashboard) { $startupOptions += '--dashboard' }
node backend/src/main.ts @startupOptions
exit $LASTEXITCODE

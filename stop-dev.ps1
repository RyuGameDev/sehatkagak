$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
. .\scripts\runtime.ps1
node scripts/stop.ts

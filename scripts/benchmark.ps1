param([int]$Seconds=60)
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
. .\scripts\runtime.ps1
node scripts/benchmark.ts $Seconds
exit $LASTEXITCODE

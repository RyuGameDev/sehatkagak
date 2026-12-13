$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
& .\setup-windows.cmd
if ($LASTEXITCODE) { throw 'Setup Windows gagal' }

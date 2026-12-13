$portable = Join-Path $PSScriptRoot '..\tools\node-v24.14.0-win-x64'
if (Test-Path "$portable\node.exe") { $env:Path = "$portable;$env:Path" }
elseif (!(Get-Command npm.cmd -ErrorAction SilentlyContinue)) {
    $nvmFolder = "$env:LOCALAPPDATA\Author Software\nvm\installs"
    $nodeCommand = Get-Command node.exe -ErrorAction SilentlyContinue
    if ($nodeCommand -and $nodeCommand.Source -match '\\nvm\\\.nodejs\\node.exe$') {
        $nvmFolder = Join-Path (Split-Path (Split-Path $nodeCommand.Source -Parent) -Parent) 'installs'
    }
    $nvmPath = Get-ChildItem -LiteralPath $nvmFolder -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^v2[4-9]' } | Sort-Object Name -Descending | Select-Object -First 1
    if ($nvmPath) { $env:Path = "$($nvmPath.FullName);$env:Path" }
}
node -e "const [major,minor]=process.versions.node.split('.').map(Number);if(major<24||major===24&&minor<12)process.exit(1)"
if ($LASTEXITCODE) { throw 'Gunakan Node >=24.12' }

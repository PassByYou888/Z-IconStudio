# Build all Z-IconStudio programs with PascalMake (pmmake).
# Requirements: pmmake.exe and Lazarus/FPC 3.2.2 on PATH (or pass -Pmmake).
param(
  [string]$Pmmake = 'pmmake',
  [switch]$Rebuild
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$script = Join-Path $repo 'pmmake.pms'
$buildArgs = @($script, '--build')
if ($Rebuild) { $buildArgs += '--rebuild' }
Push-Location $repo
try { & $Pmmake @buildArgs; $code = $LASTEXITCODE } finally { Pop-Location }
if ($code -ne 0) { Write-Host ("pmmake failed, exit=" + $code); exit $code }
Write-Host 'build OK: bin\ziconstudio.exe, bin\ziconstudio-cli.exe, bin\ziconstudio-mcp.exe'
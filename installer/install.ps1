# Install Z-IconStudio into a Z-Series suite folder and register it with Z-UpdateCenter.
# Usage:
#   powershell -File installer\install.ps1 -SuiteRoot "<SuiteRoot>"
param(
  [Parameter(Mandatory)][string]$SuiteRoot,
  [string]$PackageDir = ''
)
$ErrorActionPreference = 'Stop'
if ($PackageDir -eq '') { $PackageDir = Split-Path -Parent $PSScriptRoot }
$id = 'z-iconstudio'
$name = 'Z-IconStudio'
$version = '1.0.0'
$target = Join-Path $SuiteRoot ('tools\' + $id)
New-Item -ItemType Directory -Force -Path $target | Out-Null
foreach ($f in @('ziconstudio.exe', 'ziconstudio-cli.exe', 'ziconstudio-mcp.exe')) {
  $src = Join-Path $PackageDir ('bin\' + $f)
  if (-not (Test-Path -LiteralPath $src)) { throw "Missing package binary: $src" }
  Copy-Item -LiteralPath $src -Destination (Join-Path $target $f) -Force
}
foreach ($doc in @('README.md', 'README_en.md', 'LICENSE', 'CHANGELOG.md', 'PLATFORM_COMPATIBILITY.md', 'llms.txt')) {
  $src = Join-Path $PackageDir $doc
  if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $target $doc) -Force }
}
if (Test-Path -LiteralPath (Join-Path $PackageDir 'docs')) {
  Copy-Item -LiteralPath (Join-Path $PackageDir 'docs') -Destination (Join-Path $target 'docs') -Recurse -Force
}
if (Test-Path -LiteralPath (Join-Path $PackageDir 'examples')) {
  Copy-Item -LiteralPath (Join-Path $PackageDir 'examples') -Destination (Join-Path $target 'examples') -Recurse -Force
}
& (Join-Path $PSScriptRoot 'register_tool.ps1') -SuiteRoot $SuiteRoot -Id $id -Name $name -Version $version -InstallDir ('tools\' + $id)
Write-Host "Installed $name $version to $target"

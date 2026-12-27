# Build the portable release package for Z-IconStudio.
# Output: release/dist/Z-IconStudio-2.0.0-win64.zip (+ SHA-256 and byte size)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$version = '2.0.0'
$stage = Join-Path $env:TEMP ('Z-IconStudio-stage\Z-IconStudio-' + $version + '-win64')
$dist = Join-Path $repo 'release\dist'
$zip = Join-Path $dist ('Z-IconStudio-' + $version + '-win64.zip')
if (Test-Path -LiteralPath $stage) { Remove-Item -Recurse -Force -LiteralPath $stage }
New-Item -ItemType Directory -Force -Path $stage, $dist | Out-Null
foreach ($exe in @('ziconstudio.exe','ziconstudio-cli.exe','ziconstudio-mcp.exe')) {
  $src = Join-Path $repo ('bin\' + $exe)
  if (-not (Test-Path -LiteralPath $src)) { throw "Missing build output: $src (run scripts\build.ps1 first)" }
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'bin') | Out-Null
  Copy-Item -LiteralPath $src -Destination (Join-Path $stage ('bin\' + $exe)) -Force
}
foreach ($dir in @('src','cli','mcp','scripts','docs','assets','examples','installer')) {
  $src = Join-Path $repo $dir
  if (Test-Path -LiteralPath $src) {
    Copy-Item -LiteralPath $src -Destination (Join-Path $stage $dir) -Recurse -Force
  }
}
foreach ($f in @('pmmake.pms','README.md','README_en.md','LICENSE','CHANGELOG.md','PLATFORM_COMPATIBILITY.md','THIRD_PARTY_NOTICES.md','llms.txt','.gitignore')) {
  $src = Join-Path $repo $f
  if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $stage $f) -Force }
}
$catalog = Join-Path $repo 'release\catalog.json'
if (Test-Path -LiteralPath $catalog) {
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'release') | Out-Null
  Copy-Item -LiteralPath $catalog -Destination (Join-Path $stage 'release\catalog.json') -Force
}
# Remove local build residue and capture logs from the package.
Get-ChildItem -LiteralPath $stage -Recurse -Directory | Where-Object { $_.Name -eq 'Temp' } | Remove-Item -Recurse -Force
Get-ChildItem -LiteralPath $stage -Recurse -File | Where-Object { $_.Extension -in @('.log','.a') } | Remove-Item -Force
# Remove build residue from staged source folders.
Get-ChildItem -LiteralPath $stage -Recurse -File | Where-Object { $_.Extension -in @('.o','.ppu','.compiled','.lps') } | Remove-Item -Force
$stagedFiles = @(Get-ChildItem -LiteralPath $stage -Recurse -File)
if ($stagedFiles.Count -lt 50) { throw ("Staging looks incomplete: only " + $stagedFiles.Count + " files") }
foreach ($exe in @('ziconstudio.exe','ziconstudio-cli.exe','ziconstudio-mcp.exe')) {
  if (-not (Test-Path -LiteralPath (Join-Path $stage ('bin\' + $exe)))) { throw "Staged exe missing: $exe" }
}
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
$item = Get-Item -LiteralPath $zip
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLowerInvariant()
Write-Host ("ZIP: {0}" -f $zip)
Write-Host ("SIZE: {0}" -f $item.Length)
Write-Host ("SHA256: {0}" -f $hash)
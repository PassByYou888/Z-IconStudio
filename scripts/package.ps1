# Build the portable release package for Z-IconStudio.
# Output: release/dist/Z-IconStudio-2.3.0-win64.zip (+ SHA-256 and byte size)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$version = '2.3.0'
$stage = Join-Path $env:TEMP ('Z-IconStudio-stage\Z-IconStudio-' + $version + '-win64')
$dist = Join-Path $repo 'release\dist'
$zip = Join-Path $dist ('Z-IconStudio-' + $version + '-win64.zip')
if (Test-Path -LiteralPath $stage) { Remove-Item -Recurse -Force -LiteralPath $stage }
New-Item -ItemType Directory -Force -Path $stage, $dist | Out-Null
$requiredBin = @(
  'ziconstudio.exe',
  'ziconstudio-cli.exe',
  'ziconstudio-mcp.exe',
  'ziconstudio-shotcut-bridge.exe',
  'LingoFuse64.dll',
  'z_ipc_64.dll',
  'mimalloc64.dll',
  'mimalloc-redirect.dll'
)
New-Item -ItemType Directory -Force -Path (Join-Path $stage 'bin') | Out-Null
foreach ($name in $requiredBin) {
  $src = Join-Path $repo ('bin\' + $name)
  if (-not (Test-Path -LiteralPath $src)) { throw "Missing build output: $src (run scripts\build.ps1 first)" }
  Copy-Item -LiteralPath $src -Destination (Join-Path $stage ('bin\' + $name)) -Force
}
foreach ($dir in @('src','cli','mcp','tools','tests','scripts','docs','assets','examples','installer')) {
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
# Remove build residue and test metadata from staged folders.
Get-ChildItem -LiteralPath $stage -Recurse -File | Where-Object { $_.Extension -in @('.o','.ppu','.compiled','.lps') } | Remove-Item -Force
Get-ChildItem -LiteralPath $stage -Recurse -File | Where-Object { $_.Name -like '*.meta.json' -or $_.Name -like '*_paintfe_*' -or $_.Name -like '*_shotcut_*' } | Remove-Item -Force
$stagedFiles = @(Get-ChildItem -LiteralPath $stage -Recurse -File)
if ($stagedFiles.Count -lt 70) { throw ("Staging looks incomplete: only " + $stagedFiles.Count + " files") }
foreach ($name in $requiredBin) {
  if (-not (Test-Path -LiteralPath (Join-Path $stage ('bin\' + $name)))) { throw "Staged binary missing: $name" }
}
foreach ($rel in @(
  'examples\sample-videos\app_demo.mp4',
  'examples\sample-videos\motion_preview.mp4',
  'assets\screenshots\01_main_light.png',
  'assets\screenshots\09_video_light.png',
  'assets\screenshots\10_video_dark.png',
  'assets\screenshots\11_ai_dialog_light.png',
  'assets\screenshots\12_ai_dialog_dark.png',
  'assets\screenshots\13_ai_success_light.png',
  'assets\screenshots\14_ai_generated_main.png',
  'assets\screenshots\15_format_convert_light.png',
  'assets\screenshots\16_format_convert_dark.png',
  'assets\screenshots\17_classify_ai_light.png',
  'assets\screenshots\18_classify_ai_dark.png',
  'assets\screenshots\19_classify_wide_dark.png',
  'assets\screenshots\20_classify_min_dark.png',
  'src\Z.Learn.IconClassify.pas',
  'src\Z.IconStudio.Classify.pas',
  'tests\fake_zsd_server.py',
  'tests\fixtures\raw_black_icon.png',
  'docs\CLI.md',
  'docs\MCP_API.md'
)) {
  if (-not (Test-Path -LiteralPath (Join-Path $stage $rel))) { throw "Staged file missing: $rel" }
}
$shotCount = @(Get-ChildItem -LiteralPath (Join-Path $stage 'assets\screenshots') -Filter '*.png').Count
if ($shotCount -ne 20) { throw ("Expected 20 screenshots, found " + $shotCount) }
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
$item = Get-Item -LiteralPath $zip
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLowerInvariant()
Write-Host ("ZIP: {0}" -f $zip)
Write-Host ("SIZE: {0}" -f $item.Length)
Write-Host ("SHA256: {0}" -f $hash)
Write-Host ("FILES: {0}" -f $stagedFiles.Count)

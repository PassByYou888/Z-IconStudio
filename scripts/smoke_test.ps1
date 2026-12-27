# Smoke and end-to-end checks for Z-IconStudio v2.1 (run after scripts\build.ps1).
# Checks CLI JSON commands, imaging pipeline, folder scan, video assets,
# PaintFE host-return contract (fake editor), MediaStudio --play launch (fake),
# Shotcut bridge guard, and MCP stdio tools (19 tools).
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $repo 'bin'
$cli = Join-Path $bin 'ziconstudio-cli.exe'
$mcp = Join-Path $bin 'ziconstudio-mcp.exe'
$icons = Join-Path $repo 'examples\icons'
$samples = Join-Path $repo 'examples\sample-icons'
$videos = Join-Path $repo 'examples\sample-videos'
$tmp = Join-Path $env:TEMP 'ziconstudio-smoke-v21'
if (Test-Path -LiteralPath $tmp) { Remove-Item -Recurse -Force -LiteralPath $tmp }
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$fail = 0
function Assert-True($cond, $name) {
  if ($cond) { Write-Host ("PASS " + $name) } else { Write-Host ("FAIL " + $name); $script:fail++ }
}
function Invoke-Cli([string]$argLine) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $cli
  $psi.Arguments = $argLine
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.UseShellExecute = $false
  $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
  $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
  foreach ($k in @('ZICONSTUDIO_MEDIASTUDIO_EXE','ZICONSTUDIO_PAINTFE_EXE','FAKE_PAINTFE_CANCEL','ZICONSTUDIO_FAKE_MEDIA_LOG')) {
    $v = [Environment]::GetEnvironmentVariable($k)
    if ([string]::IsNullOrEmpty($v)) { if ($psi.EnvironmentVariables.ContainsKey($k)) { $psi.EnvironmentVariables.Remove($k) } }
    else { $psi.EnvironmentVariables[$k] = $v }
  }
  $p = [Diagnostics.Process]::Start($psi)
  $out = $p.StandardOutput.ReadToEnd()
  $err = $p.StandardError.ReadToEnd()
  $p.WaitForExit()
  if ($err) { Write-Host $err }
  return $out
}
if (-not (Test-Path $cli)) { Write-Host "missing $cli"; exit 2 }
if (-not (Test-Path $mcp)) { Write-Host "missing $mcp"; exit 2 }

$j = (Invoke-Cli 'selfcheck --json') | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.status -eq 'PASS' -and @($j.checks).Count -eq 5) 'cli selfcheck PASS (5 checks)'

$j = (Invoke-Cli 'capabilities --json') | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.name -eq 'Z-IconStudio' -and $j.version -eq '2.1.0') 'cli capabilities v2.1.0'
Assert-True (@($j.cliCommands).Count -eq 19 -and @($j.mcpTools).Count -eq 19) 'cli capabilities 19 commands / 19 mcp tools'

$j = (Invoke-Cli 'integrations --json') | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.version -eq '2.1.0' -and ($null -ne $j.integrations.paintfe) -and ($null -ne $j.integrations.shotcut) -and ($null -ne $j.integrations.mediastudio)) 'cli integrations status contract'

$j = (Invoke-Cli 'list --category=导航 --format=SVG --json') | ConvertFrom-Json
Assert-True ($j.count -eq 3 -and $j.total -eq 3) 'cli list 导航 SVG = 3'

$j = (Invoke-Cli 'search arrow --json') | ConvertFrom-Json
Assert-True ($j.count -eq 2 -and $j.assets[0].title -ne '') 'cli search arrow = 2 with UTF-8 title'

$j = (Invoke-Cli 'inspect home --json') | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.found -eq $true -and $j.asset.category -eq '导航') 'cli inspect built-in home'

$j = (Invoke-Cli ('scan "' + $icons + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.count -eq 3) 'cli scan examples/icons = 3'

$j = (Invoke-Cli ('scan "' + $samples + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.count -eq 31 -and $j.total -eq 31) 'cli scan sample-icons = 31'

$j = (Invoke-Cli ('scan "' + $videos + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.count -eq 2 -and $j.assets[0].kind -eq 'video' -and $j.assets[0].format -eq 'MP4') 'cli scan sample-videos = 2 video assets'

$sampleVid = Join-Path $videos 'app_demo.mp4'
$j = (Invoke-Cli ('inspect "' + $sampleVid + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.found -eq $true -and $j.asset.kind -eq 'video') 'cli inspect external mp4 video'

$logo = Join-Path $icons 'brand\logo.png'
$j = (Invoke-Cli ('inspect "' + $logo + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.found -eq $true -and $j.asset.format -eq 'PNG') 'cli inspect external png'

$png = Join-Path $samples 'app\zeditor.png'
$j = (Invoke-Cli ('info "' + $png + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.info.format -eq 'PNG' -and $j.info.width -eq 256 -and $j.info.height -eq 256) 'cli info PNG 256x256'

$icoOut = Join-Path $tmp 'zeditor.ico'
$j = (Invoke-Cli ('compile-ico "' + $png + '" "' + $icoOut + '" 16,24,32,48,64,128,256 fit --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and @($j.sizes).Count -eq 7 -and (Test-Path $icoOut)) 'cli compile-ico 7 sizes'
$j = (Invoke-Cli ('info "' + $icoOut + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.info.format -eq 'ICO' -and $j.info.layers -eq 7) 'cli info ICO 7 layers'

$extractDir = Join-Path $tmp 'ico-layers'
$j = (Invoke-Cli ('extract-ico "' + $icoOut + '" "' + $extractDir + '" --json')) | ConvertFrom-Json
$layerFiles = @(Get-ChildItem -LiteralPath $extractDir -Filter '*.png' -ErrorAction SilentlyContinue)
Assert-True ($j.ok -eq $true -and $layerFiles.Count -eq 7) 'cli extract-ico 7 PNG layers'

$jpgOut = Join-Path $tmp 'zeditor.jpg'
$j = (Invoke-Cli ('convert "' + $png + '" "' + $jpgOut + '" jpg 92 --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and (Test-Path $jpgOut)) 'cli convert PNG -> JPG'

$resOut = Join-Path $tmp 'zeditor-64.png'
$j = (Invoke-Cli ('resize "' + $png + '" "' + $resOut + '" --width=64 --height=64 --mode=bilinear --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and (Test-Path $resOut)) 'cli resize -> 64x64'

$cropOut = Join-Path $tmp 'zeditor-crop.png'
$j = (Invoke-Cli ('crop "' + $png + '" "' + $cropOut + '" --x=0 --y=0 --width=128 --height=128 --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and (Test-Path $cropOut)) 'cli crop 128x128'

$batchDir = Join-Path $tmp 'batch'
$j = (Invoke-Cli ('batch "' + $samples + '" --out="' + $batchDir + '" --format=PNG --quality=92 --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.converted -eq 31) 'cli batch sample-icons -> 31 PNG'

$batchVidDir = Join-Path $tmp 'batch-videos'
$j = (Invoke-Cli ('batch "' + $videos + '" --out="' + $batchVidDir + '" --format=PNG --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.converted -eq 0 -and $j.failed -eq 0) 'cli batch skips video assets'

$tmpCatalog = Join-Path $repo 'Temp\smoke-catalog.json'
$j = (Invoke-Cli ('export "' + $tmpCatalog + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.exported -eq 20 -and (Test-Path $tmpCatalog)) 'cli export catalog 20'

# --- Integration checks using test-only fake helper executables ---
$fpc = Join-Path $env:SystemDrive 'lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe'
if (-not (Test-Path -LiteralPath $fpc)) { $fpc = 'fpc' }
Push-Location $tmp
try {
  & $fpc -O2 -o"$tmp\fake_paintfe.exe" (Join-Path $repo 'tests\fake_paintfe.lpr') *> (Join-Path $tmp 'fpc_fake_paintfe.log')
  & $fpc -O2 -o"$tmp\fake_mediastudio.exe" (Join-Path $repo 'tests\fake_mediastudio.lpr') *> (Join-Path $tmp 'fpc_fake_media.log')
} finally { Pop-Location }
$fakePaint = Join-Path $tmp 'fake_paintfe.exe'
$fakeMedia = Join-Path $tmp 'fake_mediastudio.exe'
Assert-True ((Test-Path $fakePaint) -and (Test-Path $fakeMedia)) 'test helpers compiled'

$env:ZICONSTUDIO_PAINTFE_EXE = $fakePaint
$pfOut = Join-Path $tmp 'paintfe-result.png'
$j = (Invoke-Cli ('paintfe-edit "' + $png + '" --output="' + $pfOut + '" --format=png --quality=92 --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.status -eq 'ok' -and $j.width -eq 1 -and (Test-Path $pfOut)) 'paintfe-edit host-return success'

$env:FAKE_PAINTFE_CANCEL = '1'
$j = (Invoke-Cli ('paintfe-edit "' + $png + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $false -and $j.cancelled -eq $true -and $j.status -eq 'cancelled') 'paintfe-edit cancel preserves original'
Get-ChildItem -LiteralPath (Join-Path $samples 'app') -Filter '*_paintfe_*' -ErrorAction SilentlyContinue | Remove-Item -Force
Remove-Item Env:\FAKE_PAINTFE_CANCEL -ErrorAction SilentlyContinue
$env:ZICONSTUDIO_PAINTFE_EXE = ''
$j = (Invoke-Cli ('paintfe-edit "' + $sampleVid + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $false -and $j.error -eq 'unsupported_image_type') 'paintfe-edit rejects video'
Remove-Item Env:\ZICONSTUDIO_PAINTFE_EXE -ErrorAction SilentlyContinue

$mediaLog = Join-Path $tmp 'fake_media_args.log'
$env:ZICONSTUDIO_MEDIASTUDIO_EXE = $fakeMedia
$env:ZICONSTUDIO_FAKE_MEDIA_LOG = $mediaLog
$j = (Invoke-Cli ('play-video "' + $sampleVid + '" --json')) | ConvertFrom-Json
Start-Sleep -Milliseconds 900
$recorded = if (Test-Path $mediaLog) { (Get-Content -LiteralPath $mediaLog -Raw).Trim() } else { '' }
Assert-True ($j.ok -eq $true -and $recorded -eq ('--play=' + (Resolve-Path $sampleVid).Path)) 'play-video launches Z-MediaStudio with --play=<file>'
$j = (Invoke-Cli ('play-video "' + $png + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $false -and $j.error -eq 'not_video') 'play-video rejects image'
Remove-Item Env:\ZICONSTUDIO_MEDIASTUDIO_EXE -ErrorAction SilentlyContinue
Remove-Item Env:\ZICONSTUDIO_FAKE_MEDIA_LOG -ErrorAction SilentlyContinue

$j = (Invoke-Cli ('shotcut-edit "' + $png + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $false -and $j.error -eq 'not_video') 'shotcut-edit rejects image before launching editor'

$escIcons = ($samples -replace '\\','\\')
$escPng = ($png -replace '\\','\\')
$escVideos = ($videos -replace '\\','\\')
$lines = @(
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke","version":"2.1.0"}}}',
  '{"jsonrpc":"2.0","method":"notifications/initialized"}',
  '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"iconstudio_selfcheck","arguments":{}}}',
  '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"iconstudio_search_assets","arguments":{"query":"arrow"}}}',
  ('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"' + $escIcons + '"}}}'),
  ('{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"iconstudio_image_info","arguments":{"path":"' + $escPng + '"}}}'),
  '{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"iconstudio_integration_status","arguments":{}}}',
  ('{"jsonrpc":"2.0","id":8,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"' + $escVideos + '"}}}')
)
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $mcp
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.UseShellExecute = $false
$psi.StandardOutputEncoding = [Text.Encoding]::UTF8
$psi.StandardErrorEncoding = [Text.Encoding]::UTF8
$p = [Diagnostics.Process]::Start($psi)
$p.StandardInput.Write(($lines -join "`n") + "`n")
$p.StandardInput.Close()
$mcpOut = $p.StandardOutput.ReadToEnd()
$mcpErr = $p.StandardError.ReadToEnd()
$p.WaitForExit()
if ($mcpErr) { Write-Host $mcpErr }
$resp = @{}
foreach ($line in ($mcpOut -split "`n")) {
  if ($line.Trim() -eq '') { continue }
  $o = $line | ConvertFrom-Json
  if ($null -ne $o.id) { $resp[[string]$o.id] = $o }
}
Assert-True ($p.ExitCode -eq 0 -and $resp.ContainsKey('1') -and $resp['1'].result.serverInfo.name -eq 'ziconstudio-mcp') 'mcp initialize'
Assert-True ($resp.ContainsKey('2') -and @($resp['2'].result.tools).Count -eq 19) 'mcp tools/list = 19'
$j3 = $resp['3'].result.content[0].text | ConvertFrom-Json
Assert-True ($j3.ok -eq $true -and $j3.status -eq 'PASS') 'mcp iconstudio_selfcheck PASS'
$j4 = $resp['4'].result.content[0].text | ConvertFrom-Json
Assert-True ($j4.count -eq 2) 'mcp iconstudio_search_assets arrow = 2'
$j5 = $resp['5'].result.content[0].text | ConvertFrom-Json
Assert-True ($j5.ok -eq $true -and $j5.count -eq 31) 'mcp iconstudio_scan_library = 31'
$j6 = $resp['6'].result.content[0].text | ConvertFrom-Json
Assert-True ($j6.ok -eq $true -and $j6.info.width -eq 256) 'mcp iconstudio_image_info PNG 256'
$j7 = $resp['7'].result.content[0].text | ConvertFrom-Json
Assert-True ($j7.ok -eq $true -and $j7.version -eq '2.1.0' -and ($null -ne $j7.integrations.paintfe)) 'mcp iconstudio_integration_status'
$j8 = $resp['8'].result.content[0].text | ConvertFrom-Json
Assert-True ($j8.ok -eq $true -and $j8.count -eq 2 -and $j8.assets[0].kind -eq 'video') 'mcp iconstudio_scan_library videos = 2'

if ($fail -gt 0) { Write-Host ("SMOKE FAILED: " + $fail); exit 1 }
Write-Host 'ALL SMOKE TESTS PASS'
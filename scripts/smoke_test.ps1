# Smoke and end-to-end checks for Z-IconStudio v2.2 (run after pmmake build).
# Checks CLI JSON commands, imaging pipeline, folder scan, video assets, chroma-key,
# PaintFE host-return contract (fake editor), MediaStudio --play launch (fake),
# Shotcut bridge guard, zSD Studio AI icon generation via a fake HTTP API (prompt template,
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $repo 'bin'
$cli = Join-Path $bin 'ziconstudio-cli.exe'
$mcp = Join-Path $bin 'ziconstudio-mcp.exe'
$icons = Join-Path $repo 'examples\icons'
$samples = Join-Path $repo 'examples\sample-icons'
$videos = Join-Path $repo 'examples\sample-videos'
$tmp = Join-Path $env:TEMP 'ziconstudio-smoke-v22'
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
Assert-True ($j.ok -eq $true -and $j.status -eq 'PASS' -and @($j.checks).Count -eq 8) 'cli selfcheck PASS (8 checks)'

$j = (Invoke-Cli 'capabilities --json') | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.name -eq 'Z-IconStudio' -and $j.version -eq '2.3.0') 'cli capabilities v2.3.0'
Assert-True (@($j.cliCommands).Count -eq 23 -and @($j.mcpTools).Count -eq 23) 'cli capabilities 23 commands / 23 mcp tools'

$j = (Invoke-Cli 'integrations --json') | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.version -eq '2.3.0' -and ($null -ne $j.integrations.paintfe) -and ($null -ne $j.integrations.shotcut) -and ($null -ne $j.integrations.mediastudio) -and ($null -ne $j.integrations.sdstudio)) 'cli integrations status contract (incl. sdstudio)'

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

# --- zSD Studio (SD.Cpp Studio) HTTP client + prompt + chroma-key checks ---
$fixture = Join-Path $repo 'tests\fixtures\raw_black_icon.png'
$fakeScript = Join-Path $repo 'tests\fake_zsd_server.py'
$pyCmd = Get-Command python -ErrorAction SilentlyContinue
Assert-True ($null -ne $pyCmd -and (Test-Path -LiteralPath $fixture) -and (Test-Path -LiteralPath $fakeScript)) 'SD fake test prerequisites (python + fixture)'

$jobRecord = Join-Path $tmp 'fake_job_body.json'
$fakeProc = $null
$fakeProc2 = $null
$fakeProc3 = $null
if ($null -ne $pyCmd) {
  $fakeProc = Start-Process -FilePath $pyCmd.Source -ArgumentList ('"' + $fakeScript + '" --port 18799 --record "' + $jobRecord + '"') -WindowStyle Hidden -PassThru
  $fakeProc2 = Start-Process -FilePath $pyCmd.Source -ArgumentList ('"' + $fakeScript + '" --port 18797 --token smoke-secret') -WindowStyle Hidden -PassThru
  $fakeProc3 = Start-Process -FilePath $pyCmd.Source -ArgumentList ('"' + $fakeScript + '" --port 18796 --fail-job') -WindowStyle Hidden -PassThru
  Start-Sleep -Milliseconds 1000
}
try {
  $apiBase = 'http://127.0.0.1:18799'
  $apiAuth = 'http://127.0.0.1:18797'
  $apiFail = 'http://127.0.0.1:18796'
  $apiDown = 'http://127.0.0.1:18798'

  $j = (Invoke-Cli ('sd-status --api-url=' + $apiBase + ' --timeout-ms=1500 --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $true -and $j.reachable -eq $true -and $j.health.service -eq 'zSDStudio' -and $j.exeExists -eq $true -and @($j.models).Count -ge 6 -and @($j.styles).Count -eq 4) 'sd-status probes fake zSD Studio API + exe resolution + presets'

  $sdOutDir = Join-Path $tmp 'sd-out'
  $j = (Invoke-Cli ('sd-generate-icon "cute robot head" --style=glass --model=sd-turbo --width=512 --height=512 --steps=4 --cfg=1.0 --seed=4242 --api-url=' + $apiBase + ' --no-autostart --outdir="' + $sdOutDir + '" --name=robot_icon --icon-size=256 --keep-raw --json')) | ConvertFrom-Json
  $sdOutPath = if ($j.output) { $j.output.path } else { '' }
  $sdRawPath = if ($j.rawPath) { $j.rawPath } else { '' }
  Assert-True ($j.ok -eq $true -and $j.action -eq 'generate_icon' -and $j.transparent -eq $true -and $j.output.width -eq 256 -and $j.output.height -eq 256 -and (Test-Path -LiteralPath $sdOutPath) -and (Test-Path -LiteralPath $sdRawPath)) 'sd-generate-icon returns 256 transparent PNG + keeps raw master'
  Assert-True ($j.key.removedPixels -gt 40000 -and $j.key.semiTransparentPixels -gt 0 -and $j.key.color -eq '#000000' -and $j.job.model -eq 'sd-turbo' -and $j.job.seed -eq 4242) 'sd-generate-icon chroma-key stats + job metadata'
  Assert-True ($j.prompt -like '*pure solid black background (#000000)*' -and $j.prompt -like '*no text*' -and $j.prompt -like '*single centered icon*' -and $j.negativePrompt -like '*watermark*') 'icon prompt/negative template forces black bg, centered single icon, no text'
  $jobBody = (Get-Content -LiteralPath $jobRecord -Raw -Encoding UTF8) | ConvertFrom-Json
  Assert-True ($jobBody.model -eq 'sd-turbo' -and $jobBody.width -eq 512 -and $jobBody.height -eq 512 -and $jobBody.steps -eq 4 -and $jobBody.cfg_scale -eq 1 -and $jobBody.seed -eq 4242 -and $jobBody.count -eq 1 -and $jobBody.prompt -like '*pure solid black background*') 'zSD /v1/jobs request body contract'
  Add-Type -AssemblyName System.Drawing
  $bmp = New-Object System.Drawing.Bitmap $sdOutPath
  $cornerA = $bmp.GetPixel(0, 0).A
  $centerA = $bmp.GetPixel(128, 128).A
  $bmp.Dispose()
  Assert-True ($cornerA -eq 0 -and $centerA -eq 255) 'generated icon PNG has transparent background and opaque subject pixels'

  $j = (Invoke-Cli ('sd-generate-icon "shield" --api-url=' + $apiBase + ' --no-autostart --outdir="' + $sdOutDir + '" --name=opaque_icon --no-key --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $true -and $j.transparent -eq $false -and $null -eq $j.key -and (Test-Path -LiteralPath $j.output.path)) 'sd-generate-icon --no-key keeps black-background master'

  $j = (Invoke-Cli ('sd-generate-icon "robot" --api-url=' + $apiAuth + ' --no-autostart --outdir="' + $sdOutDir + '" --name=auth_fail --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $false -and $j.errorCode -eq 502 -and ($j.error -eq 'sd_job_rejected' -or $j.error -eq 'sd_request_failed') -and $j.httpStatus -eq 401) 'sd-generate-icon without token is rejected with HTTP 401'
  $j = (Invoke-Cli ('sd-generate-icon "robot" --api-url=' + $apiAuth + ' --api-token=smoke-secret --no-autostart --outdir="' + $sdOutDir + '" --name=auth_ok --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $true -and (Test-Path -LiteralPath $j.output.path)) 'sd-generate-icon with --api-token succeeds'

  $j = (Invoke-Cli ('sd-generate-icon "robot" --api-url=' + $apiFail + ' --no-autostart --outdir="' + $sdOutDir + '" --name=fail_job --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $false -and $j.error -eq 'sd_job_failed' -and $j.jobStatus -eq 'failed' -and $j.message -like '*fake model failure*') 'sd-generate-icon surfaces failed diffusion job'

  $j = (Invoke-Cli ('sd-generate-icon "robot" --api-url=' + $apiDown + ' --no-autostart --outdir="' + $sdOutDir + '" --name=down --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $false -and $j.error -eq 'sd_service_unavailable' -and $j.errorCode -eq 503) 'sd-generate-icon reports unavailable API when auto-start disabled'

  $keyOut = Join-Path $tmp 'chroma_global.png'
  $j = (Invoke-Cli ('chroma-key "' + $fixture + '" "' + $keyOut + '" --color=#000000 --tolerance=16 --softness=48 --mode=global --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $true -and $j.width -eq 256 -and $j.hasAlpha -eq $true -and $j.removedPixels -gt 40000 -and $j.semiTransparentPixels -gt 0 -and (Test-Path -LiteralPath $keyOut)) 'chroma-key global black -> transparent PNG'
  $bmp = New-Object System.Drawing.Bitmap $keyOut
  $cornerA = $bmp.GetPixel(0, 0).A
  $centerA = $bmp.GetPixel(128, 128).A
  $bmp.Dispose()
  Assert-True ($cornerA -eq 0 -and $centerA -eq 255) 'chroma-key PNG pixel alpha: corner 0, center 255'

  $keyEdge = Join-Path $tmp 'chroma_edge.png'
  $j = (Invoke-Cli ('chroma-key "' + $fixture + '" "' + $keyEdge + '" --mode=edge --no-decontaminate --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $true -and $j.mode -eq 'edge' -and $j.decontaminate -eq $false -and (Test-Path -LiteralPath $keyEdge)) 'chroma-key edge mode + --no-decontaminate'

  $j = (Invoke-Cli ('chroma-key "' + $fixture + '" "' + (Join-Path $tmp 'bad.jpg') + '" --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $false -and $j.error -eq 'png_output_required') 'chroma-key rejects non-PNG output'
  $j = (Invoke-Cli ('chroma-key "' + (Join-Path $tmp 'missing.png') + '" --json')) | ConvertFrom-Json
  Assert-True ($j.ok -eq $false -and $j.error -eq 'source_not_found') 'chroma-key rejects missing source'
} finally {
  foreach ($proc in @($fakeProc, $fakeProc2, $fakeProc3)) {
    if ($null -ne $proc) { try { if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } } catch {} }
  }
}
$mcpProc = $null
if ($null -ne $pyCmd) {
  $mcpProc = Start-Process -FilePath $pyCmd.Source -ArgumentList ('"' + $fakeScript + '" --port 18795') -WindowStyle Hidden -PassThru
  Start-Sleep -Milliseconds 900
}
$escIcons = ($samples -replace '\\','\\')
$escPng = ($png -replace '\\','\\')
$escVideos = ($videos -replace '\\','\\')
$escFixture = ($fixture -replace '\\','\\')
$escMcpChroma = ((Join-Path $tmp 'mcp_chroma.png') -replace '\\','\\')
$escMcpOutDir = ((Join-Path $tmp 'mcp-sd') -replace '\\','\\')
$lines = @(
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke","version":"2.3.0"}}}',
  '{"jsonrpc":"2.0","method":"notifications/initialized"}',
  '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"iconstudio_selfcheck","arguments":{}}}',
  '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"iconstudio_search_assets","arguments":{"query":"arrow"}}}',
  ('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"' + $escIcons + '"}}}'),
  ('{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"iconstudio_image_info","arguments":{"path":"' + $escPng + '"}}}'),
  '{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"iconstudio_integration_status","arguments":{}}}',
  ('{"jsonrpc":"2.0","id":8,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"' + $escVideos + '"}}}'),
  '{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"iconstudio_sd_status","arguments":{"api_url":"http://127.0.0.1:18795","timeout_ms":1500}}}',
  ('{"jsonrpc":"2.0","id":10,"method":"tools/call","params":{"name":"iconstudio_chroma_key","arguments":{"src":"' + $escFixture + '","dst":"' + $escMcpChroma + '","mode":"global","color":"#000000","tolerance":16,"softness":48,"decontaminate":true}}}'),
  ('{"jsonrpc":"2.0","id":11,"method":"tools/call","params":{"name":"iconstudio_generate_icon","arguments":{"prompt":"cute robot head","style":"flat","model":"sd-turbo","api_url":"http://127.0.0.1:18795","auto_start":false,"outdir":"' + $escMcpOutDir + '","name":"mcp_icon","icon_size":128,"keep_raw":true,"tolerance":16,"softness":48}}}'),
  ('{"jsonrpc":"2.0","id":12,"method":"tools/call","params":{"name":"iconstudio_classify","arguments":{"path":"' + $escPng + '"}}}')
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
if ($null -ne $mcpProc) { try { if (-not $mcpProc.HasExited) { Stop-Process -Id $mcpProc.Id -Force -ErrorAction SilentlyContinue } } catch {} }
$resp = @{}
foreach ($line in ($mcpOut -split "`n")) {
  if ($line.Trim() -eq '') { continue }
  $o = $line | ConvertFrom-Json
  if ($null -ne $o.id) { $resp[[string]$o.id] = $o }
}
Assert-True ($p.ExitCode -eq 0 -and $resp.ContainsKey('1') -and $resp['1'].result.serverInfo.name -eq 'ziconstudio-mcp') 'mcp initialize'
Assert-True ($resp.ContainsKey('2') -and @($resp['2'].result.tools).Count -eq 23) 'mcp tools/list = 23'
$j3 = $resp['3'].result.content[0].text | ConvertFrom-Json
Assert-True ($j3.ok -eq $true -and $j3.status -eq 'PASS' -and @($j3.checks).Count -eq 8) 'mcp iconstudio_selfcheck PASS (8 checks)'
$j4 = $resp['4'].result.content[0].text | ConvertFrom-Json
Assert-True ($j4.count -eq 2) 'mcp iconstudio_search_assets arrow = 2'
$j5 = $resp['5'].result.content[0].text | ConvertFrom-Json
Assert-True ($j5.ok -eq $true -and $j5.count -eq 31) 'mcp iconstudio_scan_library = 31'
$j6 = $resp['6'].result.content[0].text | ConvertFrom-Json
Assert-True ($j6.ok -eq $true -and $j6.info.width -eq 256) 'mcp iconstudio_image_info PNG 256'
$j7 = $resp['7'].result.content[0].text | ConvertFrom-Json
Assert-True ($j7.ok -eq $true -and $j7.version -eq '2.3.0' -and ($null -ne $j7.integrations.paintfe) -and ($null -ne $j7.integrations.sdstudio)) 'mcp iconstudio_integration_status (incl. sdstudio)'
$j8 = $resp['8'].result.content[0].text | ConvertFrom-Json
Assert-True ($j8.ok -eq $true -and $j8.count -eq 2 -and $j8.assets[0].kind -eq 'video') 'mcp iconstudio_scan_library videos = 2'
$j9 = $resp['9'].result.content[0].text | ConvertFrom-Json
Assert-True ($j9.ok -eq $true -and $j9.reachable -eq $true -and $j9.health.service -eq 'zSDStudio') 'mcp iconstudio_sd_status'
$j10 = $resp['10'].result.content[0].text | ConvertFrom-Json
Assert-True ($j10.ok -eq $true -and $j10.hasAlpha -eq $true -and $j10.removedPixels -gt 40000 -and (Test-Path -LiteralPath $j10.output)) 'mcp iconstudio_chroma_key'
$j11 = $resp['11'].result.content[0].text | ConvertFrom-Json
Assert-True ($j11.ok -eq $true -and $j11.transparent -eq $true -and $j11.output.width -eq 128 -and $j11.output.height -eq 128 -and (Test-Path -LiteralPath $j11.output.path) -and (Test-Path -LiteralPath $j11.rawPath)) 'mcp iconstudio_generate_icon (prompt -> PNG -> transparent + raw)'
$j12 = $resp['12'].result.content[0].text | ConvertFrom-Json
Assert-True ($j12.ok -eq $true -and $j12.classification.role -ne '' -and $j12.classification.confidence -gt 0) 'mcp iconstudio_classify returns role/confidence'

$j = (Invoke-Cli ('classify "' + $samples + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.total -eq 31 -and $j.algorithmClassified -eq 31 -and @($j.items).Count -eq 31) 'cli classify sample-icons = 31'
$j = (Invoke-Cli ('classify "' + $png + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.classification.role -ne '' -and $j.classification.confidence -gt 0) 'cli classify single PNG returns role/confidence'

$fmtLfm = Join-Path $repo 'src\Z.IconStudio.FormatConvertForm.lfm'
$fmtPas = Join-Path $repo 'src\Z.IconStudio.FormatConvertForm.pas'
$fmtText = if (Test-Path -LiteralPath $fmtLfm) { [IO.File]::ReadAllText($fmtLfm, [Text.Encoding]::UTF8) } else { '' }
Assert-True ((Test-Path -LiteralPath $fmtPas) -and $fmtText -match 'BorderStyle = bsDialog' -and $fmtText -match 'object CheckListSources' -and $fmtText -match 'object RadioExport' -and $fmtText -match 'object RadioImport' -and $fmtText -match 'object BtnConvert') 'format convert standalone .lfm+.pas dialog with checklist, direction radios and convert button'
$mainLfm = [IO.File]::ReadAllText((Join-Path $repo 'src\Z.IconStudio.Form.lfm'), [Text.Encoding]::UTF8)
$mainPas = [IO.File]::ReadAllText((Join-Path $repo 'src\Z.IconStudio.Form.pas'), [Text.Encoding]::UTF8)
Assert-True ($mainLfm -match '格式转换…' -and $mainPas -match 'Z\.IconStudio\.FormatConvertForm' -and $mainPas -match 'Dlg\.RootPath := FRootPath' -and $mainPas -match 'Dlg\.LastOutputPath') 'main workbench opens standalone format convert dialog and locates output'
Assert-True ([regex]::IsMatch($mainPas, 'procedure TIconStudioForm\.BtnCycleSizeClick[\s\S]{0,500}FreeThumbs[\s\S]{0,200}SetLength\(FThumbs')) 'thumbnail size cycle invalidates stale thumbnail cache before relayout'
Assert-True ([regex]::IsMatch($mainPas, 'procedure TIconStudioForm\.GridAssetsDrawCell[\s\S]{0,2600}Bmp\.Width > Box[\s\S]{0,600}StretchDraw')) 'asset card thumbnail is defensively scaled down to fit preview box'
if ($fail -gt 0) { Write-Host ("SMOKE FAILED: " + $fail); exit 1 }
Write-Host 'ALL SMOKE TESTS PASS'

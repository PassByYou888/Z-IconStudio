# Smoke and end-to-end checks for Z-IconStudio v2 (run after scripts\build.ps1).
# Checks CLI JSON commands, imaging pipeline, folder scan, MCP stdio tools (15 tools).
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $repo 'bin'
$cli = Join-Path $bin 'ziconstudio-cli.exe'
$mcp = Join-Path $bin 'ziconstudio-mcp.exe'
$icons = Join-Path $repo 'examples\icons'
$samples = Join-Path $repo 'examples\sample-icons'
$tmp = Join-Path $env:TEMP 'ziconstudio-smoke-v2'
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
Assert-True ($j.ok -eq $true -and $j.status -eq 'PASS') 'cli selfcheck PASS'

$j = (Invoke-Cli 'capabilities --json') | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.name -eq 'Z-IconStudio' -and $j.version -eq '2.0.0') 'cli capabilities v2.0.0'
Assert-True (@($j.cliCommands).Count -eq 15 -and @($j.mcpTools).Count -eq 15) 'cli capabilities 15 commands / 15 mcp tools'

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

$tmpCatalog = Join-Path $repo 'Temp\smoke-catalog.json'
$j = (Invoke-Cli ('export "' + $tmpCatalog + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.exported -eq 20 -and (Test-Path $tmpCatalog)) 'cli export catalog 20'

$escIcons = ($samples -replace '\\','\\')
$escPng = ($png -replace '\\','\\')
$lines = @(
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke","version":"2.0.0"}}}',
  '{"jsonrpc":"2.0","method":"notifications/initialized"}',
  '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"iconstudio_selfcheck","arguments":{}}}',
  '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"iconstudio_search_assets","arguments":{"query":"arrow"}}}',
  ('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"' + $escIcons + '"}}}'),
  ('{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"iconstudio_image_info","arguments":{"path":"' + $escPng + '"}}}')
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
Assert-True ($resp.ContainsKey('2') -and @($resp['2'].result.tools).Count -eq 15) 'mcp tools/list = 15'
$j3 = $resp['3'].result.content[0].text | ConvertFrom-Json
Assert-True ($j3.ok -eq $true -and $j3.status -eq 'PASS') 'mcp iconstudio_selfcheck PASS'
$j4 = $resp['4'].result.content[0].text | ConvertFrom-Json
Assert-True ($j4.count -eq 2) 'mcp iconstudio_search_assets arrow = 2'
$j5 = $resp['5'].result.content[0].text | ConvertFrom-Json
Assert-True ($j5.ok -eq $true -and $j5.count -eq 31) 'mcp iconstudio_scan_library = 31'
$j6 = $resp['6'].result.content[0].text | ConvertFrom-Json
Assert-True ($j6.ok -eq $true -and $j6.info.width -eq 256) 'mcp iconstudio_image_info PNG 256'

if ($fail -gt 0) { Write-Host ("SMOKE FAILED: " + $fail); exit 1 }
Write-Host 'ALL SMOKE TESTS PASS'

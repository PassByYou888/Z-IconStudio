# Smoke and end-to-end checks for Z-IconStudio (run after scripts\build.ps1).
# Checks CLI JSON commands, folder scan, catalog export and MCP stdio tools.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $repo 'bin'
$cli = Join-Path $bin 'ziconstudio-cli.exe'
$mcp = Join-Path $bin 'ziconstudio-mcp.exe'
$icons = Join-Path $repo 'examples\icons'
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
Assert-True ($j.ok -eq $true -and $j.name -eq 'Z-IconStudio' -and $j.version -eq '1.0.0') 'cli capabilities'

$j = (Invoke-Cli 'list --category=导航 --format=SVG --json') | ConvertFrom-Json
Assert-True ($j.count -eq 3 -and $j.total -eq 3) 'cli list 导航 SVG = 3'

$j = (Invoke-Cli 'search arrow --json') | ConvertFrom-Json
Assert-True ($j.count -eq 2 -and $j.assets[0].title -ne '') 'cli search arrow = 2 with UTF-8 title'

$j = (Invoke-Cli ('inspect home --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.found -eq $true -and $j.asset.category -eq '导航') 'cli inspect built-in home'

$j = (Invoke-Cli ('scan "' + $icons + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.count -eq 3) 'cli scan examples/icons = 3'

$logo = Join-Path $icons 'brand\logo.png'
$j = (Invoke-Cli ('inspect "' + $logo + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.found -eq $true -and $j.asset.format -eq 'PNG') 'cli inspect external png'

$tmpCatalog = Join-Path $repo 'Temp\smoke-catalog.json'
$j = (Invoke-Cli ('export "' + $tmpCatalog + '" --json')) | ConvertFrom-Json
Assert-True ($j.ok -eq $true -and $j.exported -eq 20 -and (Test-Path $tmpCatalog)) 'cli export catalog 20'

$lines = @(
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke","version":"1.0.0"}}}',
  '{"jsonrpc":"2.0","method":"notifications/initialized"}',
  '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"iconstudio_selfcheck","arguments":{}}}',
  '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"iconstudio_search_assets","arguments":{"query":"arrow"}}}',
  ('{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"' + ($icons -replace '\\','\\') + '"}}}')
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
Assert-True ($resp.ContainsKey('2') -and @($resp['2'].result.tools).Count -eq 7) 'mcp tools/list = 7'
$j3 = $resp['3'].result.content[0].text | ConvertFrom-Json
Assert-True ($j3.ok -eq $true -and $j3.status -eq 'PASS') 'mcp iconstudio_selfcheck PASS'
$j4 = $resp['4'].result.content[0].text | ConvertFrom-Json
Assert-True ($j4.count -eq 2) 'mcp iconstudio_search_assets arrow = 2'
$j5 = $resp['5'].result.content[0].text | ConvertFrom-Json
Assert-True ($j5.ok -eq $true -and $j5.count -eq 3) 'mcp iconstudio_scan_library = 3'

if ($fail -gt 0) { Write-Host ("SMOKE FAILED: " + $fail); exit 1 }
Write-Host 'ALL SMOKE TESTS PASS'
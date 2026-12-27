# Capture the four documentation screenshots from the built GUI.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'bin\ziconstudio.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw 'Build bin\ziconstudio.exe first (scripts\build.ps1).' }
$shots = Join-Path $repo 'assets\screenshots'
New-Item -ItemType Directory -Force -Path $shots | Out-Null
$cap = Join-Path $repo 'scripts\capture_window.ps1'
& $cap -Exe $exe -Arguments '--scenario=1 --theme=light' -OutFile (Join-Path $shots '01_main_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Z-IconStudio' -WaitMs 1400
& $cap -Exe $exe -Arguments '--scenario=2 --theme=dark' -OutFile (Join-Path $shots '02_main_dark.png') -WindowClassLike 'Window' -WindowTitleLike 'Z-IconStudio' -WaitMs 1400
& $cap -Exe $exe -Arguments '--scenario=4 --theme=light' -OutFile (Join-Path $shots '03_search_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Z-IconStudio' -WaitMs 1400
& $cap -Exe $exe -Arguments '--scenario=3 --theme=dark' -OutFile (Join-Path $shots '04_filter_dark.png') -WindowClassLike 'Window' -WindowTitleLike 'Z-IconStudio' -WaitMs 1400
Get-ChildItem -LiteralPath $shots -Filter '*.png' | Select-Object Name, Length | Format-Table -AutoSize
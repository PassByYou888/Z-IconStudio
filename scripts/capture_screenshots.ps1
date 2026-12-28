# Capture the documentation screenshots from the built v2 GUI (single-window P0 rule).
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'bin\ziconstudio.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw 'Build bin\ziconstudio.exe first (scripts\build.ps1).' }
$shots = Join-Path $repo 'assets\screenshots'
New-Item -ItemType Directory -Force -Path $shots | Out-Null
$cap = Join-Path $repo 'scripts\capture_window.ps1'
$sample = Join-Path $repo 'examples\sample-icons'
$videos = Join-Path $repo 'examples\sample-videos'

& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=1 --theme=light" -OutFile (Join-Path $shots '01_main_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=2 --theme=dark" -OutFile (Join-Path $shots '02_main_dark.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=3 --theme=dark" -OutFile (Join-Path $shots '03_filter_dark.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=4 --theme=light" -OutFile (Join-Path $shots '04_search_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=8 --theme=light" -OutFile (Join-Path $shots '05_image_editor_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Editor' -WaitMs 2400
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=9 --theme=light" -OutFile (Join-Path $shots '06_ico_compiler_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Compiler' -WaitMs 2400
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=6 --theme=dark" -OutFile (Join-Path $shots '07_group_dark.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=7 --theme=light" -OutFile (Join-Path $shots '08_empty_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$videos`" --scenario=10 --theme=light" -OutFile (Join-Path $shots '09_video_light.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$videos`" --scenario=11 --theme=dark" -OutFile (Join-Path $shots '10_video_dark.png') -WindowClassLike 'Window' -WindowTitleLike 'Workbench' -WaitMs 1800
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=12 --theme=light" -OutFile (Join-Path $shots '11_ai_dialog_light.png') -WindowClassLike 'Window' -WindowTitleLike 'AI 生成图标' -WaitMs 2500
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=13 --theme=dark" -OutFile (Join-Path $shots '12_ai_dialog_dark.png') -WindowClassLike 'Window' -WindowTitleLike 'AI 生成图标' -WaitMs 2500
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=14 --theme=light" -OutFile (Join-Path $shots '15_format_convert_light.png') -WindowClassLike 'Window' -WindowTitleLike '格式转换' -WaitMs 2400
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
& $cap -Exe $exe -Arguments "--path=`"$sample`" --scenario=15 --theme=dark" -OutFile (Join-Path $shots '16_format_convert_dark.png') -WindowClassLike 'Window' -WindowTitleLike '格式转换' -WaitMs 2400
Get-Process ziconstudio -ErrorAction SilentlyContinue | Stop-Process -Force
Get-ChildItem -LiteralPath $shots -Filter '*.png' | Select-Object Name, Length | Format-Table -AutoSize

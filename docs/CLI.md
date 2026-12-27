# CLI · ziconstudio-cli 2.1

全部命令输出 UTF-8 JSON（可加 `--json`）。19 个命令：`capabilities`、`list`、`search`、`scan`、`inspect`、`export`、`selfcheck`、`integrations`、`info`、`convert`、`resize`、`crop`、`compile-ico`、`extract-ico`、`batch`、`icon-set`、`paintfe-edit`、`shotcut-edit`、`play-video`。

## 基础与目录

- `ziconstudio-cli capabilities --json`：版本 2.1.0、读写格式、扫描扩展名（16 个，含 7 种视频扩展名）、features、launchOptions、integrationEnv、cliCommands(19)、mcpTools(19)。
- `ziconstudio-cli list --category=导航 --format=SVG --json`：内置 20 图标筛选。
- `ziconstudio-cli search arrow --json`：内置图标搜索。
- `ziconstudio-cli scan <目录> --json`：递归扫描外部目录，返回 name/category/format/kind/width/height/bytes/description/path；视频返回 `kind:"video"`。
- `ziconstudio-cli inspect <内置名或文件> --json`：内置资产或外部文件详情（外部位图含 width/height/layers/layerText/hasAlpha/kind；外部视频含 `kind:"video"`、`playable`、`editableWithShotcut`）。
- `ziconstudio-cli export <catalog.json> --json`：导出内置目录。
- `ziconstudio-cli selfcheck --json`：能力/目录/扫描/图像 PNG-ICO 管线以及 `integration_status_contract` 自检（5 个检查项）。
- `ziconstudio-cli integrations --json`：返回 PaintFE / Shotcut / MediaStudio 路径解析与可用状态、LingoFuse 运行时目录与桥接程序状态。

## 图像处理

- `ziconstudio-cli info <文件> --json`：返回 `{ok, info:{path,name,format,kind,bytes,width,height,hasAlpha,layers,layerText,writable}}`。
- `ziconstudio-cli convert <src> <dst> --format=jpg --quality=92 [--max-width=N --max-height=N] --json`。
- `ziconstudio-cli resize <src> <dst> --width=64 --height=64 --mode=bilinear --json`（mode：bilinear 或 nearest）。
- `ziconstudio-cli crop <src> <dst> --x=0 --y=0 --width=128 --height=128 --json`。
- `ziconstudio-cli compile-ico <src> <dst> --sizes=16,24,32,48,64,128,256 --fit=fit --json`（fit：fit/stretch/crop；也支持位置参数）。
- `ziconstudio-cli extract-ico <ico> --out=<目录> --json`：按帧导出 PNG。
- `ziconstudio-cli batch <目录> --out=<目录> --format=PNG --quality=92 --json`：递归批量转换位图，自动跳过视频资源。
- `ziconstudio-cli icon-set <src> --out=<目录> --name=app --json`：生成 ICO + 16/24/32/48/64/128/256/512 PNG。

## Z 系工具体系集成（v2.1 新增）

- `ziconstudio-cli paintfe-edit <位图> [--output=<png>] [--format=png] [--quality=92] --json`：调用 PaintFE-LF（`PaintFE.Editor.Host` 宿主返回协议）深度精修位图；不传 `--output` 时自动生成 `<stem>_paintfe_<时间戳>.png`，永不覆盖原图。
- `ziconstudio-cli shotcut-edit <视频> [--output=<mp4>] [--project=<mlt>] --json`：经 `ziconstudio-shotcut-bridge.exe` 调 Z-Shotcut-LF（LingoFuse 协议）剪辑视频；不传输出路径自动生成 `<stem>_shotcut_<时间戳>.mp4/.mlt`。
- `ziconstudio-cli play-video <视频> --json`：用 `--play=<绝对路径>` 启动 Z-MediaStudio 3.1.x 播放视频。

### 集成环境变量

- `ZICONSTUDIO_PAINTFE_EXE` 或 `ZSNAP_PAINTFE_EXE`：指定 PaintFE.exe。
- `ZICONSTUDIO_SHOTCUT_EXE` 或 `ZSNAP_SHOTCUT_EXE`：指定 shotcut.exe。
- `ZICONSTUDIO_MEDIASTUDIO_EXE` 或 `Z_MEDIASTUDIO_EXE`：指定 zmediastudio.exe。
- `ZICONSTUDIO_SHOTCUT_BRIDGE_EXE`：指定 `ziconstudio-shotcut-bridge.exe`（默认同目录）。
- `ZICONSTUDIO_LINGOFUSE_DIR`：指定 LingoFuse 运行时 DLL 目录（默认程序所在 `bin\`）。

未设置环境变量时按“程序目录相对路径 → 相邻工程目录/标准安装目录”自动探测；`ziconstudio-shotcut-bridge.exe` 与 `LingoFuse64.dll`/`z_ipc_64.dll`/`mimalloc64.dll`/`mimalloc-redirect.dll` 需位于发布包 `bin\` 下。

## 读写格式与错误

- 读取：ICO、PNG、JPG/JPEG、BMP、GIF、TGA、TIF/TIFF（SVG 仅元数据）；写出：ICO、PNG、JPG、BMP、TGA、TIFF。
- 视频资源（MP4/M4V/MKV/MOV/AVI/WEBM/WMV）可被扫描、检查、播放与剪辑；不参与位图批量转换。
- 常见错误码：400（参数缺失/非法尺寸）、404（文件不存在）、415（不支持的格式）、500（读写失败）；集成错误：`unsupported_image_type`、`not_video`、`paintfe_not_found`、`paintfe_not_configured`、`shotcut_not_found`、`lingofuse_runtime_missing`、`bridge_exe_missing`、`mediastudio_not_found`。
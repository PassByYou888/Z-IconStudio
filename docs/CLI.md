# CLI · ziconstudio-cli 2.3.0

全部命令输出 UTF-8 JSON（可加 `--json`）。23 个命令：`capabilities`、`list`、`search`、`scan`、`inspect`、`export`、`selfcheck`、`integrations`、`info`、`convert`、`resize`、`crop`、`compile-ico`、`extract-ico`、`batch`、`icon-set`、`paintfe-edit`、`shotcut-edit`、`play-video`、`sd-status`、`sd-generate-icon`、`chroma-key`、`classify`。

## 基础与目录

- `ziconstudio-cli capabilities --json`：版本 2.3.0、读写格式、扫描扩展名（16 个，含 7 种视频扩展名）、features、launchOptions、integrationEnv、classify（角色/风格枚举与 LLM 环境变量）、cliCommands(23)、mcpTools(23)。
- `ziconstudio-cli list --category=导航 --format=SVG --json`：内置 20 图标筛选。
- `ziconstudio-cli search arrow --json`：内置图标搜索。
- `ziconstudio-cli scan <目录> --json`：递归扫描外部目录，返回 name/category/format/kind/width/height/bytes/description/path；视频返回 `kind:"video"`。
- `ziconstudio-cli inspect <内置名或文件> --json`：内置资产或外部文件详情（外部位图含 width/height/layers/layerText/hasAlpha/kind；外部视频含 `kind:"video"`、`playable`、`editableWithShotcut`）。
- `ziconstudio-cli export <catalog.json> --json`：导出内置目录。
- `ziconstudio-cli selfcheck --json`：8 个检查项：能力、目录、扫描、图像 PNG-ICO 管线、集成状态契约、SD Studio 契约、色键契约、图标分类规则契约（`icon_classification_rules`，校验 19 维特征规则自检）。
- `ziconstudio-cli integrations --json`：返回 PaintFE / Shotcut / MediaStudio / **sdstudio** 路径解析与可用状态、LingoFuse 运行时目录与桥接程序状态。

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

## zSD Studio AI 图标与色键（v2.2 新增）

- `ziconstudio-cli sd-status [--api-url=URL] [--api-token=TOKEN] [--sd-exe=PATH] [--backend=auto|gpu|cpu] [--timeout-ms=1200] --json`：探测 zSD Studio（SD.Cpp Studio / `zSDStudio.exe`）HTTP API，返回 `available`、`health`（workers/backend 等）、`exePath`、`apiUrl`、`backend`、`modelsDir` 以及可选模型/风格预设。
- `ziconstudio-cli sd-generate-icon "<图标主题>" [options] --json`：一键生成透明图标。默认流程：构造“纯黑底单图标”提示词 → `POST /v1/jobs` → 轮询任务 → 下载 PNG → 自动色键转透明（默认 `edge` 边缘连通 + 柔边 + 去黑边）→ 可选正方形定尺 → 写透明 PNG；`--keep-raw` 同时保留黑底母版。
  - 常用参数：`--style=flat|glass|neon|3d`、`--model=z-image-turbo`（默认）、`--negative=<词>`、`--width=512`、`--height=512`、`--steps=0`（自动：turbo/schnell=4、flux=20、其余=8）、`--cfg=0`（自动，默认 1.0）、`--seed=-1`、`--count=1..4`、`--sampler`、`--scheduler`。
  - 输出：`--out=<png>` 或 `--outdir=<目录> [--name=<前缀>]`。
  - 色键：`--no-key` 关闭自动转透明；`--color=#000000`、`--tolerance=16`、`--softness=48`、`--key-mode=edge|global`（或 `--mode`，默认 `edge`）、`--no-decontaminate` 关闭去黑边、`--icon-size=256` 定尺。
  - 服务：`--api-url`、`--api-token`、`--sd-exe`、`--backend`、`--timeout=300`、`--no-autostart`（默认服务不可达时会自动拉起 `zSDStudio.exe --api-only`）。
- `ziconstudio-cli chroma-key <src> <dst> [--color=#000000] [--tolerance=16] [--softness=48] [--mode=edge|global] [--no-decontaminate] --json`：把纯黑/近黑或自定义键色背景转透明 PNG。`edge` 仅移除与边界连通的背景（保护图标内部深色/黑描边），`global` 移除全图近键色像素；输出必须为 `.png`。

## 图标/小图智能分类（v2.3 新增）

- `ziconstudio-cli classify <文件或目录> [--deep|--ai] [--mode=gray|all] [--out=<json文件>] --json`：对 ICO/PNG/JPG/BMP/GIF/TGA/TIFF 等位图分类。默认仅运行纯算法快速分类（19 维视觉特征 + 规则/最近原型）；`--deep`/`--ai` 在算法结果基础上调用本地 Z-AgentHub 视觉 LLM 做精细分类，LLM 失败时保留算法结果并返回 `aiError`。`--mode=gray`（默认）只对灰区项做 LLM 精分，`--mode=all` 对所有项精分；`--out` 将完整 JSON 另存文件。
  - 单文件返回：`{ok, path, mode, deep, aiApplied, aiError, elapsedMs, classification:{role, roleLabel, style, styleLabel, theme, subject, tags, source, reason, dominantColor, confidence, needLLM, hasLLM, hasAlpha, fileSize, updatedAt}}`。
  - 目录返回：`{ok, folder, total, algorithmClassified, grayZone, llmRefined, llmFailed, deep, mode, elapsedMs, items:[...]}`。
  - 角色：`ui_glyph`（线稿/彩色图标）、`color_tile`（扁平/渐变彩色图标）、`banner`（横幅/宽图）、`photo`（照片/浅色图）、`other`、`pending`；风格：`line_art`、`flat_color`、`gradient_or_rich`、`glyph_multicolor`、`photo_banner`、`flat_banner`、`light_photo`、`dark_photo`、`unknown`，LLM 还可返回 `pixel_art`、`glass`、`neon`、`3d`。

### 集成环境变量

- `ZICONSTUDIO_PAINTFE_EXE` 或 `ZSNAP_PAINTFE_EXE`：指定 PaintFE.exe。
- `ZICONSTUDIO_SHOTCUT_EXE` 或 `ZSNAP_SHOTCUT_EXE`：指定 shotcut.exe。
- `ZICONSTUDIO_MEDIASTUDIO_EXE` 或 `Z_MEDIASTUDIO_EXE`：指定 zmediastudio.exe。
- `ZICONSTUDIO_SHOTCUT_BRIDGE_EXE`：指定 `ziconstudio-shotcut-bridge.exe`（默认同目录）。
- `ZICONSTUDIO_LINGOFUSE_DIR`：指定 LingoFuse 运行时 DLL 目录（默认程序所在 `bin\`）。
- `ZICONSTUDIO_SDSTUDIO_EXE` / `ZSDSTUDIO_EXE` / `ZSTUDIO_SD_EXE`：指定 `zSDStudio.exe`。
- `ZICONSTUDIO_SD_API_URL` / `ZSDCPP_API_URL` / `Z_SD_API_URL`：zSD Studio HTTP API 地址，默认 `http://127.0.0.1:8795`。
- `ZICONSTUDIO_SD_API_TOKEN` / `ZSDCPP_API_TOKEN`：API 鉴权令牌（Bearer / X-API-Key）。
- `ZICONSTUDIO_SD_BACKEND`：自动拉起后端，默认 `auto`。
- `ZICONSTUDIO_SD_MODELS_DIR` / `ZSDCPP_MODELS_DIR` / `ZSD_MODELS_DIR`：模型根目录；未设置时自动扫描 `\SD_Models`、`<盘>:\zSDCPP-LF\deploy\models`、`<盘>:\zSDCPPStudio_Demo\Binary\models` 等已含 `sd`/`flux1`/`image` 子目录的路径。
- `ZICONSTUDIO_AGENTHUB_URL` / `ZAGENTHUB_URL`：分类 LLM 兜底的 Z-AgentHub 基础地址，默认 `http://127.0.0.1:19100`（不要带 `/v1/chat/completions`）。
- `ZICONSTUDIO_VISION_MODEL` / `ZAGENTHUB_VISION_MODEL`：视觉模型名，默认 `local/qwen3-vl-4b-instruct`。
- `ZICONSTUDIO_AGENTHUB_TOKEN` / `ZAGENTHUB_TOKEN`：可选鉴权令牌。

未设置环境变量时按“程序目录相对路径 → 相邻工程目录/标准安装目录”自动探测；`ziconstudio-shotcut-bridge.exe` 与 `LingoFuse64.dll`/`z_ipc_64.dll`/`mimalloc64.dll`/`mimalloc-redirect.dll` 需位于发布包 `bin\` 下。`zSDStudio.exe` 是外部依赖，发布包不内嵌。

## 读写格式与错误

- 读取：ICO、PNG、JPG/JPEG、BMP、GIF、TGA、TIF/TIFF（SVG 仅元数据）；写出：ICO、PNG、JPG、BMP、TGA、TIFF。
- 视频资源（MP4/M4V/MKV/MOV/AVI/WEBM/WMV）可被扫描、检查、播放与剪辑；不参与位图批量转换。
- 常见错误码：400（参数缺失/非法尺寸）、404（文件不存在）、415（不支持的格式）、500（读写失败）；集成错误：`unsupported_image_type`、`not_video`、`paintfe_not_found`、`paintfe_not_configured`、`shotcut_not_found`、`lingofuse_runtime_missing`、`bridge_exe_missing`、`mediastudio_not_found`。
- zSD 与色键错误：`sd_service_unavailable`(503)、`sd_autostart_failed`、`sd_request_failed`(502，含 HTTP 401/403 鉴权失败)、`sd_invalid_response`(502)、`sd_timeout`(504)、`sd_job_failed`(502)、`sd_download_failed`(502)、`sd_save_failed`(500)、`sd_decode_failed`(500)；色键 `load_failed`(422)、`save_failed`(500) 与非 PNG 输出拒绝。
- 分类错误：`path_required`、`path_not_found`、`load_failed`；LLM 精分失败返回 `aiError`（如 `llm_request_failed`、`llm_timeout`），不丢弃算法结果。缓存位于 Windows `%LOCALAPPDATA%\Z-IconStudio\classify\classify-cache.json` 或 Linux `$XDG_CONFIG_HOME/z-iconstudio/classify/classify-cache.json` / `~/.config/z-iconstudio/classify/classify-cache.json`。

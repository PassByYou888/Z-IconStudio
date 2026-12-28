# Z-IconStudio 2.3

> **Z-series open-source tool**: a Pure Free Pascal (FPC 3.2.2) + Lazarus/LCL **icon editor and icon / image / video workbench**. One repository ships the desktop workbench `ziconstudio.exe`, the CLI `ziconstudio-cli.exe`, the stdio MCP service `ziconstudio-mcp.exe` and the Shotcut bridge `ziconstudio-shotcut-bridge.exe` for creating and editing icons, browsing icon/image/video folders, editing common image formats, compiling multi-size ICO files, extracting ICO layers and batch conversion, and integrating with the Z tool family through LingoFuse: **zSD Studio (SD.Cpp Studio / stable-diffusion.cpp) AI icon generation**, PaintFE deep retouching, Z-Shotcut-LF video editing and Z-MediaStudio playback.

- Project page: <https://zpascal.net/>
- Repositories: [GitHub @PassByYou888/Z-IconStudio](https://github.com/PassByYou888/Z-IconStudio) · [Gitee @passbyyou888/Z-IconStudio](https://gitee.com/passbyyou888/Z-IconStudio)
- Chinese: [README.md](README.md)

![Z-IconStudio light workbench](assets/screenshots/01_main_light.png)

## Highlights

- **Browse a folder directly**: launch with `--path=<folder>` or `--file=<file>` (up to 2000 files). Real thumbnails (videos show a ▶ placeholder), subfolder grouping, search, format filter, favorites, sorting and light/dark themes.
- **AI-generated transparent icons (new in v2.2)**: the 「✨ AI 生成图标」 dialog drives the local **zSD Studio / SD.Cpp Studio** (`zSDStudio.exe`, stable-diffusion.cpp) through its HTTP API. The prompt template forces a single centered subject on a pure solid black `#000000` background with no text/shadow/glow, using `z-image-turbo` by default (the most reliable model for pure black backgrounds in testing). The generated image is then chroma-keyed to transparency (default edge-connected mode to preserve dark interior details, with soft-edge recovery and decontamination) and resized to 256/128/64 px if requested. **No Doubao image model is used.**
- **Fast algorithm classification + local LLM refinement (new in v2.3)**: 「▦ 智能分类」 batch-classifies bitmaps in the current folder with 19 visual features and a rule/prototype classifier (milliseconds; roles `ui_glyph` / `color_tile` / `banner` / `photo`, styles line-art / flat-color / gradient-rich / pixel-art / glass / neon / 3D). 「✨ AI 精分」 sends gray-zone or selected images to local Z-AgentHub (`http://127.0.0.1:19100/v1/chat/completions`, default model `local/qwen3-vl-4b-instruct`) for fine semantic classification; on failure the algorithm result is preserved. Results are cached by absolute path + file size + mtime; cards show role/style/confidence/AI badge on the third line. The portable core library `Z.Learn.IconClassify.pas` has no CoreLibrary/ALGLIB dependency and builds with Windows/Linux FPC and Delphi. Local vision-model test: all 31 sample bitmaps refined 31/31 with 0 failures in about 30.7 s, default gray-zone mode triggers the LLM for only one item and finishes in about 1.6 s, single-image refinement takes about 1.21 s; see [docs/verification.md](docs/verification.md).
- **Any black-background image to transparency**: the 「◧ 黑底转透明」 button or `chroma-key` command offers global/edge keying, tolerance, softness and spill suppression; writes `_transparent.png` without touching the source.
- **Icons, images and videos**: read ICO, PNG, JPG/JPEG, BMP, GIF, TGA, TIFF (SVG metadata); write ICO, PNG, JPG, BMP, TGA, TIFF; catalog MP4/M4V/MKV/MOV/AVI/WEBM/WMV video assets with playback/editing entries. Built-in image editor: resize, crop, rotate 90°, flip, brightness/contrast, grayscale, undo/reset, Save As.
- **Icon asset pipeline**: multi-size ICO compiler with 16/24/32/48/64/128/256 px layers (fit/stretch/crop), ICO layer extraction to PNG, single-file conversion and recursive batch conversion (videos skipped). A dedicated modal Format Conversion dialog provides explicit Export vs Import directions, target format/quality selection, recursive folder/file additions with checkbox batch selection, collision-safe output naming and result logging.
- **Z tool-family integration**:
  - **zSD Studio AI generation**: HTTP API `http://127.0.0.1:8795` (async job, polling, download) with optional auto-start of `zSDStudio.exe --api-only`.
  - **PaintFE-LF retouch** via host-return protocol; results saved as `<stem>_paintfe_<timestamp>.png`, cancel keeps the original.
  - **Z-Shotcut-LF editing** via the standalone LingoFuse bridge; exports `<stem>_shotcut_<timestamp>.mp4/.mlt` without overwriting the source video.
  - **Z-MediaStudio playback** via `--play=<absolute path>` (requires a 3.1.x build with `--play`).
- **Agent-ready**: 23 CLI commands (UTF-8 JSON) and 23 MCP stdio tools sharing the same service layer.
- **Product delivery**: LCL workbench, CLI, MCP, Shotcut bridge, 31 sample icons/images, 2 sample videos, 22 real single-window screenshots plus 1 classification demo GIF, portable classification core, fake zSD server test fixture, portable package and Z-UpdateCenter registration.

## Launch options

- `--path=<folder>` / `--path <folder>`: browse a folder of icons, images and videos
- `--file=<file>`: open the folder and select the file
- `--theme=light|dark`
- `--scenario=0..15`: demo/screenshot states (8 image editor, 9 ICO compiler, 10/11 video workbench light/dark, 12/13 AI icon dialog light/dark, 14/15 format convert dialog light/dark)

## MCP

`ziconstudio-mcp.exe` speaks stdio JSON-RPC 2.0 (protocol `2024-11-05`) and exposes 23 `iconstudio_*` tools: capabilities/list/search/scan/inspect/export/selfcheck, image_info/convert_image/resize_image/crop_image, compile_ico/extract_ico/batch_convert/generate_icon_set, integration_status/paintfe_edit/shotcut_edit/play_video, sd_status/generate_icon/chroma_key, classify.

```json
{
  "mcpServers": {
    "z-iconstudio": { "command": "ziconstudio-mcp.exe", "args": [] }
  }
}
```

## Integration environment overrides

`ZICONSTUDIO_PAINTFE_EXE` (or `ZSNAP_PAINTFE_EXE`), `ZICONSTUDIO_SHOTCUT_EXE` (or `ZSNAP_SHOTCUT_EXE`), `ZICONSTUDIO_MEDIASTUDIO_EXE` (or `Z_MEDIASTUDIO_EXE`), `ZICONSTUDIO_SHOTCUT_BRIDGE_EXE`, `ZICONSTUDIO_LINGOFUSE_DIR`. For zSD Studio: `ZICONSTUDIO_SDSTUDIO_EXE` (or `ZSDSTUDIO_EXE` / `ZSTUDIO_SD_EXE`), `ZICONSTUDIO_SD_API_URL` (or `ZSDCPP_API_URL` / `Z_SD_API_URL`, default `http://127.0.0.1:8795`), `ZICONSTUDIO_SD_API_TOKEN` (or `ZSDCPP_API_TOKEN`), `ZICONSTUDIO_SD_BACKEND`, `ZICONSTUDIO_SD_MODELS_DIR` (or `ZSDCPP_MODELS_DIR` / `ZSD_MODELS_DIR`). For classification LLM fallback: `ZICONSTUDIO_AGENTHUB_URL` (or `ZAGENTHUB_URL`, base URL only, default `http://127.0.0.1:19100`), `ZICONSTUDIO_VISION_MODEL` (or `ZAGENTHUB_VISION_MODEL`, default `local/qwen3-vl-4b-instruct`), `ZICONSTUDIO_AGENTHUB_TOKEN` (or `ZAGENTHUB_TOKEN`). Release packages ship the bridge and the four LingoFuse runtime DLLs under `bin\`; zSD Studio itself is an external dependency.

## Build and verify

```powershell
pmmake pmmake.pms --build
.\scripts\smoke_test.ps1
.\scripts\capture_screenshots.ps1
.\scripts\package.ps1
```

Smoke tests start `tests/fake_zsd_server.py` with `tests/fixtures/raw_black_icon.png` to verify prompt templates, black-to-transparent chroma key, auth failures, job failures and MCP tools without requiring a GPU.

## Screenshots

![Local LLM classification demo](assets/screenshots/zicon-llm-classify-demo.gif)

![Local LLM refinement result](assets/screenshots/21_classify_banner_llm_light.png)

![Z-AgentHub GPU backend status](assets/screenshots/22_gpu_backend_status.png)

Docs: [PRODUCT](docs/PRODUCT.md), [DESIGN](docs/DESIGN.md), [UI_DESIGN](docs/UI_DESIGN.md), [CLI](docs/CLI.md), [MCP_API](docs/MCP_API.md), [verification](docs/verification.md). License: GPL-3.0-or-later.
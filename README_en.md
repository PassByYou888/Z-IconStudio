# Z-IconStudio 2.0

> **Z-series open-source tool**: a Pure Free Pascal (FPC 3.2.2) + Lazarus/LCL **icon and image workbench**. One repository ships the desktop workbench `ziconstudio.exe`, the CLI `ziconstudio-cli.exe` and the stdio MCP service `ziconstudio-mcp.exe` for browsing icon folders, editing common image formats, compiling multi-size ICO files, extracting ICO layers and batch conversion.

- Project page: <https://zpascal.net/>
- Repositories: [GitHub @PassByYou888/Z-IconStudio](https://github.com/PassByYou888/Z-IconStudio) · [Gitee @passbyyou888/Z-IconStudio](https://gitee.com/passbyyou888/Z-IconStudio)
- Chinese: [README.md](README.md)

![Z-IconStudio light workbench](assets/screenshots/01_main_light.png)

## Highlights

- **Browse a folder directly**: launch with `--path=<folder>` or `--file=<file>` (up to 2000 files). Real thumbnails, subfolder grouping, search, format filter, favorites, sorting and light/dark themes.
- **More than icons**: read ICO, PNG, JPG/JPEG, BMP, GIF, TGA, TIFF (SVG metadata); write ICO, PNG, JPG, BMP, TGA, TIFF. The built-in editor provides resize, crop, rotate 90°, flip, brightness/contrast, grayscale, undo/reset and Save As.
- **Icon asset pipeline**: multi-size ICO compiler with 16/24/32/48/64/128/256 px layers (fit/stretch/crop), ICO layer extraction to PNG, single-file conversion and recursive batch conversion.
- **Agent-ready**: 15 CLI commands (UTF-8 JSON) and 15 MCP stdio tools sharing one pure-FCL Imaging service.
- **Product delivery**: LCL workbench, CLI, MCP, 31 sample assets, real single-window screenshots, portable package and Z-UpdateCenter registration.

## Launch options

- `--path=<folder>` / `--path <folder>`: browse a folder of icons and images
- `--file=<file>`: open the folder and select the file
- `--theme=light|dark`
- `--scenario=0..9`: demo/screenshot states (8 opens the image editor, 9 opens the ICO compiler)

## MCP

`ziconstudio-mcp.exe` speaks stdio JSON-RPC 2.0 (protocol `2024-11-05`) and exposes 15 `iconstudio_*` tools: capabilities/list/search/scan/inspect/export/selfcheck, image_info/convert_image/resize_image/crop_image, compile_ico/extract_ico/batch_convert/generate_icon_set.

```json
{
  "mcpServers": {
    "z-iconstudio": { "command": "ziconstudio-mcp.exe", "args": [] }
  }
}
```

## Build and verify

```powershell
pmmake pmmake.pms --build
.\scripts\smoke_test.ps1
.\scripts\capture_screenshots.ps1
.\scripts\package.ps1
```

Docs: [PRODUCT](docs/PRODUCT.md), [DESIGN](docs/DESIGN.md), [UI_DESIGN](docs/UI_DESIGN.md), [CLI](docs/CLI.md), [MCP_API](docs/MCP_API.md), [verification](docs/verification.md). License: GPL-3.0-or-later.

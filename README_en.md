# Z-IconStudio

> **Z-Series open-source tool**: an icon and asset browser built with pure Free Pascal (FPC 3.2.2) + Lazarus/LCL. One repository ships a **desktop workbench (`ziconstudio.exe`)**, a **command-line tool (`ziconstudio-cli.exe`)**, and a **standard MCP stdio server (`ziconstudio-mcp.exe`)** for browsing, filtering, inspecting, scanning and exporting icon libraries used by Z-Series applications and UI work.

- Project site: <https://zpascal.net/>
- Source: [GitHub @PassByYou888/Z-IconStudio](https://github.com/PassByYou888/Z-IconStudio) · [Gitee @passbyyou888/Z-IconStudio](https://gitee.com/passbyyou888/Z-IconStudio)
- Chinese: [README.md](README.md) ｜ English: README_en.md

![Z-IconStudio light theme](assets/screenshots/01_main_light.png)

## What it does

- **Built-in icon catalog**: 20 assets across Navigation, Action, Status, Media and Brand; SVG / PNG / ICO; keyword search, category/format filters, favorites and sorting.
- **Readable previews**: 4-column tile grid, detail pane and 48/72/96 px preview, with name, size, tags, path and usage notes.
- **Automation and AI**: CLI outputs UTF-8 JSON; the MCP stdio server exposes 7 tools for listing, searching, scanning external `.ico/.png/.svg` folders, inspecting assets and exporting catalogs.
- **Complete tool delivery**: LCL workbench, CLI, MCP, examples, screenshots, release package and Z-UpdateCenter index entry.

## Desktop workbench

Run `ziconstudio.exe`. Click paths:

- Search in the top box (`Ctrl+F` to focus, `Esc` to clear).
- Choose a category on the left, or a format in the top combo box.
- Use `☆ 仅看收藏` (favorites only), `排序` (sort), `清空筛选` (clear), `重置` (reset).
- Click any tile to inspect it; use the right-side buttons for favorite, copy path and preview size.
- Shortcuts: `F` favorite, `C` copy path, `T` toggle light/dark theme.
- Startup options: `--theme=light|dark`, `--scenario=0..7`.

See [docs/UI_DESIGN.md](docs/UI_DESIGN.md) for the full layout and screenshot list.

## CLI quick start

```powershell
.\bin\ziconstudio-cli.exe capabilities --json
.\bin\ziconstudio-cli.exe selfcheck --json
.\bin\ziconstudio-cli.exe list --category=导航 --format=SVG --json
.\bin\ziconstudio-cli.exe search arrow --json
.\bin\ziconstudio-cli.exe inspect home --json
.\bin\ziconstudio-cli.exe scan .\examples\icons --json
.\bin\ziconstudio-cli.exe inspect .\examples\icons\brand\logo.png --json
.\bin\ziconstudio-cli.exe export .\release\catalog.json --json
```

See [docs/CLI.md](docs/CLI.md).

## MCP server

`ziconstudio-mcp.exe` speaks newline-delimited JSON-RPC 2.0 over stdio (protocol `2024-11-05`) and exposes 7 tools:

`iconstudio_capabilities`, `iconstudio_list_assets`, `iconstudio_search_assets`, `iconstudio_scan_library`, `iconstudio_inspect_asset`, `iconstudio_export_catalog`, `iconstudio_selfcheck`.

```json
{
  "mcpServers": {
    "z-iconstudio": {
      "command": "ziconstudio-mcp.exe",
      "args": []
    }
  }
}
```

See [docs/MCP_API.md](docs/MCP_API.md).

## Build from source

Requirements: Windows x64, Lazarus + FPC 3.2.2, PascalMake (`pmmake.exe`).

```powershell
pmmake pmmake.pms --build
.\scripts\smoke_test.ps1
.\scripts\package.ps1
```

Outputs: `bin/ziconstudio.exe`, `bin/ziconstudio-cli.exe`, `bin/ziconstudio-mcp.exe`.

## Docs

- [docs/PRODUCT.md](docs/PRODUCT.md) · [docs/DESIGN.md](docs/DESIGN.md) · [docs/UI_DESIGN.md](docs/UI_DESIGN.md)
- [docs/CLI.md](docs/CLI.md) · [docs/MCP_API.md](docs/MCP_API.md) · [docs/verification.md](docs/verification.md)
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md) · [CHANGELOG.md](CHANGELOG.md) · [llms.txt](llms.txt)

## License

GPL-3.0-or-later. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
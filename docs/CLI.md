# Z-IconStudio 命令行（CLI）

可执行文件：`ziconstudio-cli.exe`（从 `bin/` 运行）。所有命令输出 **UTF-8 JSON**，`--json` 可显式传入以保持脚本一致。

## 通用约定

- 选项使用 `--name=value` 形式（如 `--category=导航`）。
- 位置参数用于 `search <query>`、`scan <folder>`、`inspect <query>`、`export <output>`。
- 成功返回 `"ok": true`；业务失败返回 `"ok": false` 与 `error` / `errorCode`。
- 未知命令退出码 `2`；其他命令正常输出后退出码 `0`（即使业务返回 `ok:false`，调用方以 JSON 为准）。

## 命令表

| 命令 | 作用 | 主要参数 |
|---|---|---|
| `capabilities` | 返回版本、入口、分类、格式、扩展名与能力清单 | 无 |
| `list` | 列出内置 20 图标，可按分类/格式/关键词过滤 | `--category=`, `--format=`, `--query=` |
| `search` | 关键词搜索内置图标，可限制数量 | `<query>` 或 `--query=`，`--limit=` |
| `scan` | 递归扫描目录中的 `.ico/.png/.svg` | `<folder>` 或 `--folder=` |
| `inspect` | 检查内置名称/路径或外部文件 | `<query>` 或 `--path=` / `--name=` |
| `export` | 导出内置 20 图标 catalog 到 JSON 文件 | `<output>` 或 `--output=` |
| `selfcheck` | 内置目录 20、搜索 arrow=2、导航=5 三项检查 | 无 |
| `version` | 版本信息 | 无 |
| `help` | 用法 JSON | 无 |

## 示例

```powershell
# 能力与自检
.\bin\ziconstudio-cli.exe capabilities --json
.\bin\ziconstudio-cli.exe selfcheck --json

# 浏览与筛选
.\bin\ziconstudio-cli.exe list --json
.\bin\ziconstudio-cli.exe list --category=导航 --format=SVG --json
.\bin\ziconstudio-cli.exe list --category=媒体 --query=image --json

# 搜索 / 检查
.\bin\ziconstudio-cli.exe search arrow --json
.\bin\ziconstudio-cli.exe inspect home --json
.\bin\ziconstudio-cli.exe inspect .\examples\icons\brand\logo.png --json

# 扫描外部目录并导出 catalog
.\bin\ziconstudio-cli.exe scan .\examples\icons --json
.\bin\ziconstudio-cli.exe export .\release\catalog.json --json
```

## 返回结构

`capabilities`：

```json
{
  "ok": true,
  "name": "Z-IconStudio",
  "version": "1.0.0",
  "kind": "tool",
  "categories": ["导航", "操作", "状态", "媒体", "品牌"],
  "formats": ["SVG", "PNG", "ICO"],
  "builtinCount": 20,
  "cliCommands": ["capabilities", "list", "search", "scan", "inspect", "export", "selfcheck"],
  "mcpTools": ["iconstudio_capabilities", "..."]
}
```

`list` / `search`：

```json
{
  "ok": true,
  "source": "builtin",
  "version": "1.0.0",
  "total": 2,
  "count": 2,
  "assets": [
    {
      "name": "arrow-left",
      "title": "返回",
      "category": "导航",
      "format": "SVG",
      "size": "24 × 24",
      "tags": ["左箭头", "返回", "上一步"],
      "path": "assets/nav/arrow-left.svg",
      "description": "返回上一级页面或上一步操作。",
      "usage": "导航栏、面包屑与侧边菜单。"
    }
  ]
}
```

`scan`：

```json
{
  "ok": true,
  "source": "folder",
  "folder": "...",
  "count": 3,
  "truncated": false,
  "extensions": [".ico", ".png", ".svg"],
  "assets": [
    {
      "name": "plus",
      "title": "plus",
      "category": "action",
      "format": "SVG",
      "size": "186 bytes",
      "tags": [],
      "path": "...",
      "description": "external icon file",
      "usage": "local icon library asset"
    }
  ]
}
```

`inspect` 命中内置：`{"ok":true,"found":true,"source":"builtin","asset":{...}}`；命中文件：`source:"file"`；未命中：`{"ok":true,"found":false,"error":"asset_not_found","errorCode":404,"query":"..."}`。

`export`：`{"ok":true,"exported":20,"path":"<绝对路径>"}`。

`selfcheck`：

```json
{
  "ok": true,
  "check": "selfcheck",
  "status": "PASS",
  "checks": [
    {"name": "builtin_catalog_20", "ok": true},
    {"name": "search_arrow_returns_2", "ok": true},
    {"name": "category_nav_returns_5", "ok": true}
  ]
}
```

## 错误

| error | errorCode | 场景 |
|---|---|---|
| `unknown_command` | 2 | 未知命令（CLI 退出码 2） |
| `folder_not_found` | 404 | `scan` 目录不存在 |
| `query_required` | 400 | `inspect` 未提供 query |
| `asset_not_found` | 404 | `inspect` 未命中（`found:false`） |
| `output_required` | 400 | `export` 未提供输出路径 |
| `export_failed` | 500 | 导出写入异常 |
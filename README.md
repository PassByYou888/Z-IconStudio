# Z-IconStudio

> **Z 系开源工具项目**：Pure Free Pascal（FPC 3.2.2）+ Lazarus/LCL 的**图标与资源浏览器**。同一个仓库交付 **桌面工作台 `ziconstudio.exe`**、**命令行 `ziconstudio-cli.exe`** 与 **标准 MCP stdio 服务 `ziconstudio-mcp.exe`**，用于 Z 系 APP / UI 开发中的图标库浏览、筛选、检查、目录扫描与清单导出。

- 展示与文档：<https://zpascal.net/>
- 源码仓库：[GitHub @PassByYou888/Z-IconStudio](https://github.com/PassByYou888/Z-IconStudio) · [Gitee @passbyyou888/Z-IconStudio](https://gitee.com/passbyyou888/Z-IconStudio)
- 中文版：README.md ｜ English: [README_en.md](README_en.md)

![Z-IconStudio 浅色主界面](assets/screenshots/01_main_light.png)

## 它能为你做什么

- **集中管理图标库**：内置 20 个图标资源，导航 / 操作 / 状态 / 媒体 / 品牌五类，SVG / PNG / ICO 三种格式，支持搜索、分类、格式、收藏与排序组合过滤。
- **看得清再用**：4 列磁贴网格 + 右侧详情 + 48 / 72 / 96 px 预览，直接查看名称、规格、标签、逻辑路径与使用场景。
- **给 Agent 与脚本用**：CLI 全部输出 UTF-8 JSON；MCP stdio 提供 7 个工具，可查询、搜索、扫描外部 `.ico/.png/.svg` 目录、检查资源、导出 catalog。
- **工具流交付**：不只是库代码，包含 LCL 工作台、CLI、MCP、示例、截图、发布包与 Z-UpdateCenter 更新索引。

## 桌面工作台

启动 `ziconstudio.exe` 进入主工作台：

- **搜索**：顶部搜索框输入关键词（名称 / 中文名 / 标签 / 路径 / 说明）；`Ctrl+F` 聚焦，`Esc` 清空。
- **分类与格式**：左侧点击「资源分类」；顶部下拉切换 全部格式 / SVG / PNG / ICO。
- **筛选与排序**：点击「☆ 仅看收藏」「排序」「清空筛选」「重置」。
- **查看详情**：点击任一磁贴，右侧显示详情与大图预览；按钮可切换收藏、复制路径、预览尺寸。
- **快捷键**：`F` 收藏 / `C` 复制路径 / `T` 切换浅深主题。
- **启动参数**：`--theme=light|dark`、`--scenario=0..7`（演示/截图状态）。

界面支持浅色 / 深色双主题。点击路径与截图清单见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。

| 浅色主界面 | 深色主界面 |
|---|---|
| ![浅色](assets/screenshots/01_main_light.png) | ![深色](assets/screenshots/02_main_dark.png) |

## 命令行快速开始

```powershell
# 能力与自检
.\bin\ziconstudio-cli.exe capabilities --json
.\bin\ziconstudio-cli.exe selfcheck --json

# 浏览、筛选与搜索
.\bin\ziconstudio-cli.exe list --category=导航 --format=SVG --json
.\bin\ziconstudio-cli.exe search arrow --json
.\bin\ziconstudio-cli.exe inspect home --json

# 扫描外部图标目录 / 检查外部文件 / 导出清单
.\bin\ziconstudio-cli.exe scan .\examples\icons --json
.\bin\ziconstudio-cli.exe inspect .\examples\icons\brand\logo.png --json
.\bin\ziconstudio-cli.exe export .\release\catalog.json --json
```

完整命令、返回结构与错误码见 [docs/CLI.md](docs/CLI.md)。

## MCP 接入（AI）

`ziconstudio-mcp.exe` 走 stdio JSON-RPC 2.0，协议版本 `2024-11-05`，提供 7 个工具：

- `iconstudio_capabilities`：版本与能力说明
- `iconstudio_list_assets`：按分类 / 格式 / 关键词列出内置图标
- `iconstudio_search_assets`：关键词搜索
- `iconstudio_scan_library`：递归扫描本地 `.ico/.png/.svg` 目录
- `iconstudio_inspect_asset`：检查内置资产或外部文件
- `iconstudio_export_catalog`：导出 20 图标 catalog JSON
- `iconstudio_selfcheck`：内置目录、搜索、分类自检

通用配置：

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

参数、返回结构与错误码见 [docs/MCP_API.md](docs/MCP_API.md)。

## 从源码构建

环境：Windows x64、Lazarus + FPC 3.2.2、PascalMake（`pmmake.exe`）。在仓库根目录执行：

```powershell
pmmake pmmake.pms --build
# 或
.\scripts\build.ps1 -Pmmake <pmmake.exe 路径>
```

输出位于 `bin/`：`ziconstudio.exe`、`ziconstudio-cli.exe`、`ziconstudio-mcp.exe`。冒烟测试：

```powershell
.\scripts\smoke_test.ps1
```

打包：

```powershell
.\scripts\package.ps1
```

## 文档索引

- [docs/PRODUCT.md](docs/PRODUCT.md)：产品定义、能力范围、验收口径
- [docs/DESIGN.md](docs/DESIGN.md)：架构、服务层、构建与发布
- [docs/UI_DESIGN.md](docs/UI_DESIGN.md)：窗体结构、视觉规范、点击路径、截图清单
- [docs/CLI.md](docs/CLI.md)：全部 CLI 命令与示例
- [docs/MCP_API.md](docs/MCP_API.md)：7 个 MCP 工具参数与返回
- [docs/verification.md](docs/verification.md)：构建、冒烟、MCP 与截图验证记录
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md)：平台兼容性与未覆盖边界
- [CHANGELOG.md](CHANGELOG.md)：版本变更记录
- [llms.txt](llms.txt)：给大模型的精简项目说明

## 版本与更新

- 当前版本：v1.0.0（2026-12-28）
- 已接入 Z 系统一更新系统（Z-UpdateCenter），工具 ID：`z-iconstudio`
- 更新包命名：`Z-IconStudio-1.0.0-win64.zip`

## 许可

GPL-3.0-or-later，见 [LICENSE](LICENSE)。第三方组件说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
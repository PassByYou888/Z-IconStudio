# Z-IconStudio 2.0

> **Z 系开源工具**：Pure Free Pascal（FPC 3.2.2）+ Lazarus/LCL 的**图标与图像工作台**。同一仓库交付 **桌面工作台 `ziconstudio.exe`**、**命令行 `ziconstudio-cli.exe`** 与 **标准 MCP stdio 服务 `ziconstudio-mcp.exe`**，用于 Z 系 APP / UI 开发中的图标批量浏览、常用格式图像编辑、多尺寸 ICO 编译、ICO 图层提取与目录批处理。

- 展示与文档：<https://zpascal.net/>
- 源码仓库：[GitHub @PassByYou888/Z-IconStudio](https://github.com/PassByYou888/Z-IconStudio) · [Gitee @passbyyou888/Z-IconStudio](https://gitee.com/passbyyou888/Z-IconStudio)
- 中文版：README.md ｜ English: [README_en.md](README_en.md)

![Z-IconStudio 浅色主界面](assets/screenshots/01_main_light.png)

## 它能为你做什么

- **直接浏览一个目录**：`ziconstudio.exe --path=<目录>` 或 `--file=<文件>` 启动即扫描（最多 2000 个），按子目录分组、显示真实缩略图，支持搜索、格式筛选、收藏、排序与浅/深双主题。
- **不只图标，常用图片都能看能改**：读取 ICO / PNG / JPG / JPEG / BMP / GIF / TGA / TIFF（SVG 登记元数据）；写出 ICO / PNG / JPG / BMP / TGA / TIFF。内置图像编辑器支持缩放、裁剪、旋转 90°、水平/垂直翻转、亮度/对比度、灰度、撤销/重置与另存为。
- **把图标当产品资产处理**：多尺寸 ICO 编译器可勾选 16/24/32/48/64/128/256 px，支持 fit / stretch / crop 三种适配；ICO 图层可一键提取为 PNG；支持单张格式转换和整目录批量转换。
- **给 Agent 与脚本用**：CLI 15 个命令全部输出 UTF-8 JSON；MCP stdio 提供 15 个工具，图像处理能力与桌面工作台共享同一 Imaging 服务层。
- **工具流交付**：包含 LCL 工作台、CLI、MCP、样例素材（31 个）、实机截图、发布包与 Z-UpdateCenter 更新索引。

## 桌面工作台

启动 `ziconstudio.exe` 进入图标与图像工作台：

- **启动参数**：`--path=<目录>` / `--path <目录>` 直接浏览目录；`--file=<文件>` 打开目录并选中文件；`--theme=light|dark`；`--scenario=0..9`（演示/截图状态，8=自动打开图像编辑器，9=自动打开 ICO 编译器）。
- **目录与分组**：左侧「目录与分组」列出「全部 / ★ 收藏 / 子目录分组」，点击切换；顶部「打开目录」「刷新」重新扫描。
- **筛选与排序**：搜索框、格式下拉（ICO/PNG/JPG/BMP/GIF/TGA/TIFF/SVG）、仅看收藏、排序（默认/名称 A→Z/名称 Z→A/大小从大到小）、清空筛选、深色/浅色切换。
- **检查器**：显示格式、类型、尺寸、字节大小、透明通道；ICO 显示图层数并启用「提取 ICO 图层」；大图预览带透明混合背景。
- **操作按钮**：打开图像编辑器、编译为多尺寸 ICO、提取 ICO 图层、转换格式另存为、收藏、复制路径、缩略图尺寸（64/96/128 px）。
- **快捷键**：单击选择、双击编辑；`F` 收藏、`C` 复制路径、`Enter` 编辑、`F1` 帮助。

详细点击路径与截图清单见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。

- 浅色主界面：![浅色](assets/screenshots/01_main_light.png)
- 深色主界面：![深色](assets/screenshots/02_main_dark.png)
- ICO 编译：![ICO 编译](assets/screenshots/06_ico_compiler_light.png)

## 命令行快速开始

```powershell
# 能力与自检
.\bin\ziconstudio-cli.exe capabilities --json
.\bin\ziconstudio-cli.exe selfcheck --json
# 扫描目录（样例目录 31 个图标/图像）
.\bin\ziconstudio-cli.exe scan .\examples\sample-icons --json
# 图像信息 / 转换 / 缩放 / 裁剪
.\bin\ziconstudio-cli.exe info .\examples\sample-icons\app\zeditor.png --json
.\bin\ziconstudio-cli.exe convert .\examples\sample-icons\app\zeditor.png .\out.jpg --format=jpg --quality=92 --json
.\bin\ziconstudio-cli.exe resize .\app.png .\app_64.png --width=64 --height=64 --mode=bilinear --json
.\bin\ziconstudio-cli.exe crop .\app.png .\app_crop.png --x=0 --y=0 --width=128 --height=128 --json
# 多尺寸 ICO 编译 / 图层提取 / 批量转换 / 图标集
.\bin\ziconstudio-cli.exe compile-ico .\app.png .\app.ico --sizes=16,24,32,48,64,128,256 --fit=fit --json
.\bin\ziconstudio-cli.exe extract-ico .\app.ico --out=.\ico_layers --json
.\bin\ziconstudio-cli.exe batch .\icons --out=.\out --format=PNG --quality=92 --json
.\bin\ziconstudio-cli.exe icon-set .\app.png --out=.\app_assets --name=app --json
```

完整命令、返回结构与错误码见 [docs/CLI.md](docs/CLI.md)。

## MCP 接入（AI）

`ziconstudio-mcp.exe` 走 stdio JSON-RPC 2.0，协议版本 `2024-11-05`，提供 15 个工具：

- 元数据与目录：`iconstudio_capabilities`、`iconstudio_list_assets`、`iconstudio_search_assets`、`iconstudio_scan_library`、`iconstudio_inspect_asset`、`iconstudio_export_catalog`、`iconstudio_selfcheck`
- 图像处理：`iconstudio_image_info`、`iconstudio_convert_image`、`iconstudio_resize_image`、`iconstudio_crop_image`
- 图标工程：`iconstudio_compile_ico`、`iconstudio_extract_ico`、`iconstudio_batch_convert`、`iconstudio_generate_icon_set`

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

输出位于 `bin/`：`ziconstudio.exe`、`ziconstudio-cli.exe`、`ziconstudio-mcp.exe`。冒烟与截图：

```powershell
.\scripts\smoke_test.ps1
.\scripts\capture_screenshots.ps1
```

打包：`.\scripts\package.ps1`。

## 文档索引

- [docs/PRODUCT.md](docs/PRODUCT.md)：产品定义、能力范围、验收口径
- [docs/DESIGN.md](docs/DESIGN.md)：架构、Imaging 服务层、构建与发布
- [docs/UI_DESIGN.md](docs/UI_DESIGN.md)：窗体结构、视觉规范、点击路径、截图清单
- [docs/CLI.md](docs/CLI.md)：全部 CLI 命令与示例
- [docs/MCP_API.md](docs/MCP_API.md)：15 个 MCP 工具参数与返回
- [docs/verification.md](docs/verification.md)：构建、冒烟、MCP 与截图验证记录
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md)：平台兼容性与未覆盖边界
- [CHANGELOG.md](CHANGELOG.md)：版本变更记录
- [llms.txt](llms.txt)：给大模型的精简项目说明

## 版本与更新

- 当前版本：v2.0.0（2026-12-28）
- 已接入 Z 系统一更新系统（Z-UpdateCenter），工具 ID：`z-iconstudio`
- 更新包命名：`Z-IconStudio-2.0.0-win64.zip`

## 许可

GPL-3.0-or-later，见 [LICENSE](LICENSE)。第三方组件说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

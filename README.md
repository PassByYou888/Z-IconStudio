# Z-IconStudio 2.1

> **Z 系开源工具**：Pure Free Pascal（FPC 3.2.2）+ Lazarus/LCL 的**图标·图像·视频工作台**。同一仓库交付 **桌面工作台 `ziconstudio.exe`**、**命令行 `ziconstudio-cli.exe`**、**标准 MCP stdio 服务 `ziconstudio-mcp.exe`** 与 **Shotcut 桥接 `ziconstudio-shotcut-bridge.exe`**，用于 Z 系 APP / UI 开发中的图标/图像/视频浏览、常用格式图像编辑、多尺寸 ICO 编译、图层提取、批量转换，并通过 LingoFuse 体系串联 PaintFE 精修、Z-Shotcut-LF 视频剪辑与 Z-MediaStudio 视频播放。

- 展示与文档：<https://zpascal.net/>
- 源码仓库：[GitHub @PassByYou888/Z-IconStudio](https://github.com/PassByYou888/Z-IconStudio) · [Gitee @passbyyou888/Z-IconStudio](https://gitee.com/passbyyou888/Z-IconStudio)
- 中文版：README.md ｜ English: [README_en.md](README_en.md)

![Z-IconStudio 浅色主界面](assets/screenshots/01_main_light.png)

## 它能为你做什么

- **直接浏览一个目录**：`ziconstudio.exe --path=<目录>` 或 `--file=<文件>` 启动即扫描（最多 2000 个），按子目录分组、显示真实缩略图（视频显示 ▶ 占位），支持搜索、格式筛选、收藏、排序与浅/深双主题。
- **不只图标，图片和视频都能处理**：读取 ICO / PNG / JPG / JPEG / BMP / GIF / TGA / TIFF（SVG 登记元数据）；写出 ICO / PNG / JPG / BMP / TGA / TIFF；同时登记 MP4 / M4V / MKV / MOV / AVI / WEBM / WMV 视频资源并接入播放/剪辑入口。内置图像编辑器支持缩放、裁剪、旋转 90°、水平/垂直翻转、亮度/对比度、灰度、撤销/重置与另存为。
- **把图标当产品资产处理**：多尺寸 ICO 编译器可勾选 16/24/32/48/64/128/256 px，支持 fit / stretch / crop 三种适配；ICO 图层可一键提取为 PNG；支持单张格式转换和整目录批量转换（自动跳过视频）。
- **融入 Z 系工具体系**：
  - **PaintFE-LF 精修**：按宿主返回协议调用 PaintFE 深度编辑位图，结果另存 `<stem>_paintfe_<时间戳>.png`，取消不改原图。
  - **Z-Shotcut-LF 剪辑**：经独立 LingoFuse 桥接程序剪辑视频，导出 `<stem>_shotcut_<时间戳>.mp4/.mlt`，原视频保留。
  - **Z-MediaStudio 播放**：双击视频或点播放，以 `--play=<绝对路径>` 启动 Z-MediaStudio（需 3.1.x 带 `--play` 的版本）。
- **给 Agent 与脚本用**：CLI 19 个命令全部输出 UTF-8 JSON；MCP stdio 提供 19 个工具，全部能力共享同一服务层。
- **工具流交付**：包含 LCL 工作台、CLI、MCP、Shotcut 桥接、31 个样例图标/图像、2 个样例视频、10 张实机截图、发布包与 Z-UpdateCenter 更新索引。

## 桌面工作台

启动 `ziconstudio.exe` 进入图标·图像·视频工作台：

- **启动参数**：`--path=<目录>` / `--path <目录>` 直接浏览目录；`--file=<文件>` 打开目录并选中文件；`--theme=light|dark`；`--scenario=0..11`（演示/截图状态，8=打开图像编辑器，9=打开 ICO 编译器，10/11=视频工作台浅/深色）。
- **目录与分组**：左侧「目录与分组」列出「全部 / ★ 收藏 / 子目录分组」，点击切换；顶部「打开目录」「刷新」重新扫描。
- **筛选与排序**：搜索框、格式下拉（ICO/PNG/JPG/BMP/GIF/TGA/TIFF/SVG/MP4/MKV/MOV/AVI/WEBM/WMV）、仅看收藏、排序（默认/名称 A→Z/名称 Z→A/大小从大到小）、清空筛选、深色/浅色切换。
- **检查器**：位图显示格式、类型、尺寸、字节大小、透明通道，ICO 显示图层数；视频显示格式、类型、大小、播放与剪辑归属，并禁用图像类按钮、启用 Shotcut 剪辑/MediaStudio 播放。
- **操作按钮（两列 5 行）**：图像编辑器、编译 ICO、提取 ICO 图层、格式转换、PaintFE 精修、Shotcut 剪辑、MediaStudio 播放、缩略图尺寸（64/96/128 px）、收藏资源、复制路径。
- **快捷键**：单击选择、双击图片编辑/双击视频播放；`F` 收藏、`C` 复制路径、`Enter` 编辑、`F1` 帮助。

详细点击路径与截图清单见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。

- 浅色主界面：![浅色](assets/screenshots/01_main_light.png)
- 视频工作台：![视频工作台](assets/screenshots/09_video_light.png)
- ICO 编译：![ICO 编译](assets/screenshots/06_ico_compiler_light.png)

## 命令行快速开始

```powershell
# 能力、自检与集成状态
.\bin\ziconstudio-cli.exe capabilities --json
.\bin\ziconstudio-cli.exe selfcheck --json
.\bin\ziconstudio-cli.exe integrations --json
# 扫描目录（31 个图标/图像；2 个样例视频）
.\bin\ziconstudio-cli.exe scan .\examples\sample-icons --json
.\bin\ziconstudio-cli.exe scan .\examples\sample-videos --json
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
# 工具体系集成：PaintFE 精修 / Shotcut 剪辑 / MediaStudio 播放
.\bin\ziconstudio-cli.exe paintfe-edit .\app.png --json
.\bin\ziconstudio-cli.exe shotcut-edit .\examples\sample-videos\app_demo.mp4 --json
.\bin\ziconstudio-cli.exe play-video .\examples\sample-videos\app_demo.mp4 --json
```

集成工具可用环境变量覆盖路径：`ZICONSTUDIO_PAINTFE_EXE`、`ZICONSTUDIO_SHOTCUT_EXE`、`ZICONSTUDIO_MEDIASTUDIO_EXE`、`ZICONSTUDIO_SHOTCUT_BRIDGE_EXE`、`ZICONSTUDIO_LINGOFUSE_DIR`（也兼容 `ZSNAP_PAINTFE_EXE` / `ZSNAP_SHOTCUT_EXE` / `Z_MEDIASTUDIO_EXE`）。

完整命令、返回结构与错误码见 [docs/CLI.md](docs/CLI.md)。

## MCP 接入（AI）

`ziconstudio-mcp.exe` 走 stdio JSON-RPC 2.0，协议版本 `2024-11-05`，提供 19 个工具：

- 元数据与目录：`iconstudio_capabilities`、`iconstudio_list_assets`、`iconstudio_search_assets`、`iconstudio_scan_library`、`iconstudio_inspect_asset`、`iconstudio_export_catalog`、`iconstudio_selfcheck`
- 图像处理：`iconstudio_image_info`、`iconstudio_convert_image`、`iconstudio_resize_image`、`iconstudio_crop_image`
- 图标工程：`iconstudio_compile_ico`、`iconstudio_extract_ico`、`iconstudio_batch_convert`、`iconstudio_generate_icon_set`
- 工具体系集成：`iconstudio_integration_status`、`iconstudio_paintfe_edit`、`iconstudio_shotcut_edit`、`iconstudio_play_video`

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

输出位于 `bin/`：`ziconstudio.exe`、`ziconstudio-cli.exe`、`ziconstudio-mcp.exe`、`ziconstudio-shotcut-bridge.exe`。发布包另外携带 `bin/` 下 4 个 LingoFuse 运行时 DLL。冒烟与截图：

```powershell
.\scripts\smoke_test.ps1
.\scripts\capture_screenshots.ps1
```

打包：`.\scripts\package.ps1`（产出 `release/dist/Z-IconStudio-2.1.0-win64.zip`）。

## 文档索引

- [docs/PRODUCT.md](docs/PRODUCT.md)：产品定义、能力范围、验收口径
- [docs/DESIGN.md](docs/DESIGN.md)：架构、Imaging 服务层、集成桥接、构建与发布
- [docs/UI_DESIGN.md](docs/UI_DESIGN.md)：窗体结构、视觉规范、点击路径、截图清单
- [docs/CLI.md](docs/CLI.md)：全部 CLI 命令与示例
- [docs/MCP_API.md](docs/MCP_API.md)：19 个 MCP 工具参数与返回
- [docs/verification.md](docs/verification.md)：构建、冒烟、MCP 与截图验证记录
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md)：平台兼容性与未覆盖边界
- [CHANGELOG.md](CHANGELOG.md)：版本变更记录
- [llms.txt](llms.txt)：给大模型的精简项目说明

## 版本与更新

- 当前版本：v2.1.0（2026-12-28）
- 已接入 Z 系统一更新系统（Z-UpdateCenter），工具 ID：`z-iconstudio`
- 更新包命名：`Z-IconStudio-2.1.0-win64.zip`

## 许可

GPL-3.0-or-later，见 [LICENSE](LICENSE)。第三方组件说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
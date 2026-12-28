# Z-IconStudio 2.3.0

> **Z 系开源工具**：Pure Free Pascal（FPC 3.2.2）+ Lazarus/LCL 的**图标编辑器 · 图标/图像/视频工作台**。同一仓库交付 **桌面工作台 `ziconstudio.exe`**、**命令行 `ziconstudio-cli.exe`**、**标准 MCP stdio 服务 `ziconstudio-mcp.exe`** 与 **Shotcut 桥接 `ziconstudio-shotcut-bridge.exe`**。它用于 Z 系 APP / UI 开发中的图标创作、精修、浏览、常用格式图像编辑、多尺寸 ICO 编译与批量转换，并通过 LingoFuse 体系串联 **zSD Studio（SD.Cpp Studio / stable-diffusion.cpp）AI 生图**、PaintFE 精修、Z-Shotcut-LF 视频剪辑与 Z-MediaStudio 视频播放。

- 展示与文档：<https://zpascal.net/>
- 源码仓库：[GitHub @PassByYou888/Z-IconStudio](https://github.com/PassByYou888/Z-IconStudio) · [Gitee @passbyyou888/Z-IconStudio](https://gitee.com/passbyyou888/Z-IconStudio)
- 中文版：README.md ｜ English: [README_en.md](README_en.md)

![Z-IconStudio 浅色主界面](assets/screenshots/01_main_light.png)

## 它能为你做什么

- **直接浏览一个目录**：`ziconstudio.exe --path=<目录>` 或 `--file=<文件>` 启动即扫描（最多 2000 个），按子目录分组、显示真实缩略图（视频显示 ▶ 占位），支持搜索、格式筛选、收藏、排序与浅/深双主题。
- **AI 生成透明图标（v2.2 新增）**：点击「✨ AI 生成图标」，输入图标主题后由本地 **zSD Studio / SD.Cpp Studio**（`zSDStudio.exe`，stable-diffusion.cpp）出图。提示词自动强制纯黑背景 `#000000`、居中单体、高对比、无文字无阴影无外发光；推荐模型 `z-image-turbo`（实测纯黑背景最稳），生成后自动把纯黑/近黑背景 chroma key 转透明（默认边缘连通模式，保留内部暗色细节；柔边还原 + 去黑边），并可定尺 256/128/64 输出透明 PNG。**不使用豆包图像模型。**
- **纯算法快速分类 + 本地 LLM 精细分类（v2.3 新增）**：点击「▦ 智能分类」对当前目录位图批量执行 19 维视觉特征 + 规则/最近原型分类（毫秒级，角色含 `ui_glyph` / `color_tile` / `banner` / `photo`，并给出线稿、扁平彩色、渐变/丰富、像素、玻璃、霓虹、3D 等风格）；灰区或不确定项再点「✨ AI 精分」，由本地 Z-AgentHub（默认 `http://127.0.0.1:19100/v1/chat/completions`，模型 `local/qwen3-vl-4b-instruct`）做精细语义分类，失败时自动保留算法结果。分类结果按“绝对路径 + 大小 + 修改时间”缓存，卡片第三行直接显示角色、风格、置信度与 AI 标记；核心库 `Z.Learn.IconClassify.pas` 纯 Pascal、无 CoreLibrary/ALGLIB 依赖，已通过 Windows/Linux FPC 与 Delphi 双编译器编译。本地视觉模型实测：31 个样例全量精分 31/31 成功、约 30.7 秒，默认灰区模式仅 1 项触发 LLM、约 1.6 秒，单图精分约 1.21 秒；详见 [docs/verification.md](docs/verification.md)。
- **任意黑底图转透明**：右侧「◧ 黑底转透明」或 `chroma-key` 命令，支持全局/边缘两种色键模式、容差/柔边/颜色去污，输出 `_transparent.png` 不覆盖源图。
- **不只图标，图片和视频都能处理**：读取 ICO / PNG / JPG / JPEG / BMP / GIF / TGA / TIFF（SVG 登记元数据）；写出 ICO / PNG / JPG / BMP / TGA / TIFF；登记 MP4 / M4V / MKV / MOV / AVI / WEBM / WMV 视频资源并接入播放/剪辑入口。内置图像编辑器支持缩放、裁剪、旋转 90°、水平/垂直翻转、亮度/对比度、灰度、撤销/重置与另存为。
- **把图标当产品资产处理**：多尺寸 ICO 编译器可勾选 16/24/32/48/64/128/256 px，支持 fit / stretch / crop 三种适配；ICO 图层可一键提取为 PNG；独立的「格式转换…」批量对话框支持转出/转入两个方向与整目录批量转换（自动跳过视频）。
- **融入 Z 系工具体系**：
  - **zSD Studio AI 生图**：HTTP API `http://127.0.0.1:8795`（异步任务、轮询、下载），未运行时可自动拉起 `zSDStudio.exe --api-only`。
  - **PaintFE-LF 精修**：按宿主返回协议调用 PaintFE 深度编辑位图，结果另存 `<stem>_paintfe_<时间戳>.png`，取消不改原图。
  - **Z-Shotcut-LF 剪辑**：经独立 LingoFuse 桥接程序剪辑视频，导出 `<stem>_shotcut_<时间戳>.mp4/.mlt`，原视频保留。
  - **Z-MediaStudio 播放**：双击视频或点播放，以 `--play=<绝对路径>` 启动 Z-MediaStudio（需 3.1.x 带 `--play` 的版本）。
- **给 Agent 与脚本用**：CLI 23 个命令全部输出 UTF-8 JSON；MCP stdio 提供 23 个工具，全部能力共享同一服务层。
- **工具流交付**：包含 LCL 工作台、CLI、MCP、Shotcut 桥接、31 个样例图标/图像、2 个样例视频、22 张实机截图与 1 段分类演示 GIF、分类核心库、假 zSD 服务测试夹具、发布包与 Z-UpdateCenter 更新索引。

## 桌面工作台

启动 `ziconstudio.exe` 进入图标编辑器 · 图标·图像·视频工作台：

- **启动参数**：`--path=<目录>` / `--path <目录>` 直接浏览目录；`--file=<文件>` 打开目录并选中文件；`--theme=light|dark`；`--scenario=0..15`（演示/截图状态，8=打开图像编辑器，9=打开 ICO 编译器，10/11=视频工作台浅/深色，12/13=AI 生成图标对话框浅/深色，14/15=格式转换对话框浅/深色）。
- **目录与分组**：左侧「目录与分组」列出「全部 / ★ 收藏 / 子目录分组」，点击切换；顶部「打开目录」「刷新」重新扫描。
- **筛选与排序**：搜索框、格式下拉（ICO/PNG/JPG/BMP/GIF/TGA/TIFF/SVG/MP4/MKV/MOV/AVI/WEBM/WMV）、仅看收藏、排序（默认/名称 A→Z/名称 Z→A/大小从大到小）、清空筛选、深色/浅色切换。
- **检查器**：位图显示格式、类型、尺寸、字节大小、透明通道，ICO 显示图层数；视频显示格式、类型、大小、播放与剪辑归属，并禁用图像类按钮、启用 Shotcut 剪辑/MediaStudio 播放。
- **操作按钮（两列 7 行 14 个）**：图像编辑器、编译 ICO、提取 ICO 图层、格式转换…、PaintFE 精修、Shotcut 剪辑、MediaStudio 播放、缩略图尺寸（64/96/128 px）、收藏资源、复制路径、**✨ AI 生成图标**、**◧ 黑底转透明**、**▦ 智能分类**、**✨ AI 精分**（AI 按钮常驻可用，黑底转透明仅对位图启用；分类仅对当前目录位图生效，灰区项会在状态栏提示）。
- **格式转换对话框**（`Z.IconStudio.FormatConvertForm.lfm + .pas` 成对，1040×760 `bsDialog` 居中模态）：左侧 `TCheckListBox` 勾选源文件，默认载入当前目录栅格图片，可「＋ 添加文件…（多选）」「添加目录…（递归扫描）」「全选 / 全不选」；右侧先明确「转出：源文件 → 其他格式」或「转入：外部/其他格式 → 工作台输入格式（PNG / ICO）」并选择目标格式（PNG / JPG / BMP / TGA / TIFF / ICO，JPG 可设 70/82/92 质量），输出目录可手填或浏览；按勾选项批量转换，自动创建输出目录，同名/同路径自动追加 `_converted` 与序号，不覆盖源文件；结果逐条写入只读日志并显示成功/失败统计，关闭后主界面自动刷新并定位输出目录结果；支持 ESC 关闭。
- **AI 生成图标对话框**（`.lfm + .pas` 成对）：图标主题、风格（扁平高对比/玻璃/霓虹/3D）、模型（默认 `z-image-turbo`）、尺寸（默认 512×512）、步数（默认 8）、CFG（1.0）、种子（-1 随机）、自动纯黑底→透明（默认勾选）、色键容差 16、柔边 48、色键模式（默认边缘连通/护内部暗色）、成品尺寸（默认 256×256）、边缘去黑边、保留黑底母版；生成在后台线程执行，主线程 `Synchronize` 回填状态，完成后自动返回工作台并选中新图标。
- **快捷键**：单击选择、双击图片编辑/双击视频播放；`F` 收藏、`C` 复制路径、`Enter` 编辑、`F1` 帮助。

详细点击路径与截图清单见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。

- 浅色主界面：![浅色](assets/screenshots/01_main_light.png)
- AI 生成图标对话框：![AI 图标](assets/screenshots/11_ai_dialog_light.png)
- AI 真实生成结果：![AI 成功](assets/screenshots/13_ai_success_light.png)
- 视频工作台：![视频工作台](assets/screenshots/09_video_light.png)
- ICO 编译：![ICO 编译](assets/screenshots/06_ico_compiler_light.png)
- 格式转换对话框：![格式转换](assets/screenshots/15_format_convert_light.png)
- 智能分类 + AI 精分（浅色）：![分类浅色](assets/screenshots/17_classify_ai_light.png)
- 智能分类 + AI 精分（深色）：![分类深色](assets/screenshots/18_classify_ai_dark.png)
- 本地 LLM 分类实机演示（智能分类 → AI 精分，5 帧 GIF）：![LLM 分类演示](assets/screenshots/zicon-llm-classify-demo.gif)
- 灰区横幅样本地 LLM 精分结果：![LLM 精分结果](assets/screenshots/21_classify_banner_llm_light.png)
- Z-AgentHub GPU 后端运行状态快照：![GPU 后端状态](assets/screenshots/22_gpu_backend_status.png)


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
# zSD Studio AI 生成透明图标 / 黑底转透明（v2.2 新增）
.\bin\ziconstudio-cli.exe sd-status --json
.\bin\ziconstudio-cli.exe sd-generate-icon "friendly robot head with expressive cyan eyes and a small antenna" --style=flat --model=z-image-turbo --icon-size=256 --outdir=.\output\icons --keep-raw --json
.\bin\ziconstudio-cli.exe chroma-key .\raw_black.png .\icon_transparent.png --color=#000000 --tolerance=16 --softness=48 --mode=edge --json
# 图标/小图智能分类（v2.3 新增；默认纯算法，--deep/--ai 再调用本地 LLM 精细分类）
.\bin\ziconstudio-cli.exe classify .\examples\sample-icons --json
.\bin\ziconstudio-cli.exe classify .\icons --mode=gray --deep --out=.\classify.json --json
.\bin\ziconstudio-cli.exe classify .\app.png --deep --json
# 工具体系集成：PaintFE 精修 / Shotcut 剪辑 / MediaStudio 播放
.\bin\ziconstudio-cli.exe paintfe-edit .\app.png --json
.\bin\ziconstudio-cli.exe shotcut-edit .\examples\sample-videos\app_demo.mp4 --json
.\bin\ziconstudio-cli.exe play-video .\examples\sample-videos\app_demo.mp4 --json
```

集成工具可用环境变量覆盖路径：`ZICONSTUDIO_PAINTFE_EXE`、`ZICONSTUDIO_SHOTCUT_EXE`、`ZICONSTUDIO_MEDIASTUDIO_EXE`、`ZICONSTUDIO_SHOTCUT_BRIDGE_EXE`、`ZICONSTUDIO_LINGOFUSE_DIR`（也兼容 `ZSNAP_PAINTFE_EXE` / `ZSNAP_SHOTCUT_EXE` / `Z_MEDIASTUDIO_EXE`）。

zSD Studio / SD.Cpp Studio 相关环境变量：

- `ZICONSTUDIO_SDSTUDIO_EXE`（或 `ZSDSTUDIO_EXE` / `ZSTUDIO_SD_EXE`）：指定 `zSDStudio.exe`；未设置时自动探测 exe 同目录/相邻 `zSDCPP-LF\deploy\zSDStudio.exe` 等。
- `ZICONSTUDIO_SD_API_URL`（或 `ZSDCPP_API_URL` / `Z_SD_API_URL`）：默认 `http://127.0.0.1:8795`。
- `ZICONSTUDIO_SD_API_TOKEN`（或 `ZSDCPP_API_TOKEN`）：Bearer / X-API-Key 令牌（服务端启用鉴权时）。
- `ZICONSTUDIO_SD_BACKEND`：自动拉起时的后端，默认 `auto`（GPU/CPU 由 zSD Studio 决定）。
- `ZICONSTUDIO_SD_MODELS_DIR`（或 `ZSDCPP_MODELS_DIR` / `ZSD_MODELS_DIR`）：模型根目录；未设置时自动探测 `<盘>:\SD_Models` 等已含模型包的目录。

分类 LLM 兜底（Z-AgentHub）相关环境变量：

- `ZICONSTUDIO_AGENTHUB_URL`（或 `ZAGENTHUB_URL`）：Z-AgentHub 基础地址，默认 `http://127.0.0.1:19100`，**不要带 `/v1/chat/completions`**。
- `ZICONSTUDIO_VISION_MODEL`（或 `ZAGENTHUB_VISION_MODEL`）：视觉模型名，默认 `local/qwen3-vl-4b-instruct`。
- `ZICONSTUDIO_AGENTHUB_TOKEN`（或 `ZAGENTHUB_TOKEN`）：需要鉴权时传入的令牌。

完整命令、返回结构与错误码见 [docs/CLI.md](docs/CLI.md)。

## MCP 接入（AI）

`ziconstudio-mcp.exe` 走 stdio JSON-RPC 2.0，协议版本 `2024-11-05`，提供 23 个工具：

- 元数据与目录：`iconstudio_capabilities`、`iconstudio_list_assets`、`iconstudio_search_assets`、`iconstudio_scan_library`、`iconstudio_inspect_asset`、`iconstudio_export_catalog`、`iconstudio_selfcheck`
- 图像处理：`iconstudio_image_info`、`iconstudio_convert_image`、`iconstudio_resize_image`、`iconstudio_crop_image`
- 图标工程：`iconstudio_compile_ico`、`iconstudio_extract_ico`、`iconstudio_batch_convert`、`iconstudio_generate_icon_set`
- 工具体系集成：`iconstudio_integration_status`、`iconstudio_paintfe_edit`、`iconstudio_shotcut_edit`、`iconstudio_play_video`
- AI 图标与色键：`iconstudio_sd_status`、`iconstudio_generate_icon`、`iconstudio_chroma_key`
- 智能分类（v2.3 新增）：`iconstudio_classify`（`path`、`mode=gray|all`、`deep`、`outFile`）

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

冒烟测试会使用 `tests/fake_zsd_server.py` 与 `tests/fixtures/raw_black_icon.png` 启动本地假 zSD HTTP 服务，验证图标提示词、纯黑底转透明、鉴权、失败处理与 MCP 工具链，不需要真实 GPU。

打包：`.\scripts\package.ps1`（产出 `release/dist/Z-IconStudio-2.3.0-win64.zip`）。

## 文档索引

- [docs/PRODUCT.md](docs/PRODUCT.md)：产品定义、能力范围、验收口径
- [docs/DESIGN.md](docs/DESIGN.md)：架构、Imaging/SDStudio 服务层、集成桥接、构建与发布
- [docs/UI_DESIGN.md](docs/UI_DESIGN.md)：窗体结构、视觉规范、点击路径、截图清单
- [docs/CLI.md](docs/CLI.md)：全部 CLI 命令与示例
- [docs/MCP_API.md](docs/MCP_API.md)：23 个 MCP 工具参数与返回
- [docs/verification.md](docs/verification.md)：构建、冒烟、真实 GPU 生图、GUI 自动化与截图验证记录
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md)：平台兼容性与未覆盖边界
- [CHANGELOG.md](CHANGELOG.md)：版本变更记录
- [llms.txt](llms.txt)：给大模型的精简项目说明

## 版本与更新

- 当前版本：v2.3.0（2026-12-28）
- 已接入 Z 系统一更新系统（Z-UpdateCenter），工具 ID：`z-iconstudio`
- 更新包命名：`Z-IconStudio-2.3.0-win64.zip`

## 许可

GPL-3.0-or-later，见 [LICENSE](LICENSE)。第三方组件说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

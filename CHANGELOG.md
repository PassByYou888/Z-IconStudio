# Changelog

## v2.2.3 (2026-12-28)

- 修复主工作台资源列表卡片图标溢出的核心缺陷：切换缩略图档位（96 → 128 → 64 → 96 px）时 `FThumbs` 缓存未随 `PreviewBox` 失效，缩回小档位后仍按旧的大尺寸位图绘制，导致图标越出卡片预览框并压到卡片边缘/文字区。现 `BtnCycleSizeClick` 在切换档位后先 `FreeThumbs` 并重建缓存数组，再重排网格，每档都按新 `PreviewBox` 重新生成缩略图。
- 卡片绘制增加防御性尺寸约束：`GridAssetsDrawCell` 中若缩略图任一边仍大于卡片预览框 `Box`，按 `Min(Box/W, Box/H)` 等比缩到框内并居中 `StretchDraw`，保证任何来源/DPI 下图标都不会溢出卡片。
- 实机回归：1360×880 浅色下连续真实点击「缩略图」按钮完成 96 → 128 → 64 → 96 三档循环，128 px 大图与 64 px 小图均完整落在各自卡片预览框内，无越界、无残影；冒烟测试增至 **61 项全部 PASS**（新增缩略图缓存失效与卡片适配防御契约 2 项）；版本号升级为 v2.2.3；重拍 16 张 P0 截图。

## v2.2.2 (2026-12-28)

- 新增独立格式转换对话框 `TFormatConvertForm`（`src/Z.IconStudio.FormatConvertForm.lfm + .pas`，1040×760，`BorderStyle=bsDialog`、`Position=poMainFormCenter`、Min 980×740），替换主界面原先直接弹保存框的单一路径；主界面按钮改为「⇄ 格式转换…」，新增 `--scenario=14`（浅色）/`15`（深色）自动打开。
  - 左栏源文件 `TCheckListBox`（列出 RootPath 下全部栅格图片，默认勾选入口文件），支持「＋ 添加文件…（多选）」「📁 添加目录…（递归扫描）」「全选」「全不选」与实时勾选计数。
  - 右栏转换方向单选「转出：源文件 → 其他格式（另存副本）」/「转入：外部/其他格式 → 工作台输入格式（PNG / ICO）」；切换方向重建目标格式列表（转出 PNG/JPG/BMP/TGA/TIFF/ICO；转入 PNG/ICO）；JPG 质量 70/82/92 仅在转出 JPG 可用；输出目录可手填或「浏览…」选择；摘要面板实时汇总。
  - 批量转换按勾选项执行，自动创建输出目录；同名/同路径依次追加 `_converted`、`_converted_2`… 不覆盖源文件；ICO 目标编译 16–256 七层；结果逐条写入只读日志并显示成功/失败统计；转换期间禁用控件并显示进度；完成后主界面自动刷新并定位输出（输出在 RootPath 外时自动载入输出目录）；ESC 关闭。
- 修复实机点击发现的关键交互缺陷：当前 LCL/Win32 下 `TCheckListBox.ItemHeight` 在窗体创建后会被重置为 20px，而复选框仍按 30px 绘制，导致鼠标点击行与可见行向上漂移（点第 2 行实际切换第 3 行）。改为在 `FormShow` 句柄就绪后重新设置 `ItemHeight := 30`，真实点击逐行验证一致。
- 布局与主题细修：目标格式提示改为自动换行并完整显示 ICO 七层说明；右侧设置区下移 6px 并压缩结果区；转换完成状态栏重新在 `UpdateSummary` 后写入；深色模式下切换转出/转入后重新应用主题色，修复聚焦单选文字变黑不可读。
- 实机逐按钮验收：多选勾选、转出/转入切换、ICO 七层与 JPG 82 质量选择、全选/全不选、添加文件（真实写入 32 项）、添加目录（真实添加）、浏览输出目录（改写路径）、批量导 PNG/JPG 与第二次 `_converted` 防覆盖、转入 ICO 3 文件、未勾选/空输出目录保护提示、ESC 与关闭返回主界面均通过并截图目检。
- 冒烟测试增至 **59 项全部 PASS**（新增格式转换 `.lfm + .pas` 独立窗体与主界面入口/输出定位契约）；新增 `assets/screenshots/15_format_convert_light.png` 与 `16_format_convert_dark.png`，共 16 张 P0 单窗口截图；版本号升级为 v2.2.2。CLI/MCP 契约不变（仍为 22 命令 / 22 工具）。
## v2.2.1 (2026-12-28)

- 工程化窗口缩放与响应式布局整改：主窗体、图像编辑器、ICO 编译器新增显式 `LayoutResponsive`（`FormShow` + `OnResize`），拖动窗口时控件实时重排，不再错位、重叠、截断或留下大片空白。
  - 主窗体：页头徽标右对齐、按宽度收标题；工具栏提示贴主题按钮并可隐藏/省略；侧栏自底向上排底部提示/当前目录/概览/分组；中央表格按可用宽度动态计算列数与卡片宽度；检查器自底向上排底部提示与 12 个两列等宽按钮、预览吃剩余高度；状态栏三段按宽度重算。最小尺寸调整为 1200×780。
  - 图像编辑器：顶部 9 个按钮在窄窗自动两行换行并动态调整工具栏高度；底部提示与右侧标题/源文件名按宽省略；工作流说明按剩余高度切换完整/紧凑文案；最小尺寸调整为 960×680。
  - ICO 编译器：左栏在 320–420px 间按 42% 宽度自适应，底部来源/摘要贴底，预览吃剩余宽高，右栏控件与结果区宽度重算。
- 修复图像编辑器真实缺陷：`FUndo` 动态数组未初始化导致旋转/灰度/重置逻辑异常或窗口消失（`FormCreate` 补 `SetLength(FUndo, 8)`）；`TBitmap` 复用后直接写 `ScanLine` 造成预览缓存不刷新，旋转/灰度/翻转/调色后屏显仍是旧图，现改为每次重绘重建位图（主窗体大图预览与 ICO 编译器预览同步修复）。
- 交互补强：图像编辑器与 ICO 编译器增加 `KeyPreview`，支持 ESC 关闭（编辑器另支持 Ctrl+Z 撤销），模态返回链路可逐级回退。
- 实机点击回归：主窗体（目录浏览/选卡预览/复制路径/提取 ICO/格式转换/AI 对话框/黑底转透明）、图像编辑器（旋转/翻转/灰度/撤销/重置/裁剪/缩放/亮度对比度/适应窗口/1:1/另存为对话框/跳转 ICO 编译器/关闭）、ICO 编译器（尺寸开关/编译保存/关闭）全部通过；运行中连续缩放无残影错位；冒烟测试 57 项全 PASS。
- 重拍 14 张 P0 单窗口截图（含新版响应式布局），版本号升级为 v2.2.1。
- 认证与可视化：本次仅修改桌面 UI 与渲染路径，不改 CLI/MCP 契约（仍为 22 命令 / 22 工具）。

## v2.2.0 (2026-12-28)

- 定位校正：明确 Z-IconStudio 是「图标编辑器 / 图标·图像·视频工作台」，ICO 编译器是其图标资产产出能力之一。
- 新增 `Z.IconStudio.SDStudio.pas`（纯 FCL + fphttpclient + fpjson）：接入 Z 系本地生图工具 **zSD Studio / SD.Cpp Studio**（`zSDStudio.exe`，stable-diffusion.cpp）。
  - HTTP 异步任务：`GET /health`、`POST /v1/jobs`、轮询 `GET /v1/jobs/{id}`、下载 `/v1/jobs/{id}/images/0`；支持 API token（Bearer / X-API-Key）、超时与结构化错误码（`sd_service_unavailable`、`sd_timeout`、`sd_unauthorized` 等）。
  - 未检测到服务时可自动拉起 `zSDStudio.exe --api-only --api-host=... --api-port=... --backend=... [--models=...]`；Windows 使用 `CreateProcessW`（`bInheritHandles=False`、`CREATE_NEW_PROCESS_GROUP | CREATE_NO_WINDOW`）脱离启动，避免子进程继承调用方 stdout 管道导致 CLI 挂住。模型根目录自动探测 `\SD_Models`、`\zSDCPP-LF\deploy\models`、`\zSDCPPStudio_Demo\Binary\models`，也支持 `ZICONSTUDIO_SD_MODELS_DIR` / `ZSDCPP_MODELS_DIR` / `ZSD_MODELS_DIR`。
  - 图标提示词模板：强制单体居中、纯黑背景 `#000000`、高对比剪影、无文字/无阴影/无外发光/无渐变背景/无边框；负向词禁止白底、灰底、网格、多图标、光晕、投影等。
  - 色键转透明 `ChromaKeyImage`：支持 `global`（全局）与 `edge`（仅边缘连通，保护内部暗色）两种模式，默认 `edge`；支持容差、柔边还原、黑边颜色去污与统计输出。默认 `z-image-turbo`（实测纯黑底最稳）；turbo/schnell 默认 4 步、flux 默认 20 步、其余 8 步；默认 CFG 1.0。
- GUI 新增模态对话框 `Z.IconStudio.AiIconDialog.pas/.lfm`（860×640，正文 ≥12pt）：主题/风格/模型/尺寸/步数/CFG/种子/自动转透明/容差/柔边/色键模式/成品尺寸/去黑边/保留黑底母版；后台线程 `TGenThread` 生图，`Synchronize` 回主线程，完成后自动回到工作台并选中新图标。
- 主界面操作区扩为两列 6 行 12 按钮：新增「✨ AI 生成图标」「◧ 黑底转透明」；新增 `--scenario=12/13` AI 对话框浅/深色场景。
- CLI 扩展到 22 命令：新增 `sd-status`、`sd-generate-icon`、`chroma-key`；MCP 扩展到 22 工具：新增 `iconstudio_sd_status`、`iconstudio_generate_icon`、`iconstudio_chroma_key`。
- `integrations` 新增 `sdstudio` 探活块；`selfcheck` 更新为 7 个检查项；`capabilities` 输出 22 命令 / 22 工具与 zSD Studio 环境变量。
- 新增测试夹具：`tests/fake_zsd_server.py`（支持 token、录制请求体、模拟 job/image 失败）与 `tests/fixtures/raw_black_icon.png`；冒烟测试扩为 **57 项全部 PASS**。
- 真实 GPU 验证（GPU / CUDA）：`z-image-turbo` 512×512 8 步约 10.9–20.7 秒生成纯黑底彩色机器人图标，`edge` 模式背景 corner alpha=0 且深色面部保留；首次加载模型约 60–76 秒。真实 GUI 自动化从对话框生成 256×256 透明图标并落盘。
- 重拍/新增 14 张 P0 单窗口截图；发布包升级为 `Z-IconStudio-2.2.0-win64.zip`。

## v2.1.0 (2026-12-28)

- 工作台升级为「图标·图像·视频工作台」：目录扫描扩展为 16 类扩展名（新增 MP4/M4V/MKV/MOV/AVI/WEBM/WMV 视频资源），视频以 `kind:"video"` 登记并显示 ▶ 占位缩略图。
- 接入 Z 系工具体系（LingoFuse / 宿主协议）：
  - PaintFE-LF 图片深度精修：`PaintFE.Editor.Host` 宿主返回协议，自动另存 `<stem>_paintfe_<时间戳>.png`，取消不改原图。
  - Z-Shotcut-LF 视频剪辑：新增独立桥接程序 `ziconstudio-shotcut-bridge.exe`（`Z.Shotcut.LF.Client` + Shotcut.Video.Host + LingoFuse 运行时），剪辑输出 `<stem>_shotcut_<时间戳>.mp4/.mlt`。
  - Z-MediaStudio 视频播放：以 `--play=<绝对路径>` 拉起播放器（双击视频或点击播放按钮）。
- 集成路径解析支持环境变量覆盖与自动探测：`ZICONSTUDIO_PAINTFE_EXE` / `ZSNAP_PAINTFE_EXE`、`ZICONSTUDIO_SHOTCUT_EXE` / `ZSNAP_SHOTCUT_EXE`、`ZICONSTUDIO_MEDIASTUDIO_EXE` / `Z_MEDIASTUDIO_EXE`、`ZICONSTUDIO_SHOTCUT_BRIDGE_EXE`、`ZICONSTUDIO_LINGOFUSE_DIR`。
- 主界面操作区改为两列 5 行 10 按钮；视频检查器禁用图像类按钮、启用 Shotcut 剪辑与 MediaStudio 播放；格式筛选加入视频类型；新增 `--scenario=10/11` 视频工作台浅/深色场景。
- CLI 扩展至 19 命令：新增 `integrations`、`paintfe-edit`、`shotcut-edit`、`play-video`；MCP 扩展至 19 工具：新增 `iconstudio_integration_status`、`iconstudio_paintfe_edit`、`iconstudio_shotcut_edit`、`iconstudio_play_video`。
- 批量转换自动跳过视频资源；`selfcheck` 新增 `integration_status_contract`（5 项检查）。
- 新增 `examples/sample-videos/` 2 个 ffmpeg 合成真实 MP4 样例；新增测试辅助 `tests/fake_paintfe.lpr`、`tests/fake_mediastudio.lpr`。
- 冒烟测试扩展为 37 项全部 PASS；重拍 10 张单窗口截图；打包升级为 `Z-IconStudio-2.1.0-win64.zip`（含 4 个 exe、4 个 LingoFuse DLL、样例视频与 10 张截图）。
- 同步修改本机 Z-MediaStudio 源码以支持 `PlayFile` 与 `--play=<file>`（官方 3.1.0 发布版尚未包含该参数）。

## v2.0.0 (2026-12-28)

- 应用级支持：桌面工作台新增 `--path=<目录>` / `--file=<文件>` 启动参数，直接扫描并浏览真实目录中的图标与图像（最多 2000 个，递归 8 层）。
- 新增 `Z.IconStudio.Imaging.pas` 纯 FCL FPImage 图像核心：读取 ICO/PNG/JPG/JPEG/BMP/GIF/TGA/TIFF（SVG 元数据），写出 ICO/PNG/JPG/BMP/TGA/TIFF；自研 ICO 解析与多尺寸编码（≤128 BMP DIB，256 PNG 压缩图层）。
- 新增图像变换：高质量缩放、裁剪、旋转 90°、水平/垂直翻转、亮度/对比度/灰度、方形适配（fit/stretch/crop）。
- 主窗体重构为专业工作台：目录分组侧栏、真实缩略图网格、检查器（尺寸/大小/透明通道/ICO 图层）、格式/搜索/收藏/排序、双主题、8 张实机截图。
- 新增 `TImageEditorForm`（图像编辑器）：缩放、裁剪、旋转、翻转、灰度、亮度/对比度、撤销/重置、另存 PNG/JPG/BMP/TGA/TIFF/ICO。
- 新增 `TIcoCompilerForm`（ICO 编译器）：多尺寸勾选（16/24/32/48/64/128/256）、适配方式、源图预览与保存。
- CLI 扩展到 15 个命令：新增 info/convert/resize/crop/compile-ico/extract-ico/batch/icon-set。
- MCP 扩展到 15 个工具：新增 iconstudio_image_info/convert_image/resize_image/crop_image/compile_ico/extract_ico/batch_convert/generate_icon_set。
- 新增 `examples/sample-icons/` 31 个样例素材（含 4 个 7 层 ICO）与 `scripts/make_sample_icons.py`。
- 冒烟测试 24 项全部 PASS，打包版本升级为 2.0.0。

## v1.0.0 (2026-12-28)

- 从 LCL-UI-Lab Lab46 剥离图标与资源浏览器，独立开源发布。
- 内置 20 个图标目录、分类/格式/搜索/收藏、浅深双主题。
- CLI 7 命令、MCP 7 工具、截图 4 张、双平台 Release 与 Z-UpdateCenter 接入。
# UI 设计 · Z-IconStudio 2.2

## 窗体清单

- 主窗体 `TIconStudioForm`（`Z.IconStudio.Form.lfm/.pas`），1360×880，Min 1200×780，Microsoft YaHei。
- 图像编辑器 `TImageEditorForm`（`Z.IconStudio.ImageEditor.lfm/.pas`），1080×760，Min 960×680。
- ICO 编译器 `TIcoCompilerForm`（`Z.IconStudio.IcoCompiler.lfm/.pas`），820×600，Min 760×520。
- AI 生成图标 `TAiIconDialog`（`Z.IconStudio.AiIconDialog.lfm/.pas`，v2.2 新增），860×640，模态对话框，全部字体 `Font.Height=-16`（约 12pt）。

全部为 `.lfm + .pas` 成对，运行期只建计时器与临时对话框，不在代码里批量创建界面控件。

## 主窗体信息架构

- 顶部标题栏 68px：标题「Z-IconStudio · 图标·图像·视频工作台」、副标题「图标·图像·视频工作台 · zSD Studio AI 生图（纯黑底→透明）· PaintFE 精修 · Shotcut 剪辑 · MediaStudio 播放」、版本徽标 v2.2.1。
- 工具栏 60px：搜索框、格式下拉（全部/ICO/PNG/JPG/BMP/GIF/TGA/TIFF/SVG/MP4/MKV/MOV/AVI/WEBM/WMV）、打开目录…、刷新、仅看收藏、排序、清空筛选、深色/浅色切换、快捷键提示。
- 左侧栏 260px：目录与分组列表（全部/★收藏/子目录）、资源概览（总数/显示/收藏/格式/排序）、当前浏览目录、操作说明（含 `--path` / `--file`、视频交付与 AI 生成图标说明）。
- 中央 760px：标题「图标 / 图像 / 视频资源 · N 个」、4 列真实缩略图网格（TDrawGrid 自绘卡片，视频显示 ▶ 视频占位与「视频 · MP4」），空状态提示。
- 右侧检查器 340px：名称、分组/格式/类型、尺寸或视频大小、通道/图层或播放/剪辑归属、预览或视频占位（两行折行提示）、路径、说明、**两列 6 行共 12 个操作按钮**。
- 底部状态栏：消息 / 可见与收藏计数 / 格式与排序 / `MCP：ziconstudio-mcp · CLI：ziconstudio-cli · AI：zSD Studio`。

## AI 生成图标对话框（v2.2）

- 标题栏：`AI 生成图标 — zSD Studio · 纯黑底转透明`；副标题「本地 SD.Cpp Studio 模型 · 强制纯黑底 · 自动色键去底与去黑边 · 可选方形定尺」。
- 表单：图标主题（提示词）、风格（扁平高对比/玻璃/霓虹/3D）、模型（默认 `z-image-turbo`）、生成尺寸（512/384/256）、步数（默认 8）、CFG（默认 1.0）、种子（默认 -1 随机）、自动纯黑底→透明（默认勾选）、色键容差（默认 16）、柔边范围（默认 48）、色键模式（默认「边缘连通（护内部暗色）」在前，「全局色键（含内部空洞）」在后）、成品图标尺寸（默认 256×256，可选 512/256/128/64/不缩放）、边缘去黑边（颜色去污，默认勾选）、保留黑底母版（另存 `*_raw.png`，默认不勾选）。
- 底部提示条解释提示词契约（pure solid black background `#000000`、single centered icon、no text / shadow / outer glow / gradient background、generous margin）与自动拉起/后续编译 ICO/PaintFE 流程；状态栏初始文案提示首次加载模型可能 30–120 秒及 `ZICONSTUDIO_SD_MODELS_DIR`。
- 按钮：`✨ 生成图标`（生成中禁用，成功后变为 `✨ 再生成一张`）、`关闭`（成功后变为 `完成`）；生成在 `TGenThread` 后台线程执行，`Synchronize` 回主线程刷新状态，错误码映射为可读中文提示。
- 成功态显示输出文件名、尺寸、模型、种子与耗时；关闭后主界面重新扫描并选中新生成的透明图标。

## 操作点击路径

- 指定目录启动：`ziconstudio.exe --path=<目录>` 或 `--path <目录>`；指定文件：`--file=<文件>`；缺省自动加载发布包内 `examples/sample-icons`。
- 打开其他目录：顶部「📂 打开目录…」→ 选择目录 → 自动扫描并刷新。
- 浏览与筛选：左侧点击分组「app / toolbar / ★ 收藏」；顶部输入搜索词或选择格式；「★ 仅看收藏」「⇅ 排序」「✕ 清空筛选」。
- **AI 生成图标**：选中任意资源（或直接）→ 右侧「✨ AI 生成图标」→ 在对话框输入图标主题、选风格/模型/尺寸/色键选项 →「✨ 生成图标」→ 等待完成 →「完成」返回主界面并选中新透明图标 → 可继续「▣ 编译 ICO…」或「◈ PaintFE 精修」。
- **黑底转透明**：选中带纯黑/近黑背景的位图 → 右侧「◧ 黑底转透明」→ 选择输出 `.png` 路径 → 自动以 `edge` 边缘连通模式生成透明图，不覆盖源图。
- 编辑图片：单击磁贴选中 → 右侧「✎ 图像编辑器」（或双击磁贴）→ 在编辑器使用旋转/翻转/灰度/缩放/裁剪/亮度对比度 → 「💾 另存为…」或「▣ 编译为 ICO…」。
- 编译 ICO：选中 ICO/PNG/JPG 等位图 → 右侧「▣ 编译 ICO…」→ 勾选尺寸与适配方式 → 「▣ 编译并保存 ICO…」。
- 提取 ICO 图层：选中 `.ico` → 右侧「⇩ 提取 ICO 图层」→ 选择输出目录。
- 转换格式：选中图片 → 右侧「⇄ 格式转换」→ 在保存对话框选扩展名（PNG/JPG/BMP/TGA/TIFF/ICO）。
- **PaintFE 精修**：选中位图 → 右侧「◈ PaintFE 精修」→ PaintFE 打开并返回 → 结果另存 `<stem>_paintfe_<时间戳>.png`，原图不变；取消时保持原图。
- **Shotcut 剪辑**：选中视频 → 右侧「▶ Shotcut 剪辑」→ 经桥接调用 Z-Shotcut-LF → 导出 `<stem>_shotcut_<时间戳>.mp4` 与 `.mlt`。
- **MediaStudio 播放**：选中视频 → 右侧「▶ MediaStudio 播放」或双击视频 → 以 `--play=<绝对路径>` 启动 Z-MediaStudio。
- 收藏/复制路径：右侧「☆ 收藏资源」/「⧉ 复制路径」或按 `F` / `C`；缩略图按钮在 64/96/128 px 间循环。
- 视频检查器：图像类按钮（图像编辑器/编译 ICO/提取图层/格式转换/PaintFE/黑底转透明）自动禁用，仅保留 Shotcut 剪辑、MediaStudio 播放、AI 生成图标、缩略图与收藏/复制路径。

## 响应式缩放规则（v2.2.1）

- 三个主窗体均在 `FormShow` 与 `OnResize` 调用 `LayoutResponsive` 显式计算位置与尺寸，不依赖设计期固定 Left/Top，保证运行中连续拖动窗口时控件随动。
- 主窗体：页头标题/徽标左右分栏，标题按剩余宽度收紧；工具栏快捷提示贴主题按钮并随宽度省略或隐藏；左侧栏分组列表吃剩余高度，底部提示/当前目录/资源概览自底向上排布；中央 `TDrawGrid` 按可用宽度动态计算列数（约 3–6 列）与等宽卡片；右侧检查器预览吃剩余高度，路径/说明/两列 6 行 12 按钮/底部提示自底向上排布；状态栏三段按宽度重算，长消息在窄窗省略。
- 图像编辑器：顶部 9 个按钮从 x=12 起按 8px 间距顺序排布，超宽自动换行并同步调整 `PanelTop.Height`；画布占满中间剩余区域，缩放/裁剪/调色/说明固定在右栏；底部按钮固定左侧，状态提示按剩余宽度省略；右栏工作流说明根据可用高度切换完整版与两行紧凑版。
- ICO 编译器：左侧源图预览区按客户区宽度 42% 计算（限制 320–420px），来源与摘要贴底并自动换行；右侧尺寸勾选、适配下拉、编译/关闭按钮与结果区按剩余宽度重算，并保证最小高度下全部可见。
- 预览绘制：`TPaintBox` 每次 `OnPaint` 通过 `RgbaToBitmap` 新建临时位图并 alpha 混合到主题底色，避免复用 `TBitmap` 时 GDI 缓存导致图片内容不刷新；旋转/灰度/调色等操作后画布立即重绘。
- 键盘：图像编辑器与 ICO 编译器 `KeyPreview := True`，ESC 关闭；图像编辑器支持 Ctrl+Z 撤销。

## 视觉规范

- 浅色：背景 `#F5F6FA`、面板 `#FFFFFF`、卡片 `#FFFFFF`、边框 `#DDE1EA`、文字 `#1F2937`、次要 `#6B7280`、强调 `#2563EB`、选中 `#EAF2FF`。
- 深色：背景 `#191A1F`、面板 `#23252C`、卡片 `#2B2E37`、边框 `#3A3E4A`、文字 `#F2F4F8`、次要 `#9AA1B2`、选中 `#243B5A`、强调 `#2563EB`。
- 字体：主标题 24px Bold，区块标题 18–19px Bold，正文 ≥12pt（AI 对话框统一 `Font.Height=-16`）；卡片圆角 10px，内边距 8–10px。
- 透明图片统一在 ThPreviewBg 底色上 alpha 混合显示，保证浅/深主题下都清晰；视频占位用两行文本（▶ 视频资源 / MediaStudio 播放或 Shotcut 剪辑），避免截断。

## 截图清单（assets/screenshots，单窗口客户区，P0 已检）

- `01_main_light.png`：浅色主界面，31 个资源网格 + 检查器（两列 6 行 12 按钮，含 AI 生成图标/黑底转透明）。
- `02_main_dark.png`：深色主界面。
- `03_filter_dark.png`：格式筛选 ICO（4 个 7 层图标）+ 深色 + 可提取图层。
- `04_search_light.png`：搜索 legacy 跨格式定位历史素材。
- `05_image_editor_light.png`：`--scenario=8` 自动打开图像编辑器（zecloud.png）。
- `06_ico_compiler_light.png`：`--scenario=9` 自动打开 ICO 编译器（7 个尺寸勾选）。
- `07_group_dark.png`：按子目录分组 app + 深色主题。
- `08_empty_light.png`：搜索无结果空态与恢复提示。
- `09_video_light.png`：`--scenario=10` 浅色视频工作台，2 个 MP4 视频卡、视频检查器与外部工具入口。
- `10_video_dark.png`：`--scenario=11` 深色视频工作台。
- `11_ai_dialog_light.png`：`--scenario=12` 浅色 AI 生成图标对话框（默认 z-image-turbo/8 步/边缘连通）。
- `12_ai_dialog_dark.png`：`--scenario=13` 深色 AI 生成图标对话框。
- `13_ai_success_light.png`：真实 GPU 生成成功态对话框（文件 icon_friendly_robot_head_with_exp_20261228_061424.png，256×256，z-image-turbo，10.9 秒）。
- `14_ai_generated_main.png`：AI 生成的透明机器人图标在工作台中被选中预览（`--file` 启动聚焦该图标）。

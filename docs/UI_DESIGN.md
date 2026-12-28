# UI 设计 · Z-IconStudio 2.3.0

## 窗体清单

- 主窗体 `TIconStudioForm`（`Z.IconStudio.Form.lfm/.pas`），1360×880，Min 1200×780，Microsoft YaHei。
- 图像编辑器 `TImageEditorForm`（`Z.IconStudio.ImageEditor.lfm/.pas`），1080×760，Min 960×680。
- ICO 编译器 `TIcoCompilerForm`（`Z.IconStudio.IcoCompiler.lfm/.pas`），820×600，Min 760×520。
- AI 生成图标 `TAiIconDialog`（`Z.IconStudio.AiIconDialog.lfm/.pas`，v2.2 新增），860×640，模态对话框，全部字体 `Font.Height=-16`（约 12pt）。
- 格式转换 `TFormatConvertForm`（`Z.IconStudio.FormatConvertForm.lfm/.pas`，v2.2.3 新增），1040×760，Min 980×740，`BorderStyle=bsDialog`、`Position=poMainFormCenter`，固定尺寸居中模态对话框。

全部为 `.lfm + .pas` 成对，运行期只建计时器与临时对话框，不在代码里批量创建界面控件。

## 主窗体信息架构

- 顶部标题栏 68px：标题「Z-IconStudio · 图标·图像·视频工作台」、副标题「图标·图像·视频工作台 · zSD Studio AI 生图（纯黑底→透明）· PaintFE 精修 · Shotcut 剪辑 · MediaStudio 播放」、版本徽标 v2.3.0。
- 工具栏 60px：搜索框、格式下拉（全部/ICO/PNG/JPG/BMP/GIF/TGA/TIFF/SVG/MP4/MKV/MOV/AVI/WEBM/WMV）、打开目录…、刷新、仅看收藏、排序、清空筛选、深色/浅色切换、快捷键提示。
- 左侧栏 260px：目录与分组列表（全部/★收藏/子目录）、资源概览（总数/显示/收藏/格式/排序）、当前浏览目录、操作说明（含 `--path` / `--file`、视频交付与 AI 生成图标说明）。
- 中央 760px：标题「图标 / 图像 / 视频资源 · N 个」、4 列真实缩略图网格（TDrawGrid 自绘卡片，视频显示 ▶ 视频占位与「视频 · MP4」；位图卡片第三行显示分类标签「角色 · 风格 · 置信度 AI」），空状态提示。
- 右侧检查器 340px：名称、分组/格式/类型、尺寸或视频大小、通道/图层或播放/剪辑归属、预览或视频占位（两行折行提示）、路径、说明（含分类角色/风格/置信度/AI 标记）、**两列 7 行共 14 个操作按钮**（新增「▦ 智能分类」「✨ AI 精分」）。
- 底部状态栏：消息 / 可见与收藏计数 / 格式与排序 / `MCP：ziconstudio-mcp · CLI：ziconstudio-cli · AI：zSD Studio`。

## AI 生成图标对话框（v2.2）

- 标题栏：`AI 生成图标 — zSD Studio · 纯黑底转透明`；副标题「本地 SD.Cpp Studio 模型 · 强制纯黑底 · 自动色键去底与去黑边 · 可选方形定尺」。
- 表单：图标主题（提示词）、风格（扁平高对比/玻璃/霓虹/3D）、模型（默认 `z-image-turbo`）、生成尺寸（512/384/256）、步数（默认 8）、CFG（默认 1.0）、种子（默认 -1 随机）、自动纯黑底→透明（默认勾选）、色键容差（默认 16）、柔边范围（默认 48）、色键模式（默认「边缘连通（护内部暗色）」在前，「全局色键（含内部空洞）」在后）、成品图标尺寸（默认 256×256，可选 512/256/128/64/不缩放）、边缘去黑边（颜色去污，默认勾选）、保留黑底母版（另存 `*_raw.png`，默认不勾选）。
- 底部提示条解释提示词契约（pure solid black background `#000000`、single centered icon、no text / shadow / outer glow / gradient background、generous margin）与自动拉起/后续编译 ICO/PaintFE 流程；状态栏初始文案提示首次加载模型可能 30–120 秒及 `ZICONSTUDIO_SD_MODELS_DIR`。
- 按钮：`✨ 生成图标`（生成中禁用，成功后变为 `✨ 再生成一张`）、`关闭`（成功后变为 `完成`）；生成在 `TGenThread` 后台线程执行，`Synchronize` 回主线程刷新状态，错误码映射为可读中文提示。
- 成功态显示输出文件名、尺寸、模型、种子与耗时；关闭后主界面重新扫描并选中新生成的透明图标。

## 格式转换对话框（v2.2.3）

- 结构：顶部 72px 标题栏「格式转换 — 转出 / 转入 · 批量处理」+ 副标题；主体左栏「源文件（勾选要转换的项目）」（宽度按 55% 计算并限制 500–640px），右栏「转换设置」，底部 72px 状态/进度/操作栏。
- 左栏：`LabelSourceCount` 显示「已勾选 N / 共 M 项」；`TCheckListBox` 列出 RootPath 下全部栅格图片（ICO/PNG/JPG/JPEG/BMP/GIF/TGA/TIF/TIFF；SVG 不参与），默认勾选入口文件/当前选中文件；`ItemHeight=30` 在 `FormShow` 窗口句柄就绪后重新应用，修正 LCL 将底层 Win32 列表项高度重置为 20px 导致鼠标点击命中行漂移的缺陷。按钮「＋ 添加文件…」（多选 `TOpenDialog`）、「📁 添加目录…」（`TSelectDirectoryDialog` 递归扫描）、「全选」「全不选」；底部提示说明只列栅格图片、SVG 仅元数据不参与转换。
- 右栏：转换方向单选「转出：源文件 → 其他格式（另存副本，不改源文件）」/「转入：外部/其他格式 → 工作台输入格式（PNG / ICO）」；切换方向重建 `ComboTarget` 列表并重置首项；转出目标 PNG/JPG/BMP/TGA/TIFF/ICO，转入目标 PNG/ICO；目标格式提示 `LabelTargetHint` 自动换行，ICO 提示完整显示 16 / 24 / 32 / 48 / 64 / 128 / 256 七层与透明补齐；JPG 质量下拉 70/82/92 仅在「转出 + JPG」可用；输出目录 `EditOutDir` +「浏览…」；`PanelSummary` 实时汇总已选数量、方向与输出目录；只读 `MemoResult` 逐条记录成功/失败与统计。
- 底部：`LabelStatus` 提示当前动作/结果，`ProgressBar` 按文件推进，「⇄ 开始转换」转换中禁用并改为「⏳ 转换中…」，「关闭」在转换中禁用；`KeyPreview=True`，ESC 关闭（忙时忽略）。
- 转换规则：按勾选顺序批量执行；输出目录不存在时 `ForceDirectories` 创建；输出文件名为 `<源文件名去扩展名><目标扩展名>`，若与源文件同路径或同名已存在则依次改用 `_converted`、`_converted_2`…，绝不覆盖源文件；ICO 目标调用 `CompileIcoFromImage(..., '16,24,32,48,64,128,256', 'fit')`，其余调用 `SaveImageFile`；结束后保留 `LastOutputPath`/`LastSummary`，主界面据此 `LoadFolder` 刷新并选中结果（输出目录在 RootPath 外时自动切换载入输出目录）。
- 主题：遵循浅/深主题（标题栏 `#37291F`，浅色背景 `#FAF6F5`/面板 `#FFFFFF`/提示 `#F4ECE9`，深色背景 `#1F1A19`/面板 `#2C2523`/提示 `#332A28`），单选切换后重新应用主题色，保证深色下聚焦单选文字可读。
- 入口：主界面选中任意图片后「⇄ 格式转换…」；`--scenario=14`（浅色）/`15`（深色）自动打开。
## 操作点击路径

- 指定目录启动：`ziconstudio.exe --path=<目录>` 或 `--path <目录>`；指定文件：`--file=<文件>`；缺省自动加载发布包内 `examples/sample-icons`。
- 打开其他目录：顶部「📂 打开目录…」→ 选择目录 → 自动扫描并刷新。
- 浏览与筛选：左侧点击分组「app / toolbar / ★ 收藏」；顶部输入搜索词或选择格式；「★ 仅看收藏」「⇅ 排序」「✕ 清空筛选」。
- **AI 生成图标**：选中任意资源（或直接）→ 右侧「✨ AI 生成图标」→ 在对话框输入图标主题、选风格/模型/尺寸/色键选项 →「✨ 生成图标」→ 等待完成 →「完成」返回主界面并选中新透明图标 → 可继续「▣ 编译 ICO…」或「◈ PaintFE 精修」。
- **黑底转透明**：选中带纯黑/近黑背景的位图 → 右侧「◧ 黑底转透明」→ 选择输出 `.png` 路径 → 自动以 `edge` 边缘连通模式生成透明图，不覆盖源图。
- **智能分类（v2.3）**：载入含图标/小图的目录 → 右侧「▦ 智能分类」批量运行纯算法分类（状态栏显示已分类/灰区/失败数量，卡片第三行与检查器摘要显示结果）→ 选中灰区或需精分的位图 →「✨ AI 精分」调用本地 Z-AgentHub 视觉 LLM 精细分类（成功更新风格/主体/标签/置信度并标 AI；失败保留算法结果并在状态栏提示）。
- **主界面分类交互与布局**：两列 7 行按钮随检查器剩余高度自适应，`LayoutResponsive` 在窄窗/宽屏下重算；`17_classify_ai_light.png`（浅色成功）、`18_classify_ai_dark.png`（深色成功）、`19_classify_wide_dark.png`（1600×900 宽屏）、`20_classify_min_dark.png`（最小窗口 1216×819）均实机截图验收。
- 编辑图片：单击磁贴选中 → 右侧「✎ 图像编辑器」（或双击磁贴）→ 在编辑器使用旋转/翻转/灰度/缩放/裁剪/亮度对比度 → 「💾 另存为…」或「▣ 编译为 ICO…」。
- 编译 ICO：选中 ICO/PNG/JPG 等位图 → 右侧「▣ 编译 ICO…」→ 勾选尺寸与适配方式 → 「▣ 编译并保存 ICO…」。
- 提取 ICO 图层：选中 `.ico` → 右侧「⇩ 提取 ICO 图层」→ 选择输出目录。
- 转换格式：选中图片 → 右侧「⇄ 格式转换…」→ 打开独立模态对话框（见下节）。
- **PaintFE 精修**：选中位图 → 右侧「◈ PaintFE 精修」→ PaintFE 打开并返回 → 结果另存 `<stem>_paintfe_<时间戳>.png`，原图不变；取消时保持原图。
- **Shotcut 剪辑**：选中视频 → 右侧「▶ Shotcut 剪辑」→ 经桥接调用 Z-Shotcut-LF → 导出 `<stem>_shotcut_<时间戳>.mp4` 与 `.mlt`。
- **MediaStudio 播放**：选中视频 → 右侧「▶ MediaStudio 播放」或双击视频 → 以 `--play=<绝对路径>` 启动 Z-MediaStudio。
- 收藏/复制路径：右侧「☆ 收藏资源」/「⧉ 复制路径」或按 `F` / `C`；缩略图按钮在 64/96/128 px 间循环。
- 视频检查器：图像类按钮（图像编辑器/编译 ICO/提取图层/格式转换/PaintFE/黑底转透明）自动禁用，仅保留 Shotcut 剪辑、MediaStudio 播放、AI 生成图标、缩略图与收藏/复制路径。

## 响应式缩放规则（v2.2.3）

- 三个主窗体均在 `FormShow` 与 `OnResize` 调用 `LayoutResponsive` 显式计算位置与尺寸，不依赖设计期固定 Left/Top，保证运行中连续拖动窗口时控件随动。
- 主窗体：页头标题/徽标左右分栏，标题按剩余宽度收紧；工具栏快捷提示贴主题按钮并随宽度省略或隐藏；左侧栏分组列表吃剩余高度，底部提示/当前目录/资源概览自底向上排布；中央 `TDrawGrid` 按可用宽度动态计算列数（约 3–6 列）与等宽卡片；右侧检查器预览吃剩余高度，路径/说明/两列 6 行 12 按钮/底部提示自底向上排布；状态栏三段按宽度重算，长消息在窄窗省略。
- 图像编辑器：顶部 9 个按钮从 x=12 起按 8px 间距顺序排布，超宽自动换行并同步调整 `PanelTop.Height`；画布占满中间剩余区域，缩放/裁剪/调色/说明固定在右栏；底部按钮固定左侧，状态提示按剩余宽度省略；右栏工作流说明根据可用高度切换完整版与两行紧凑版。
- ICO 编译器：左侧源图预览区按客户区宽度 42% 计算（限制 320–420px），来源与摘要贴底并自动换行；右侧尺寸勾选、适配下拉、编译/关闭按钮与结果区按剩余宽度重算，并保证最小高度下全部可见。
- 卡片缩略图：`GridAssetsDrawCell` 在卡片内绘制预览框 `Box = PreviewBox + 8`；缩略图被约束在 `Box` 内并居中，若缓存位图任一边仍大于 `Box`（如字号档位切换/DPI 变化）则按 `Min(Box/W, Box/H)` 等比缩小后 `StretchDraw`，绝不越出卡片；切换 64/96/128 px 档位时先清空 `FThumbs` 重新生成。
- 预览绘制：`TPaintBox` 每次 `OnPaint` 通过 `RgbaToBitmap` 新建临时位图并 alpha 混合到主题底色，避免复用 `TBitmap` 时 GDI 缓存导致图片内容不刷新；旋转/灰度/调色等操作后画布立即重绘。
- 格式转换对话框：`bsDialog` 固定 1040×760 居中（Min 980×740），`LayoutResponsive` 按客户区宽度分配左栏 55%（500–640px）/右栏剩余，底部按钮固定右下，确保客户区范围内控件不越界。
- 键盘：图像编辑器、ICO 编译器与格式转换对话框 `KeyPreview := True`，ESC 关闭；图像编辑器支持 Ctrl+Z 撤销。

## 视觉规范

- 浅色：背景 `#F5F6FA`、面板 `#FFFFFF`、卡片 `#FFFFFF`、边框 `#DDE1EA`、文字 `#1F2937`、次要 `#6B7280`、强调 `#2563EB`、选中 `#EAF2FF`。
- 深色：背景 `#191A1F`、面板 `#23252C`、卡片 `#2B2E37`、边框 `#3A3E4A`、文字 `#F2F4F8`、次要 `#9AA1B2`、选中 `#243B5A`、强调 `#2563EB`。
- 字体：主标题 24px Bold，区块标题 18–19px Bold，正文 ≥12pt（AI 对话框统一 `Font.Height=-16`）；卡片圆角 10px，内边距 8–10px。
- 透明图片统一在 ThPreviewBg 底色上 alpha 混合显示，保证浅/深主题下都清晰；视频占位用两行文本（▶ 视频资源 / MediaStudio 播放或 Shotcut 剪辑），避免截断。

## 截图清单（assets/screenshots，单窗口客户区，P0 已检）

- `01_main_light.png`：浅色主界面，31 个资源网格 + 检查器（两列 7 行 14 按钮，含 AI 生成图标/黑底转透明/智能分类/AI 精分）。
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
- `15_format_convert_light.png`：`--scenario=14` 浅色格式转换对话框（复选框批量源文件、转出/转入方向、目标格式、输出目录与结果区）。
- `16_format_convert_dark.png`：`--scenario=15` 深色格式转换对话框。
- `17_classify_ai_light.png`：浅色主界面「▦ 智能分类」+「✨ AI 精分」成功态（1376×919，卡片第三行显示「横向 · 渐变背景 · 95% AI」）。
- `18_classify_ai_dark.png`：深色主界面同场景。
- `19_classify_wide_dark.png`：1600×900 宽屏深色分类布局。
- `20_classify_min_dark.png`：最小窗口约束（1216×819）深色分类布局。
- `21_classify_banner_llm_light.png`：2026-12-29 浅色主界面灰区横幅样本经本地 LLM 精分结果（渐变背景 · 横幅/宽图 / 照片/渐变横幅 · 98% · AI 精分）。
- `22_gpu_backend_status.png`：本地 Z-AgentHub GPU 后端运行状态实时接口快照面板（总开关 / 视觉理解 / SD.cpp 图像生成均就绪）。
- `zicon-llm-classify-demo.gif`：5 帧实机演示 GIF（初始载入 → 智能分类灰区 1 个 → AI 精分五角星 98% → 搜索灰区横幅 → 横幅精分渐变背景 98%）。

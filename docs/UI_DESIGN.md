# UI 设计 · Z-IconStudio 2.1

## 窗体清单

- 主窗体 `TIconStudioForm`（`Z.IconStudio.Form.lfm/.pas`），1360×880，Min 1280×820，Microsoft YaHei。
- 图像编辑器 `TImageEditorForm`（`Z.IconStudio.ImageEditor.lfm/.pas`），1080×760，Min 960×640。
- ICO 编译器 `TIcoCompilerForm`（`Z.IconStudio.IcoCompiler.lfm/.pas`），820×600，Min 760×520。

全部为 `.lfm + .pas` 成对，运行期只建计时器与临时对话框，不在代码里批量创建界面控件。

## 主窗体信息架构

- 顶部标题栏 68px：标题「Z-IconStudio · 图标·图像·视频工作台」、副标题「图标/图像/视频工作台 · PaintFE 精修 · Shotcut 剪辑 · MediaStudio 播放 · LingoFuse 全链共享」、版本徽标 v2.1.0。
- 工具栏 60px：搜索框、格式下拉（全部/ICO/PNG/JPG/BMP/GIF/TGA/TIFF/SVG/MP4/MKV/MOV/AVI/WEBM/WMV）、打开目录…、刷新、仅看收藏、排序、清空筛选、深色/浅色切换、快捷键提示。
- 左侧栏 260px：目录与分组列表（全部/★收藏/子目录）、资源概览（总数/显示/收藏/格式/排序）、当前浏览目录、操作说明（含 `--path` / `--file` 与视频交付说明）。
- 中央 760px：标题「图标 / 图像 / 视频资源 · N 个」、4 列真实缩略图网格（TDrawGrid 自绘卡片，视频显示 ▶ 视频占位与「视频 · MP4」），空状态提示。
- 右侧检查器 340px：名称、分组/格式/类型、尺寸或视频大小、通道/图层或播放/剪辑归属、预览或视频占位（两行折行提示）、路径、说明、**两列 5 行共 10 个操作按钮**。
- 底部状态栏：消息 / 可见与收藏计数 / 格式与排序。

## 操作点击路径

- 指定目录启动：`ziconstudio.exe --path=<目录>` 或 `--path <目录>`；指定文件：`--file=<文件>`；缺省自动加载发布包内 `examples/sample-icons`。
- 打开其他目录：顶部「📂 打开目录…」→ 选择目录 → 自动扫描并刷新。
- 浏览与筛选：左侧点击分组「app / toolbar / ★ 收藏」；顶部输入搜索词或选择格式；「★ 仅看收藏」「⇅ 排序」「✕ 清空筛选」。
- 编辑图片：单击磁贴选中 → 右侧「✎ 图像编辑器」（或双击磁贴）→ 在编辑器使用旋转/翻转/灰度/缩放/裁剪/亮度对比度 → 「💾 另存为…」或「▣ 编译为 ICO…」。
- 编译 ICO：选中 ICO/PNG/JPG 等位图 → 右侧「▣ 编译 ICO…」→ 勾选尺寸与适配方式 → 「▣ 编译并保存 ICO…」。
- 提取 ICO 图层：选中 `.ico` → 右侧「⇩ 提取 ICO 图层」→ 选择输出目录。
- 转换格式：选中图片 → 右侧「⇄ 格式转换」→ 在保存对话框选扩展名（PNG/JPG/BMP/TGA/TIFF/ICO）。
- **PaintFE 精修**：选中位图 → 右侧「PaintFE 精修」→ PaintFE 打开并返回 → 结果另存 `<stem>_paintfe_<时间戳>.png`，原图不变；取消时保持原图。
- **Shotcut 剪辑**：选中视频 → 右侧「▶ Shotcut 剪辑」（或视频双击旁的剪辑入口）→ 经桥接调用 Z-Shotcut-LF → 导出 `<stem>_shotcut_<时间戳>.mp4` 与 `.mlt`。
- **MediaStudio 播放**：选中视频 → 右侧「▶ MediaStudio 播放」或双击视频 → 以 `--play=<绝对路径>` 启动 Z-MediaStudio。
- 收藏/复制路径：右侧「☆ 收藏资源」/「复制路径」或按 `F` / `C`；缩略图按钮在 64/96/128 px 间循环。
- 视频检查器：图像类按钮（图像编辑器/编译 ICO/提取图层/格式转换/PaintFE）自动禁用，仅保留 Shotcut 剪辑、MediaStudio 播放、缩略图与收藏/复制路径。

## 视觉规范

- 浅色：背景 `#F5F6FA`、面板 `#FFFFFF`、卡片 `#FFFFFF`、边框 `#DDE1EA`、文字 `#1F2937`、次要 `#6B7280`、强调 `#2563EB`、选中 `#EAF2FF`。
- 深色：背景 `#191A1F`、面板 `#23252C`、卡片 `#2B2E37`、边框 `#3A3E4A`、文字 `#F2F4F8`、次要 `#9AA1B2`、选中 `#243B5A`、强调 `#2563EB`。
- 字体：主标题 24px Bold，区块标题 18–19px Bold，正文 13–14px，说明 12px；卡片圆角 10px，内边距 8–10px。
- 透明图片统一在 ThPreviewBg 底色上 alpha 混合显示，保证浅/深主题下都清晰；视频占位用两行文本（▶ 视频资源 / MediaStudio 播放或 Shotcut 剪辑），避免截断。

## 截图清单（assets/screenshots，单窗口客户区，P0 已检）

- `01_main_light.png`：浅色主界面，31 个资源网格 + 检查器（两列操作按钮）。
- `02_main_dark.png`：深色主界面。
- `03_filter_dark.png`：格式筛选 ICO（4 个 7 层图标）+ 深色 + 可提取图层。
- `04_search_light.png`：搜索 legacy 跨格式定位历史素材。
- `05_image_editor_light.png`：`--scenario=8` 自动打开图像编辑器（zecloud.png）。
- `06_ico_compiler_light.png`：`--scenario=9` 自动打开 ICO 编译器（7 个尺寸勾选）。
- `07_group_dark.png`：按子目录分组 app + 深色主题。
- `08_empty_light.png`：搜索无结果空态与恢复提示。
- `09_video_light.png`：`--scenario=10` 浅色视频工作台，2 个 MP4 视频卡、视频检查器与外部工具入口。
- `10_video_dark.png`：`--scenario=11` 深色视频工作台。
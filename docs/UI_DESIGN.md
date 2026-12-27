# Z-IconStudio 界面设计（UI_DESIGN）

## 1. 设计来源

主工作台从 LCL-UI-Lab Lab46「图标与资源浏览器」剥离，沿用其浅色信息架构与自绘图标体系，并补充：
- 产品命名：标题栏与页头统一为 `Z-IconStudio`，版本标识 `v1.0.0`。
- 深色主题：`--theme=dark` 启动或界面按 `T` 切换，覆盖窗体外壳、分类栏、卡片、网格、详情、预览与状态栏。
- 字体编码：所有 Pascal 源文件声明 `{$CODEPAGE UTF8}`，CLI 输出 UTF-8 JSON。

## 2. 窗体结构（.lfm + .pas）

窗口 1280 × 800（最小 1200 × 760），构造为 `Z.IconStudio.Form.lfm` + `Z.IconStudio.Form.pas` 成对文件。

- **页头（68 px）**：`PanelHeader`、`LabelTitle`、`LabelSub`、`PanelBadge`，承载产品名、能力摘要、版本徽标。
- **工具栏（56 px）**：`EditSearch`、`ComboFormat`、`BtnFavOnly`、`BtnSort`、`BtnClear`、`BtnReset`，承载搜索、格式、仅看收藏、排序、清空、重置。
- **左侧栏（280 px）**：`ListBoxCats`、`LabelStat*`、`PanelSync`、`LabelSideTip`，承载分类、概览统计、同步信息、操作说明。
- **中间区（自适应）**：`LabelGridTitle`、`LabelGridSummary`、`GridAssets`、`LabelEmpty`，承载 4 列磁贴网格与空状态。
- **右侧栏（320 px）**：`LabelSel*`、`PaintBoxLarge`、`PanelActions`、`BtnFavorite`、`BtnCopyPath`、`BtnCycleSize`，承载详情、大图预览、收藏/复制/预览尺寸。
- **状态栏（默认）**：`StatusBar1`，显示当前消息、可见数量/收藏数、分类/格式。

## 3. 视觉规范

- 浅色主色：页面 `#F6F8FB`、面板 `#FFFFFF`、选中 `#E8F2FF`、强调 `#2563EB`、正文 `#0F172A`、次要文本 `#64748B`。
- 深色主色：页面 `#0F172A`、面板 `#111827`、卡片 `#1E293B`、选中 `#1E3A5F`、强调 `#60A5FA`、正文 `#E2E8F0`、次要文本 `#94A3B8`。
- 页头保持深蓝底白字（两侧主题一致），徽标 `Z ICON STUDIO · v1.0.0`。
- 图标图形由 `DrawGlyph` 按归一化坐标自绘，不依赖外部位图；20 个资源覆盖导航/操作/状态/媒体/品牌五类。
- 字体：界面 `Microsoft YaHei`；小号格式角标使用等宽 `Consolas`。

## 4. 交互与点击路径

- **搜索**：顶部搜索框输入关键词即时过滤（匹配名称、中文名、分类、格式、标签、路径、说明）；`Ctrl+F` 聚焦搜索；`Esc` 清空搜索。
- **分类**：左侧「资源分类」点击 全部 / 导航 / 操作 / 状态 / 媒体 / 品牌。
- **格式**：顶部格式下拉选择 全部格式 / SVG / PNG / ICO。
- **仅看收藏**：点击「☆ 仅看收藏」只显示已收藏资源。
- **排序**：点击「排序」在默认 → 名称 A→Z → 分类优先间切换。
- **清空 / 重置**：清空当前搜索与筛选；重置全部条件并恢复默认收藏。
- **查看详情**：点击任一磁贴，右侧显示名称、分类、格式、规格、预览、标签、路径、说明、使用场景。
- **收藏**：点击「☆ 收藏此资源」或按 `F` 切换当前资源收藏状态。
- **复制路径**：点击「复制路径」或按 `C` 将当前资源逻辑路径复制到剪贴板。
- **预览尺寸**：点击「预览尺寸」在 48 / 72 / 96 px 间循环。
- **主题**：按 `T` 切换浅/深主题；或启动参数 `--theme=dark`。
- **场景**：启动参数 `--scenario=0..7` 预置状态（0 默认，1 选中编辑，2 收藏编辑，3 状态分类选中警告，4 搜索 arrow，5 ICO 筛选，6 仅收藏，7 空状态）。

## 5. 真实截图

截图位于 `assets/screenshots/`，均为单窗口客户区捕获（不含标题栏、桌面、任务栏、鼠标指针）：

| 文件 | 主题 | 状态 |
|---|---|---|
| `01_main_light.png` | 浅色 | 默认主界面，选中 edit 图标 |
| `02_main_dark.png` | 深色 | 选中 edit 且已收藏 |
| `03_search_light.png` | 浅色 | 搜索 `arrow` 命中 2 项 |
| `04_filter_dark.png` | 深色 | 分类「状态」筛选，选中 warning |

截图脚本：`scripts/capture_window.ps1`（由 Z-UpdateCenter 同款单窗口捕获脚本复用）。
# Z-IconStudio 产品说明（PRODUCT）

## 1. 产品定位

Z-IconStudio 是 Z 系工具产品线中的**图标与资源浏览器**，面向 Z 系 APP / UI 开发中的图标库管理场景：集中浏览内置图标包，按分类、格式、关键词与收藏筛选，查看多尺寸预览与资源说明，并可通过 CLI / MCP 扫描本地图标目录、导出目录清单。

它从 LCL-UI-Lab Lab46 的私研实验剥离而成，按 Z 系**工具类生产工艺**（代码 + 应用 + CLI + MCP + 更新中心）独立开源，不作为纯源码库或控件示例发布。

## 2. 目标用户

- 做 Z 系 APP / 工具 UI 的开发者：查找现有图标、确认路径与用法、维护图标清单。
- 自动化脚本与 AI Agent：用 CLI / MCP 检索资产、扫描外部图标目录、导出 catalog。
- 界面评审与设计联调：用浅/深主题和几种筛选状态检查图标资源展示效果。

## 3. v1.0.0 能力范围

### 桌面工作台（LCL）

- 内置 20 个图标资源，分为导航（5）、操作（6）、状态（4）、媒体（3）、品牌（2）。
- 4 列磁贴网格、左侧分类与概览、右侧详情与大图预览、底部状态栏。
- 关键词搜索、分类筛选、格式筛选（SVG / PNG / ICO）、仅看收藏、排序（默认 / 名称 / 分类优先）。
- 收藏切换、复制资源路径到剪贴板、48 / 72 / 96 px 预览尺寸切换、空状态。
- 浅色 / 深色双主题：`--theme=dark` 启动或按 `T` 切换。
- 场景参数 `--scenario=0..7` 用于演示与截图（选中、收藏、分类、搜索、格式、仅收藏、空状态）。

### CLI（ziconstudio-cli）

- `capabilities`、`list`、`search`、`scan`、`inspect`、`export`、`selfcheck`。
- 所有命令输出 UTF-8 JSON；`--json` 可显式传入，便于统一调用。
- 支持扫描外部目录中的 `.ico/.png/.svg`（递归深度 8，最多返回 500 条），支持检查内部资产或外部文件。

### MCP stdio（ziconstudio-mcp）

- JSON-RPC 2.0，换行分隔，stdio 传输，协议版本 `2024-11-05`。
- 7 个工具：`iconstudio_capabilities`、`iconstudio_list_assets`、`iconstudio_search_assets`、`iconstudio_scan_library`、`iconstudio_inspect_asset`、`iconstudio_export_catalog`、`iconstudio_selfcheck`。
- 提供 initialize、ping、tools/list、tools/call。

## 4. v1.0.0 边界（非目标）

- 桌面 UI 当前展示内置 20 图标包；外部目录扫描与清单位于 CLI / MCP 层，UI 未做动态导入或缩略图读取外部 SVG/PNG。
- 内置图形由 `DrawGlyph` 自绘用于演示图标库与预览链路；`assets/nav/*` 等是逻辑资源路径，不是仓库中实际存放的二进制图标文件。
- 未实现图标编辑、重命名写回、在线图标商店、多语言界面。
- 不对 `.svg` 内容做解析渲染，仅按文件元数据扫描。
- 未打包安装器二进制；提供 PowerShell 安装脚本与 Z-UpdateCenter 登记脚本。

## 5. 验收口径

- 三工程 `pmmake --build` 通过：CLI、MCP、LCL UI。
- CLI `selfcheck` 返回 `PASS`；20 个内置资源、搜索 `arrow` 返回 2、导航分类返回 5。
- MCP initialize / tools/list（7）/ tools/call 自检与扫描通过。
- 提供真实单窗口客户区截图（浅/深主题），不含桌面、任务栏、鼠标或其他窗口。
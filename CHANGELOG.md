# 更新记录（CHANGELOG）

## v1.0.0 — 2026-12-28

首个独立开源版本：从 LCL-UI-Lab Lab46「图标与资源浏览器」剥离为 Z 系工具类开源项目。

### 新增

- 独立仓库 `Z-IconStudio`：纯 Free Pascal 3.2.2 + Lazarus/LCL，不含 Delphi/FMX 工程。
- LCL 桌面工作台 `ziconstudio.exe`：内置 20 图标目录（导航/操作/状态/媒体/品牌），4 列磁贴网格、分类/格式/关键词/收藏/排序筛选、详情与 48/72/96 px 预览、复制路径、空状态。
- 浅色与深色双主题：`--theme=dark` 启动、界面按 `T` 切换；状态栏与主要面板随主题调整。
- CLI `ziconstudio-cli.exe`：`capabilities`、`list`、`search`、`scan`、`inspect`、`export`、`selfcheck`，输出 UTF-8 JSON。
- MCP stdio 服务 `ziconstudio-mcp.exe`：JSON-RPC 2.0（协议 `2024-11-05`），提供 7 个 `iconstudio_*` 工具。
- 外部目录扫描支持 `.ico/.png/.svg`（递归深度 8，最多 500 条），示例目录 `examples/icons` 附 3 个真实文件。
- 文档：`docs/PRODUCT.md`、`docs/DESIGN.md`、`docs/UI_DESIGN.md`、`docs/CLI.md`、`docs/MCP_API.md`、`docs/verification.md`、中英 README、`llms.txt`、`PLATFORM_COMPATIBILITY.md`。
- 4 张真实单窗口客户区截图（浅/深主题、搜索与筛选状态）。
- 构建、冒烟、打包、截图与安装脚本；接入 Z-UpdateCenter 的索引片段与登记脚本。

### 修复与协议适配

- 为 Pascal 源文件统一声明 `{$CODEPAGE UTF8}`，修复 Windows 下 JSON 中文输出双重编码。
- CLI 改为宽字符命令行解析，修复中文分类名筛选失效。
- MCP `tools/call` 正确提取 `arguments` 对象，支持 scan/exports 等带参工具。
- 深色主题状态栏文字颜色改为浅色，避免不可读。

### 验证

- `pmmake pmmake.pms --build`：3 工程全部通过，`failed=0 warnings=0`。
- `scripts/smoke_test.ps1`：13 项断言全部 PASS。
- 截图 4 张人工检查无桌面/任务栏/鼠标/其他窗口与敏感信息。
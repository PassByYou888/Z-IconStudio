# 平台兼容性（PLATFORM_COMPATIBILITY）

## 已验证平台

- **Windows x64 编译**：通过；FPC 3.2.2 + Lazarus LCL + PascalMake，CLI/MCP/UI 三工程 Release 成功。
- **Windows x64 运行**：通过；CLI 7 命令、MCP 7 工具（冒烟覆盖 init/list/selfcheck/search/scan）、LCL UI 启动与截图。
- **Windows 中文命令行参数**：通过；CLI 使用 `CommandLineToArgvW` 解析宽字符参数，`--category=导航` 正确筛选。
- **单窗口客户区截图**：通过；4 张截图由单窗口捕获脚本生成，无桌面/任务栏/鼠标/其他窗口。

## 源码层面边界

- 依赖 Lazarus LCL/FCL 与 FPC 3.2.2 运行时；仓库不附带 Delphi/FMX 工程或代码。
- 非 Windows 分支在 CLI 参数解析退回 `ParamStr`，未做快速验证；UI 的字体（Microsoft YaHei / Consolas）与 Windows 控件主题在 Linux/macOS 可能不同。
- 文件扫描使用 `SysUtils.FindFirst/FindNext`，路径分隔符与权限行为随平台变化；仅实测 Windows 路径。
- `scripts/*.ps1` 与 `installer/*.ps1` 面向 Windows PowerShell 5.1+ / PowerShell 7+。

## 功能边界

- v1.0.0 桌面 UI 只展示内置 20 图标目录；外部目录扫描由 CLI/MCP 完成，未接入 UI 动态列表。
- 不解析 SVG 内容，不生成/渲染图标缩略图文件；内置图标使用 `DrawGlyph` 自绘用于展示。
- 无在线图标市场、图标编辑、写回源文件、数据库持久化。
- MCP 仅 stdio，无 HTTP/SSE 服务与鉴权；不支持并发连接共享同一进程实例。

## 许可边界

- 本仓库原创源码与文档采用 GPL-3.0-or-later；LCL/FPC 运行库按其上游许可使用，不随仓库再分发二进制 DLL。
# 第三方组件说明（THIRD_PARTY_NOTICES）

Z-IconStudio 的原创源码（`src/`、`cli/`、`mcp/`）、脚本、文档与截图采用 GPL-3.0-or-later。

## 构建与运行依赖（不自带二进制副本）

- **Free Pascal Compiler / RTL**（FPC 3.2.2）：GPL/LGPL 及其运行时例外条款，由用户本机 Lazarus 发行包提供。
- **Lazarus Component Library (LCL)**：LGPL 及其修改版条款，由用户本机 Lazarus 发行包提供。
- 发布包内可执行文件在构建时链接上述库；本仓库不分发其源码或 DLL。
- `scripts/capture_window.ps1` 复用 Z-UpdateCenter 的单窗口捕获脚本（同一 Z 系工具工艺内部脚本）。

本仓库未引入第三方图标包或图片素材：桌面图标由 `src/Z.IconStudio.Form.pas` 中的 `DrawGlyph` 自绘，示例目录中的 `examples/icons` 为本项目自行创建的测试素材。
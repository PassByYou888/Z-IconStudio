# 第三方组件说明（THIRD_PARTY_NOTICES）

Z-IconStudio 的原创源码（`src/` 除 `src/integrations/`、`cli/`、`mcp/`、`tools/`）、脚本、文档与截图采用 GPL-3.0-or-later。

## 构建与运行依赖（不自带二进制副本）

- **Free Pascal Compiler / RTL**（FPC 3.2.2）：GPL/LGPL 及其运行时例外条款，由用户本机 Lazarus 发行包提供。
- **Lazarus Component Library (LCL)**：LGPL 及其修改版条款，由用户本机 Lazarus 发行包提供。
- 发布包内可执行文件在构建时链接上述库；本仓库源码树不提交其源码。

## Z 系工具体系组件

- `src/integrations/PaintFE.Editor.Host.pas`、`Shotcut.Video.Host.pas`、`Z.Shotcut.LF.Client.pas`、`lingofuse_import.pas`、`lingofuse_helper.pas`：取自 Z-Snap / Z-Shotcut-LF / LingoFuse 的 Pascal 对接单元（Z 系开源，GPL-3.0-or-later，`Z.Shotcut.LF.Client.pas` 文件头标注 GPL-3.0-or-later）。这些单元是 IconStudio 集成协议的编译依赖，随源码同步维护。
- 发布包 `bin/` 下附带 Z 系 LingoFuse 运行时二进制：`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`。其中 mimalloc 为 Microsoft Research 的 MIT 许可内存分配器；`LingoFuse64.dll`、`z_ipc_64.dll` 为 Z 系自研运行时，按 GPL-3.0-or-later 分发。它们仅由 `ziconstudio-shotcut-bridge.exe` 在视频剪辑链路加载，主程序/CLI/MCP 不静态依赖。
- 外部可执行程序 PaintFE、Shotcut、Z-MediaStudio 不随本包分发，由用户本机安装或通过环境变量指定；它们各自遵循其原项目许可。Z-IconStudio 仅通过公开的宿主协议 / 命令行参数与其交互。
- `scripts/capture_window.ps1` 复用 Z-UpdateCenter 的单窗口捕获脚本（同一 Z 系工具工艺内部脚本）。
- `examples/sample-videos/` 中的 MP4 由 ffmpeg 合成生成（测试图 + 音调 / smptebars 源滤镜），不含第三方版权素材。

本仓库未引入第三方图标包或图片素材：桌面图标由 `src/Z.IconStudio.Form.pas` 中的 `DrawGlyph` 自绘，示例目录中的 `examples/icons`、`examples/sample-icons` 为本项目自行创建的测试素材。
# 平台兼容性 · Z-IconStudio 2.1

- 已验证平台：Windows x64（FPC 3.2.2 + Lazarus/LCL 4.8，Win32 原生控件）。
- 图像核心 `Z.IconStudio.Imaging.pas` 为纯 FCL FPImage 实现，理论可跨平台编译；CLI/MCP 未在 Linux/macOS 实测。
- GUI 与文件对话框、路径分隔符依赖 Windows 约定；Linux 需自行验证 LCL 控件外观与文件选择。
- 支持的图像格式由 FCL FPImage 编解码器决定；SVG 仅登记元数据，不渲染。
- 视频文件只做目录扫描、检查、播放入口与 Shotcut 剪辑入口，不在 IconStudio 内解码渲染；播放依赖 Z-MediaStudio 3.1.x+（`--play`），剪辑依赖 Z-Shotcut-LF / shotcut.exe 与 `bin/` 下 LingoFuse 运行时 DLL。
- 当前边界：单目录最多 2000 个文件、递归深度 8；ICO 图层尺寸 1–512 px。
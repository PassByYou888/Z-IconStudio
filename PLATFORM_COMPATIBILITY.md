# 平台兼容性 · Z-IconStudio 2.3

- 已验证平台：Windows x64（FPC 3.2.2 + Lazarus/LCL 4.8，Win32 原生控件）。
- 图像核心 `Z.IconStudio.Imaging.pas`、生图核心 `Z.IconStudio.SDStudio.pas` 与分类服务层 `Z.IconStudio.Classify.pas` 为纯 FCL 实现（FPImage / fphttpclient / fpjson），理论可跨平台编译；CLI/MCP 未在 Linux/macOS 实测。
- 可移植分类核心 `Z.Learn.IconClassify.pas`（纯 Pascal、无 LCL/CoreLibrary/ALGLIB 依赖）已在 Windows FPC 3.2.2、Windows Delphi 37.0、Linux FPC 3.2.2 x86_64 上真实编译通过，并在 Windows/Linux 运行探针验证分类输出；Linux 探针在本地 Debian 13.5 环境复验输出 `ZIC_LINUX_PROBE_OK`。分类核心不依赖 ALGLIB 是依赖裁剪，ALGLIB 本身仍可用。
- GUI 与文件对话框、路径分隔符依赖 Windows 约定；Linux 需自行验证 LCL 控件外观与文件选择。
- 自动拉起 zSD Studio 在 Windows 使用 `CreateProcessW` 脱离启动（`bInheritHandles=False`、`CREATE_NEW_PROCESS_GROUP | CREATE_NO_WINDOW`）；非 Windows 回退 `TProcess`，管道继承与后台行为需自行验证。
- 支持的图像格式由 FCL FPImage 编解码器决定；SVG 仅登记元数据，不渲染。
- 视频文件只做目录扫描、检查、播放入口与 Shotcut 剪辑入口，不在 IconStudio 内解码渲染；播放依赖 Z-MediaStudio 3.1.x+（`--play`），剪辑依赖 Z-Shotcut-LF / shotcut.exe 与 `bin/` 下 LingoFuse 运行时 DLL。
- zSD Studio AI 生图依赖本机可用的 `zSDStudio.exe`（stable-diffusion.cpp / zSDCPP-LF）与模型目录，发布包不内嵌 exe 与模型权重；默认访问 `http://127.0.0.1:8795`，可通过环境变量/参数覆盖。
- 当前边界：单目录最多 2000 个文件、递归深度 8；ICO 图层尺寸 1–512 px；色键只输出 PNG。
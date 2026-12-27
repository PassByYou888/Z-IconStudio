# 设计说明 · Z-IconStudio 2.1

## 分层架构

- `src/Z.IconStudio.Types.pas`：版本常量 `2.1.0`、内置 20 图标目录、JSON 转义。
- `src/Z.IconStudio.Imaging.pas`：纯 FCL `FPImage` 图像核心，不依赖 LCL，被 GUI / CLI / MCP 共享。
  - 内存模型 `TRgbaImage`（RGBA 顶向下）；ICO 自研解析（PNG 帧 + 32/24/8/4/1bpp BMP DIB + AND mask）与编码（≤128 用 32bpp BMP DIB，256 用 PNG 压缩层）。
  - 读取：ICO/PNG/JPG/JPEG/BMP/GIF/TGA/TIFF；写出：ICO/PNG/JPG/BMP/TGA/TIFF。
  - 变换：双线性预乘 alpha 缩放、裁剪、90° 旋转、翻转、亮度/对比度/灰度、fit/stretch/crop 方形适配。
  - 扩展名与类型：16 个扩展名（9 类图标/图像 + 7 类视频）；`IsImageMedia` / `IsVideoMedia`；`BatchConvertJSON` 跳过视频。
- `src/Z.IconStudio.Integrations.pas`：Z 系工具体系集成核心（路径解析 + 外部编辑/播放调度）。
  - 路径解析：环境变量覆盖 → 程序目录相对/相邻工程候选 → 标准安装候选；返回可用状态与候选来源。
  - `RunPaintFEEdit`：调用 `PaintFE.Editor.Host`（宿主返回协议），自动生成 `<stem>_paintfe_<时间戳>.png`，支持取消结果。
  - `RunShotcutEdit`：优先调用同目录 `ziconstudio-shotcut-bridge.exe`，解析桥接 stdout JSON（自动剥离 LingoFuse 日志前缀）；缺少 bridge / LingoFuse DLL / shotcut.exe 时返回结构化错误。
  - `LaunchMediaStudio`：以 `--play=<绝对路径>` 启动 Z-MediaStudio。
  - JSON 输出：`IntegrationsJSON`、`PaintFEResultJSON`、`ShotcutResultJSON`、`PlayVideoJSON`。
- `src/Z.IconStudio.Service.pas`：CLI/MCP 共用目录与能力服务（capabilities/list/search/scan/inspect/export/selfcheck/integrations/paintfe-edit/shotcut-edit/play-video）；扫描结果补充 width/height/layers/hasAlpha/kind/description/roles；视频 `kind:"video"`。
- `src/integrations/`：自 Z-Snap 同步的对接单元（`PaintFE.Editor.Host.pas`、`Shotcut.Video.Host.pas`、`Z.Shotcut.LF.Client.pas`、`lingofuse_import.pas`、`lingofuse_helper.pas`）。
- `tools/ziconstudio-shotcut-bridge.lpr`：独立辅助 exe，承载 `Z.Shotcut.LF.Client` + LingoFuse 运行时，stdout 输出单行 JSON；避免主程序/CLI/MCP 静态依赖 LingoFuse DLL。
- `src/Z.IconStudio.UiRender.pas`：RGBA → 32 位 TBitmap 的 alpha 混合渲染器，GUI 缩略图与预览共用。
- `src/Z.IconStudio.Form.pas` + `.lfm`：主工作台（目录浏览、网格、检查器、两列操作按钮、视频资源入口）。
- `src/Z.IconStudio.ImageEditor.pas` + `.lfm`：图像编辑器模态窗体。
- `src/Z.IconStudio.IcoCompiler.pas` + `.lfm`：ICO 编译器模态窗体。
- `cli/ziconstudio-cli.lpr`：19 命令；`mcp/ziconstudio-mcp.lpr`：19 个 MCP 工具。
- `pmmake.pms`：`ZIconStudioCli`、`ZIconStudioMcp`、`ZIconStudioShotcutBridge`、`ZIconStudioUI` 四工程。

## 进程与文件结构

- GUI、CLI、MCP 均为普通进程；PaintFE 由同进程宿主协议拉起并等待返回；Shotcut 经独立桥接 exe 调用（子进程 stdout JSON）；MediaStudio 独立进程（`--play`）。
- 构建输出：`bin/ziconstudio.exe`、`bin/ziconstudio-cli.exe`、`bin/ziconstudio-mcp.exe`、`bin/ziconstudio-shotcut-bridge.exe`，以及运行期 LingoFuse DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`）。
- 样例：`examples/sample-icons/`（app 12 / toolbar 18 / 根目录 1，共 31 个）；`examples/sample-videos/`（`app_demo.mp4` 320×180 3 秒含 440Hz 音频、`motion_preview.mp4` smptebars 2 秒，由 ffmpeg 合成真实 MP4）。
- 测试辅助：`tests/fake_paintfe.lpr`、`tests/fake_mediastudio.lpr`（仅测试用，不随成品功能启用）。

## 关键设计取舍

- 图像核心放纯 FCL 单元 → CLI/MCP 无需 LCL，Windows 控制台可独立运行。
- Shotcut 客户端隔离在独立桥接 exe → 主程序不因缺少 LingoFuse DLL 无法启动；缺失时返回明确错误，不崩溃。
- 集成输出文件一律另存时间戳新文件 → 精修/剪辑不覆盖原始图标与视频。
- ICO 256 用 PNG 压缩层、其余 BMP DIB → 兼容 Windows 资源管理器与常见解析器（Pillow 实测 7 图层）。
- 缩略图懒加载并缓存为 TBitmap，主题切换时释放重建，保证透明像素背景与主题一致。
- 视频只做资源登记、检查、播放与剪辑入口，不在 IconStudio 内重复实现编解码器。
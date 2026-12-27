# 设计说明 · Z-IconStudio 2.0

## 分层架构

- `src/Z.IconStudio.Types.pas`：版本常量 `2.0.0`、内置 20 图标目录、JSON 转义。
- `src/Z.IconStudio.Imaging.pas`：纯 FCL `FPImage` 图像核心，不依赖 LCL，被 GUI / CLI / MCP 共享。
  - 内存模型 `TRgbaImage`（RGBA 顶向下）；IC0 自研解析（PNG 帧 + 32/24/8/4/1bpp BMP DIB + AND mask）与编码（≤128 用 32bpp BMP DIB，256 用 PNG 压缩层）。
  - 读取：ICO/PNG/JPG/JPEG/BMP/GIF/TGA/TIFF；写出：ICO/PNG/JPG/BMP/TGA/TIFF。
  - 变换：双线性预乘 alpha 缩放、裁剪、90° 旋转、翻转、亮度/对比度/灰度、fit/stretch/crop 方形适配。
  - JSON 命令：image info / convert / resize / crop / compile ICO / extract ICO / batch convert / icon set / selfcheck。
- `src/Z.IconStudio.Service.pas`：CLI/MCP 共用目录与能力服务（capabilities/list/search/scan/inspect/export/selfcheck），扫描结果补充 width/height/layers/hasAlpha/kind。
- `src/Z.IconStudio.UiRender.pas`：RGBA → 32 位 TBitmap 的 alpha 混合渲染器，GUI 缩略图与预览共用。
- `src/Z.IconStudio.Form.pas` + `.lfm`：主工作台（目录浏览、网格、检查器、操作入口）。
- `src/Z.IconStudio.ImageEditor.pas` + `.lfm`：图像编辑器模态窗体。
- `src/Z.IconStudio.IcoCompiler.pas` + `.lfm`：ICO 编译器模态窗体。
- `cli/ziconstudio-cli.lpr`：15 命令；`mcp/ziconstudio-mcp.lpr`：15 个 MCP 工具。
- `pmmake.pms`：`ZIconStudioCli`、`ZIconStudioMcp`、`ZIconStudioUI` 三工程。

## 进程与文件结构

- 单进程 GUI，模态对话框编辑 / 编译；不涉及多进程，无 LingoFuse/zShell 依赖。
- 构建输出：`bin/ziconstudio.exe`、`bin/ziconstudio-cli.exe`、`bin/ziconstudio-mcp.exe`。
- 样例：`examples/sample-icons/`（app 12 / toolbar 18 / 根目录 1，共 31 个）；`scripts/make_sample_icons.py` 用 Pillow 程序绘制基础素材，ICO 由 `ziconstudio-cli compile-ico` 生成。

## 关键设计取舍

- 图像核心放纯 FCL 单元 → CLI/MCP 无需 LCL，Windows 控制台可独立运行。
- ICO 256 用 PNG 压缩层、其余 BMP DIB → 兼容 Windows 资源管理器与常见解析器（Pillow 实测 7 图层）。
- 缩略图懒加载并缓存为 TBitmap，主题切换时释放重建，保证透明像素背景与主题一致。
- 文件对话框分支：编辑器另存 `.ico` 走多尺寸编译，其余按扩展名走 FPImage 写出。

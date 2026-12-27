# Changelog

## v2.0.0 (2026-12-28)

- 应用级支持：桌面工作台新增 `--path=<目录>` / `--file=<文件>` 启动参数，直接扫描并浏览真实目录中的图标与图像（最多 2000 个，递归 8 层）。
- 新增 `Z.IconStudio.Imaging.pas` 纯 FCL FPImage 图像核心：读取 ICO/PNG/JPG/JPEG/BMP/GIF/TGA/TIFF（SVG 元数据），写出 ICO/PNG/JPG/BMP/TGA/TIFF；自研 ICO 解析与多尺寸编码（≤128 BMP DIB，256 PNG 压缩图层）。
- 新增图像变换：高质量缩放、裁剪、旋转 90°、水平/垂直翻转、亮度/对比度/灰度、方形适配（fit/stretch/crop）。
- 主窗体重构为专业工作台：目录分组侧栏、真实缩略图网格、检查器（尺寸/大小/透明通道/ICO 图层）、格式/搜索/收藏/排序、双主题、8 张实机截图。
- 新增 `TImageEditorForm`（图像编辑器）：缩放、裁剪、旋转、翻转、灰度、亮度/对比度、撤销/重置、另存 PNG/JPG/BMP/TGA/TIFF/ICO。
- 新增 `TIcoCompilerForm`（ICO 编译器）：多尺寸勾选（16/24/32/48/64/128/256）、适配方式、源图预览与保存。
- CLI 扩展到 15 个命令：新增 info/convert/resize/crop/compile-ico/extract-ico/batch/icon-set。
- MCP 扩展到 15 个工具：新增 iconstudio_image_info/convert_image/resize_image/crop_image/compile_ico/extract_ico/batch_convert/generate_icon_set。
- 新增 `examples/sample-icons/` 31 个样例素材（含 4 个 7 层 ICO）与 `scripts/make_sample_icons.py`。
- 冒烟测试 24 项全部 PASS，打包版本升级为 2.0.0。

## v1.0.0 (2026-12-28)

- 从 LCL-UI-Lab Lab46 剥离图标与资源浏览器，独立开源发布。
- 内置 20 个图标目录、分类/格式/搜索/收藏、浅深双主题。
- CLI 7 命令、MCP 7 工具、截图 4 张、双平台 Release 与 Z-UpdateCenter 接入。

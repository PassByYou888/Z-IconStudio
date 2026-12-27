# Changelog

## v2.1.0 (2026-12-28)

- 工作台升级为「图标·图像·视频工作台」：目录扫描扩展为 16 类扩展名（新增 MP4/M4V/MKV/MOV/AVI/WEBM/WMV 视频资源），视频以 `kind:"video"` 登记并显示 ▶ 占位缩略图。
- 接入 Z 系工具体系（LingoFuse / 宿主协议）：
  - PaintFE-LF 图片深度精修：`PaintFE.Editor.Host` 宿主返回协议，自动另存 `<stem>_paintfe_<时间戳>.png`，取消不改原图。
  - Z-Shotcut-LF 视频剪辑：新增独立桥接程序 `ziconstudio-shotcut-bridge.exe`（`Z.Shotcut.LF.Client` + Shotcut.Video.Host + LingoFuse 运行时），剪辑输出 `<stem>_shotcut_<时间戳>.mp4/.mlt`。
  - Z-MediaStudio 视频播放：以 `--play=<绝对路径>` 拉起播放器（双击视频或点击播放按钮）。
- 集成路径解析支持环境变量覆盖与自动探测：`ZICONSTUDIO_PAINTFE_EXE` / `ZSNAP_PAINTFE_EXE`、`ZICONSTUDIO_SHOTCUT_EXE` / `ZSNAP_SHOTCUT_EXE`、`ZICONSTUDIO_MEDIASTUDIO_EXE` / `Z_MEDIASTUDIO_EXE`、`ZICONSTUDIO_SHOTCUT_BRIDGE_EXE`、`ZICONSTUDIO_LINGOFUSE_DIR`。
- 主界面操作区改为两列 5 行 10 按钮；视频检查器禁用图像类按钮、启用 Shotcut 剪辑与 MediaStudio 播放；格式筛选加入视频类型；新增 `--scenario=10/11` 视频工作台浅/深色场景。
- CLI 扩展至 19 命令：新增 `integrations`、`paintfe-edit`、`shotcut-edit`、`play-video`；MCP 扩展至 19 工具：新增 `iconstudio_integration_status`、`iconstudio_paintfe_edit`、`iconstudio_shotcut_edit`、`iconstudio_play_video`。
- 批量转换自动跳过视频资源；`selfcheck` 新增 `integration_status_contract`（5 项检查）。
- 新增 `examples/sample-videos/` 2 个 ffmpeg 合成真实 MP4 样例；新增测试辅助 `tests/fake_paintfe.lpr`、`tests/fake_mediastudio.lpr`。
- 冒烟测试扩展为 37 项全部 PASS；重拍 10 张单窗口截图；打包升级为 `Z-IconStudio-2.1.0-win64.zip`（含 4 个 exe、4 个 LingoFuse DLL、样例视频与 10 张截图）。
- 同步修改本机 Z-MediaStudio 源码以支持 `PlayFile` 与 `--play=<file>`（官方 3.1.0 发布版尚未包含该参数）。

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
# 验证记录 · Z-IconStudio 2.1.0（2026-12-28）

## 构建

- 命令：`pmmake.exe pmmake.pms --build`（Release，FPC 3.2.2，Windows x64）
- 结果：`builds=4 buildfailed=0`。
- 产物：`bin/ziconstudio.exe`、`bin/ziconstudio-cli.exe`、`bin/ziconstudio-mcp.exe`、`bin/ziconstudio-shotcut-bridge.exe`，以及 `bin/` 下 LingoFuse 运行时 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`）。

## 冒烟（scripts/smoke_test.ps1）

37 项全部 PASS：

- CLI：selfcheck PASS（5 检查项）、capabilities v2.1.0（19 命令 / 19 MCP 工具）、integrations 状态契约、内置 list 导航 SVG=3、search arrow=2、inspect home、scan examples/icons=3、scan sample-icons=31、scan sample-videos=2（kind=video）、inspect 外部 MP4/PNG。
- 图像与图标管线：info PNG 256×256、compile-ico 7 sizes、info ICO 7 layers、extract-ico 7 PNG、convert PNG→JPG、resize 64×64、crop 128×128、batch sample-icons→31 PNG、batch 自动跳过视频、export catalog 20。
- 集成：
  - 测试假程序 `fake_paintfe.exe` / `fake_mediastudio.exe` 由 `tests/*.lpr` 现场编译。
  - `paintfe-edit` 宿主返回成功（ok/status=ok/1x1 PNG，`FAKE_PAINTFE_CANCEL=1` 时 cancelled=true 原图保留），并拒绝视频输入。
  - `play-video` 记录命令行 `--play=<绝对路径>`，并拒绝图片输入。
  - `shotcut-edit` 对图片立即返回 `not_video`（不拉起编辑器）。
- MCP：initialize、tools/list=19、selfcheck PASS、search arrow=2、scan sample-icons=31、image_info PNG width=256、integration_status v2.1.0、scan sample-videos=2（kind=video）。

## 外部工具集成手工验证

- `ziconstudio-cli integrations`：PaintFE 自动解析到本机 Z-Snap 的 PaintFE.exe（available=true）；MediaStudio 解析到本机 Z-MediaStudio 的 zmediastudio.exe（available=true）；Shotcut 本机未安装（available=false）；桥接 `bin\ziconstudio-shotcut-bridge.exe` 存在且 LingoFuse 运行时目录 ready。
- `shotcut-edit` 经桥接调用真实路径（无 shotcut.exe）输出合法 JSON `error:"shotcut_not_found"`，已验证 LingoFuse stdout 日志前缀可被自动剥离。
- 样例视频由 ffmpeg 合成真实 MP4：`examples/sample-videos/app_demo.mp4`（67,399 B，320×180，3 秒，含 440Hz 音频）、`motion_preview.mp4`（3,317 B，smptebars 2 秒）。

## 独立端到端（开发过程实测）

- Pillow 解析自研 ICO：sizes=[16,24,32,48,64,128,256]，RGBA 像素正常；Pillow 生成的 3 层 PNG-ICO 可被解析并提取。
- BMP/GIF/TGA/TIFF/JPG info 与转换均正常。

## 截图（scripts/capture_screenshots.ps1）

10 张单窗口客户区截图：`01_main_light.png`、`02_main_dark.png`、`03_filter_dark.png`、`04_search_light.png`、`05_image_editor_light.png`、`06_ico_compiler_light.png`、`07_group_dark.png`、`08_empty_light.png`、`09_video_light.png`、`10_video_dark.png`。均用 `capture_window.ps1` 对单一进程窗口客户区抓取，无桌面/任务栏/其他窗口/鼠标/豆包/系统信息，逐张目检通过 P0。

## 已知边界

- 仅 Windows x64 编译与运行；Linux/macOS 未实测。
- SVG 仅元数据浏览，不渲染、不编辑。
- 单目录扫描上限 2000 个（递归 8 层），超出截断并提示。
- 本机未安装 shotcut.exe，真实 Z-Shotcut-LF 剪辑未端到端验证；真实 PaintFE 交互未自动化，仅验证宿主返回协议成功/取消。
- Z-MediaStudio 3.1.0 官方发布版尚无 `--play` 参数；本地 Z-MediaStudio 源码已增加 `PlayFile` 与 `--play` 并构建，但桌面自动化会话内其 GUI 启动出现 `FPImageException`，真实播放器窗口未在该会话验证。
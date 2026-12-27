# 验证记录 · Z-IconStudio 2.0.0（2026-12-28）

## 构建

- 命令：`pmmake.exe pmmake.pms --build`（Release，FPC 3.2.2，Windows x64）
- 结果：`projects=3 dproj=0 lpi=3 failed=0`，`builds=3 buildfailed=0`。
- 产物：`bin/ziconstudio.exe`、`bin/ziconstudio-cli.exe`、`bin/ziconstudio-mcp.exe`。

## 冒烟（scripts/smoke_test.ps1）

24 项全部 PASS：

- CLI：selfcheck PASS、capabilities v2.0.0（15 命令 / 15 MCP 工具）、内置 list 导航 SVG=3、search arrow=2、inspect home、scan examples/icons=3、scan examples/sample-icons=31、inspect 外部 PNG。
- 图像管线：info PNG 256×256、compile-ico 7 sizes、info ICO 7 layers、extract-ico 7 PNG、convert PNG→JPG、resize 64×64、crop 128×128、batch sample-icons→31 PNG、export catalog 20。
- MCP：initialize、tools/list=15、selfcheck PASS、search arrow=2、scan sample-icons=31、image_info PNG width=256。

## 独立端到端（开发过程实测）

- Pillow 解析自研 ICO：sizes=[16,24,32,48,64,128,256]，RGBA 像素正常；Pillow 生成的 3 层 PNG-ICO 可被解析并提取。
- BMP/GIF/TGA/TIFF/JPG info 与转换均正常。

## 截图（scripts/capture_screenshots.ps1）

8 张单窗口客户区截图：`01_main_light.png`、`02_main_dark.png`、`03_filter_dark.png`、`04_search_light.png`、`05_image_editor_light.png`、`06_ico_compiler_light.png`、`07_group_dark.png`、`08_empty_light.png`。均用 `capture_window.ps1` 对单一进程窗口客户区抓取，无桌面/任务栏/其他窗口/鼠标/豆包/系统信息，逐张目检通过 P0。

## 已知边界

- 仅 Windows x64 编译与运行；Linux/macOS 未实测。
- SVG 仅元数据浏览，不渲染、不编辑。
- 单目录扫描上限 2000 个（递归 8 层），超出截断并提示。

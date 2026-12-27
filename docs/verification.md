# Z-IconStudio 验证记录（verification）

日期：2026-12-28
环境：Windows x64，Lazarus + FPC 3.2.2，PascalMake（pmmake）。

## 1. 构建

命令：`pmmake.exe pmmake.pms --build`（工作目录为仓库根目录）。

结果：
```
script: pmmake.pms
lpi: .\cli\ziconstudio-cli.lpi
build ok (lpi, mode Release): ZIconStudioCli
lpi: .\mcp\ziconstudio-mcp.lpi
build ok (lpi, mode Release): ZIconStudioMcp
lpi: .\src\ziconstudio.lpi
build ok (lpi, mode Release): ZIconStudioUI
projects=3 dproj=0 lpi=3 failed=0 warnings=0
builds=3 buildfailed=0
```

产物：`bin/ziconstudio-cli.exe`、`bin/ziconstudio-mcp.exe`、`bin/ziconstudio.exe`。

## 2. 冒烟与端到端（scripts/smoke_test.ps1）

实际输出（全部 PASS）：

```
PASS cli selfcheck PASS
PASS cli capabilities
PASS cli list 导航 SVG = 3
PASS cli search arrow = 2 with UTF-8 title
PASS cli inspect built-in home
PASS cli scan examples/icons = 3
PASS cli inspect external png
PASS cli export catalog 20
PASS mcp initialize
PASS mcp tools/list = 7
PASS mcp iconstudio_selfcheck PASS
PASS mcp iconstudio_search_assets arrow = 2
PASS mcp iconstudio_scan_library = 3
ALL SMOKE TESTS PASS
```

覆盖点：
- CLI JSON 输出为合法 UTF-8；中文标题（如 `返回`）可被 JSON 解析。
- 中文分类参数 `--category=导航` 在 Windows 宽字符命令行下正确传入。
- 外部目录扫描 `examples/icons` 命中 3 个文件（2 SVG + 1 PNG）。
- 外部文件 `examples/icons/brand/logo.png` 检查命中。
- MCP stdio 完成 initialize / tools/list / selfcheck / search / scan 完整链路。

## 3. 界面截图验证

使用 `scripts/capture_window.ps1` 捕获单窗口客户区，生成：
- `assets/screenshots/01_main_light.png`
- `assets/screenshots/02_main_dark.png`
- `assets/screenshots/03_search_light.png`
- `assets/screenshots/04_filter_dark.png`

人工检查：
- 截图仅包含 Z-IconStudio 窗体客户区，无标题栏、桌面、任务栏、鼠标指针与其他窗口。
- 无豆包/Doubao/机器名/账号/Token/盘符等非产品信息。
- 浅/深主题下关键区域（页头、分类、磁贴、详情、预览、状态栏）文字可读。
- 深色状态栏文字颜色已修正为浅色。

## 4. 未覆盖与边界

- 未在 Linux/macOS 实际编译与运行；GUI、文件路径和命令行参数分支需后续平台验证。
- 未通过 Z-AgentHub 界面实际注册并操作，仅完成 MCP stdio 直连端到端；配置片段已提供。
- 未测试超过 500 个图标目录的完整扫描性能与截断展示（逻辑已限制 500 条）。
- 未测试超大目录、符号链接环路、权限拒绝目录的异常路径。
- 未对桌面 UI 的外部目录动态导入、SVG 渲染、图标编辑功能进行验证（v1.0.0 不含）。
# Z-IconStudio 设计说明（DESIGN）

## 1. 仓库结构

```
src/                 Pascal 源码
  Z.IconStudio.Types.pas    数据模型、内置 20 图标元数据、JSON 转义
  Z.IconStudio.Service.pas  CLI/MCP 共用服务层（查询、扫描、检查、导出、自检）
  Z.IconStudio.Form.pas     LCL 主窗体逻辑（与 .lfm 成对）
  Z.IconStudio.Form.lfm     LCL 窗体设计文件
  ziconstudio.lpr           GUI 入口
  ziconstudio.lpi           Lazarus 工程（pmmake 生成的 UI 工程元数据）
cli/ziconstudio-cli.lpr     CLI 入口
mcp/ziconstudio-mcp.lpr     MCP stdio 入口
pmmake.pms                  PascalMake 构建定义（CLI / MCP / UI 三工程）
scripts/                    build / smoke_test / package / capture_screenshots
docs/                       PRODUCT / DESIGN / UI_DESIGN / CLI / MCP_API / verification
assets/screenshots/         真实客户区截图
examples/icons/             扫描测试用示例图标
installer/                  install.ps1 与 register_tool.ps1
release/                    catalog.json、stage/ 与 dist/ 发布产物
```

## 2. 入口与分层

- **Types**：记录 `TIconAsset`（名称、中文名、分类、格式、尺寸、标签、路径、说明、RGB 颜色）与内置目录构建。JSON 字符串统一经 `JsonEscape` 输出。
- **Service**：无 UI 依赖的纯函数式服务层，供 CLI 与 MCP 共用：
  - `ListAssetsJSON(Category, FormatName, Query)`：内置资源过滤。
  - `SearchAssetsJSON(Query, Limit)`：内置资源关键词搜索。
  - `ScanLibraryJSON(Folder)`：递归扫描外部图标目录。
  - `InspectAssetJSON(Query)`：按名称/路径查内置资源或外部文件。
  - `ExportCatalogJSON(OutputFile)`：导出 20 图标 catalog。
  - `SelfcheckJSON`：内置目录、搜索、分类预置三项检查。
- **UI**：LCL 窗体保留 Lab46 的视觉与交互结构，增加深色主题与版本标识。窗体由 `.lfm` 描述控件布局，`.pas` 仅负责事件与绘制；没有纯代码整页创建控件。
- **CLI**：解析 Windows 宽字符命令行（`CommandLineToArgvW`），调用 Service，仅输出 UTF-8 JSON。
- **MCP**：换行分隔 JSON-RPC 2.0 stdio；轻量扫描解析 `method/id/params/name/arguments`，不引入第三方 JSON 库。工具名和参数路由到 Service。

> 说明：内置 20 图标元数据在 UI 与 Service 中各有一套定义，分别用于 LCL 自绘图形与 CLI/MCP 查询；修改内置资源时需同步两处。v1.0.0 保持这种低耦合结构，避免 GUI 依赖服务层引入额外单元。

## 3. 数据流

```
CLI args ──► ziconstudio-cli ──► Service ──► JSON stdout
MCP JSON-RPC (stdin) ──► ziconstudio-mcp ──► Service ──► JSON-RPC response (stdout)
LCL Form ──► FAssets[0..19] 元数据 + DrawGlyph 自绘 ──► 网格 / 详情 / 预览
```

## 4. 构建与发布

- `pmmake.pms` 注册 `ZIconStudioCli`、`ZIconStudioMcp`、`ZIconStudioUI` 三个工程，Release 模式输出到 `bin/`。
- `scripts/build.ps1` 调 `pmmake --build`。
- `scripts/smoke_test.ps1` 覆盖 CLI 7 项、扫描示例、导出、MCP 五类交互。
- `scripts/package.ps1` 生成 `release/dist/Z-IconStudio-1.0.0-win64.zip`，内附源码、文档、截图、示例与脚本。
- Z-UpdateCenter 索引片段位于更新中心仓库 `index/tools/z-iconstudio.json`。

## 5. 平台与依赖

- 依赖 Lazarus/FPC 3.2.2 与 LCL、FCL；链接系统 LCL 运行时，不随仓打包第三方 DLL。
- 当前发布在 Windows x64 构建和验证；源码按 FPC/LCL 跨平台写法组织，但 Linux/macOS 的 GUI 外观与文件扫描路径尚未实测。
- CLI 宽字符参数解析在 Windows 下启用，非 Windows 分支退回 `ParamStr`。

## 6. 错误处理

- CLI 未知命令：输出 `{"ok":false,"error":"unknown_command","errorCode":2}` 并以 2 退出。
- 扫描目录不存在：`{"ok":false,"error":"folder_not_found","errorCode":404}`。
- 检查空 query：`errorCode=400`；未命中返回 `found:false` 与 `error:"asset_not_found"`。
- MCP 未知方法：JSON-RPC 错误 `-32601`；未知工具返回 `{"ok":false,"error":"unknown_tool","errorCode":404}`。
- MCP 失败信息以普通文本内容回传（`isError:false`），由调用方读取内层 `ok` 字段判断业务结果。
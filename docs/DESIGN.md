# 设计说明 · Z-IconStudio 2.3.0

## 分层架构

- `src/Z.IconStudio.Types.pas`：版本常量 `2.3.0`、内置 20 图标目录、JSON 转义。
- `src/Z.IconStudio.Imaging.pas`：纯 FCL `FPImage` 图像核心，不依赖 LCL，被 GUI / CLI / MCP 共享。
  - 内存模型 `TRgbaImage`（RGBA 顶向下）；ICO 自研解析（PNG 帧 + 32/24/8/4/1bpp BMP DIB + AND mask）与编码（≤128 用 32bpp BMP DIB，256 用 PNG 压缩层）。
  - 读取：ICO/PNG/JPG/JPEG/BMP/GIF/TGA/TIFF；写出：ICO/PNG/JPG/BMP/TGA/TIFF。
  - 变换：双线性预乘 alpha 缩放、裁剪、90° 旋转、翻转、亮度/对比度/灰度、fit/stretch/crop 方形适配。
  - 扩展名与类型：16 个扩展名（9 类图标/图像 + 7 类视频）；`IsImageMedia` / `IsVideoMedia`；`BatchConvertJSON` 跳过视频。
- `src/Z.IconStudio.SDStudio.pas`（v2.2 新增，纯 FCL + `fphttpclient` + `fpjson`）：zSD Studio / SD.Cpp Studio 生图核心。
  - 配置解析：`ResolveSDStudioExe`、`ResolveSDApiUrl`、`ResolveSDApiToken`、`ResolveSDBackend`、`ResolveSDModelsDir`（环境变量优先，其次程序相邻工程与全盘候选；模型目录要求含 `sd`/`flux1`/`image` 子目录）。
  - HTTP 异步协议：`GET /health`、`POST /v1/jobs`、轮询 `GET /v1/jobs/{id}`、下载 `/v1/jobs/{id}/images/0`；支持 Bearer / X-API-Key 令牌、任务超时、HTTP 状态错误识别。
  - 自动拉起：`SpawnDetached` 在 Windows 使用 `CreateProcessW`（`bInheritHandles=False`、`CREATE_NEW_PROCESS_GROUP | CREATE_NO_WINDOW`、`SW_HIDE`）启动 `zSDStudio.exe --api-only --api-host=... --api-port=... --backend=... [--models=...]`，避免继承调用方 stdout 管道导致 CLI 阻塞；非 Windows 回退 `TProcess`。
  - 图标提示词：`BuildIconPrompt` / `BuildIconNegativePrompt` / `IconStylePhrase` 生成强制纯黑底、单体居中、无文字/无阴影/无外发光/无边框的提示词；`SDModelPresets` 顺序为 `z-image-turbo`（默认）、`flux1-schnell`、`sdxl-turbo`、`sd-turbo`、`sd15`、`sdxl-base`、`flux1-dev`、`qwen-image`。
  - 色键：`ChromaKeyImage` 支持 `global` / `edge`（仅边界连通背景，保护内部暗色）、容差/柔边/颜色去污、像素统计；`ChromaKeyToolJSON`、`ChromaKeySelfcheckJSON`、`SDStatusJSON`、`SDGenerateIconJSON`。
- `src/Z.IconStudio.Integrations.pas`：Z 系工具体系集成核心（路径解析 + 外部编辑/播放调度）。
  - 路径解析：环境变量覆盖 → 程序目录相对/相邻工程候选 → 标准安装候选；返回可用状态与候选来源。
  - `RunPaintFEEdit`：调用 `PaintFE.Editor.Host`（宿主返回协议），自动生成 `<stem>_paintfe_<时间戳>.png`，支持取消结果。
  - `RunShotcutEdit`：优先调用同目录 `ziconstudio-shotcut-bridge.exe`，解析桥接 stdout JSON（自动剥离 LingoFuse 日志前缀）；缺少 bridge / LingoFuse DLL / shotcut.exe 时返回结构化错误。
  - `LaunchMediaStudio`：以 `--play=<绝对路径>` 启动 Z-MediaStudio。
  - JSON 输出：`IntegrationsJSON`（含 `sdstudio` 探活块）、`PaintFEResultJSON`、`ShotcutResultJSON`、`PlayVideoJSON`。
- `src/Z.IconStudio.Classify.pas`（v2.3 新增，纯 FCL + `fpjson`）：图标/小图分类服务层。解码位图 → 调用 `Z.Learn.IconClassify` 提 19 维特征并规则/最近原型分类 → 写分类缓存（绝对路径 + 大小 + mtime 指纹）→ 可选调用 Z-AgentHub OpenAI 兼容视觉接口做 LLM 精分（默认 `http://127.0.0.1:19100/v1/chat/completions`、`local/qwen3-vl-4b-instruct`；图片 128×128 等比放在中性灰底转 PNG data URL；算法初判写入提示词；失败返回 `aiError` 并保留算法结果）；提供单文件/目录 JSON、缓存读取/写入、JSON 构造与 `ClassifySelfcheckJSON`。
- `src/Z.Learn.IconClassify.pas`（v2.3 新增，可移植核心库）：纯 Pascal、无 CoreLibrary/ALGLIB 依赖；输入紧凑 RGBA 位图，输出 19 维特征（宽高比、透明/半透明占比、bbox/content fill、中心偏移、饱和度均值/标准差、明度均值、单色比例、色相/灰度熵、唯一色比例、边缘密度、梯度均值、平坦比例、高光/阴影比例、对称差异、主色 RGB）；规则分类角色 `ui_glyph` / `color_tile` / `banner` / `photo` / `other`，风格 `line_art` / `flat_color` / `gradient_or_rich` / `glyph_multicolor` / `photo_banner` / `flat_banner` / `light_photo` / `dark_photo` / `unknown`，带标准化最近原型一致性校验与 `NeedLLM` 灰区（置信度 <0.86 或 kNN 分歧）。Windows FPC 3.2.2、Windows Delphi 37.0、Linux FPC 3.2.2 均编译通过。
- `src/Z.IconStudio.Service.pas`：CLI/MCP 共用目录与能力服务（capabilities/list/search/scan/inspect/export/selfcheck/integrations/paintfe-edit/shotcut-edit/play-video/sd-status/sd-generate-icon/chroma-key/classify）；扫描结果补充 width/height/layers/hasAlpha/kind/description/roles；视频 `kind:"video"`；selfcheck 8 项（含 `icon_classification_rules`）。
- `src/integrations/`：自 Z-Snap 同步的对接单元（`PaintFE.Editor.Host.pas`、`Shotcut.Video.Host.pas`、`Z.Shotcut.LF.Client.pas`、`lingofuse_import.pas`、`lingofuse_helper.pas`）。
- `tools/ziconstudio-shotcut-bridge.lpr`：独立辅助 exe，承载 `Z.Shotcut.LF.Client` + LingoFuse 运行时，stdout 输出单行 JSON；避免主程序/CLI/MCP 静态依赖 LingoFuse DLL。
- `src/Z.IconStudio.UiRender.pas`：RGBA → 32 位 TBitmap 的 alpha 混合渲染器，GUI 缩略图与预览共用。
- `src/Z.IconStudio.Form.pas` + `.lfm`：主工作台（目录浏览、网格、检查器、两列 7 行 14 操作按钮、视频资源入口、黑底转透明、AI 生成图标入口、智能分类与 AI 精分按钮）。
- `src/Z.IconStudio.AiIconDialog.pas` + `.lfm`（v2.2 新增）：AI 生成图标模态对话框（860×640，正文 ≥12pt），后台线程调用 `SDGenerateIconJSON` 并 `Synchronize` 回主线程。
- `src/Z.IconStudio.FormatConvertForm.pas` + `.lfm`（v2.2.3 新增）：独立格式转换模态对话框（1040×760，`bsDialog`），转出/转入方向、`TCheckListBox` 批量源文件、目标格式与 JPG 质量、输出目录、批量转换与结果日志；入口在主窗体「⇄ 格式转换…」。
- `src/Z.IconStudio.ImageEditor.pas` + `.lfm`：图像编辑器模态窗体。
- `src/Z.IconStudio.IcoCompiler.pas` + `.lfm`：ICO 编译器模态窗体。
- `cli/ziconstudio-cli.lpr`：23 命令（含 `classify`）；`mcp/ziconstudio-mcp.lpr`：23 个 MCP 工具（含 `iconstudio_classify`）。
- `pmmake.pms`：`ZIconStudioCli`、`ZIconStudioMcp`、`ZIconStudioShotcutBridge`、`ZIconStudioUI` 四工程。

## 进程与文件结构

- GUI、CLI、MCP 均为普通进程；zSD Studio 通过本地 HTTP API 访问，未运行时由 IconStudio 脱离拉起 `zSDStudio.exe --api-only`（`CreateProcessW`，不继承管道）；PaintFE 由同进程宿主协议拉起并等待返回；Shotcut 经独立桥接 exe 调用（子进程 stdout JSON）；MediaStudio 独立进程（`--play`）。
- 构建输出：`bin/ziconstudio.exe`、`bin/ziconstudio-cli.exe`、`bin/ziconstudio-mcp.exe`、`bin/ziconstudio-shotcut-bridge.exe`，以及运行期 LingoFuse DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`）。
- 样例：`examples/sample-icons/`（app 12 / toolbar 18 / 根目录 1，共 31 个）；`examples/sample-videos/`（`app_demo.mp4` 320×180 3 秒含 440Hz 音频、`motion_preview.mp4` smptebars 2 秒，由 ffmpeg 合成真实 MP4）。
- 测试辅助：`tests/fake_paintfe.lpr`、`tests/fake_mediastudio.lpr`（仅测试用，不随成品功能启用）；`tests/fake_zsd_server.py`（Python 假 zSD HTTP 服务，支持 token / 录制请求体 / 模拟任务与图像失败）与 `tests/fixtures/raw_black_icon.png`（256×256 纯黑底蓝圆白内圆夹具，3,701 B）。

## 关键设计取舍

- 图像核心放纯 FCL 单元 → CLI/MCP 无需 LCL，Windows 控制台可独立运行。
- SDStudio 核心只依赖 FCL + `fphttpclient` + `fpjson`，不静态链接 zSD Studio → 缺失 zSD 时工具仍可正常启动并返回结构化错误。
- 自动拉起使用脱离式进程创建（不继承调用方 stdout/stderr 管道）→ 避免调用方（PowerShell/CI/MCP）等待子进程退出导致管道挂住；实测修复后自动拉起总耗时 33.9 秒正常返回。
- 默认模型选择 `z-image-turbo` 而非更快的 `sd-turbo` → 真实测试中 `sd-turbo` 忽略“纯黑背景”提示词生成灰纹理背景，`sdxl-turbo` 生成白底多图标拼版，`z-image-turbo` 能稳定生成纯黑底居中单体图标。
- 默认色键模式 `edge` 而非 `global` → 实测 `global` 会把机器人深色面部误抠透明，`edge` 背景 corner alpha=0 且面部 alpha=255。
- Shotcut 客户端隔离在独立桥接 exe → 主程序不因缺少 LingoFuse DLL 无法启动；缺失时返回明确错误，不崩溃。
- 集成输出文件一律另存时间戳新文件 → 生成/精修/剪辑不覆盖原始图标与视频；黑底转透明同样不覆盖源图。
- ICO 256 用 PNG 压缩层、其余 BMP DIB → 兼容 Windows 资源管理器与常见解析器（Pillow 实测 7 图层）。
- 格式转换做成固定尺寸 `bsDialog` 模态对话框而非临时保存对话框 → 明确方向/目标/批量勾选与结果日志；`TCheckListBox.ItemHeight` 在当前 LCL/Win32 会在创建句柄后被重置为 20px（实际绘制 30px），因此在 `FormShow` 句柄就绪后重新设置 30px，避免点击命中行与可见行错位；同名输出自动追加 `_converted`，绝不覆盖源文件。
- 缩略图懒加载并缓存为 TBitmap，主题切换时释放重建，保证透明像素背景与主题一致。
- 分类采用“快算法先行 + LLM 精分兜底”：纯算法在毫秒级完成全目录初筛，只有灰区/不确定项或用户主动点击「✨ AI 精分」时才请求本地视觉 LLM；LLM 不可达或失败绝不丢弃算法结果，缓存按文件大小与修改时间失效，避免重复推理。
- 分类核心库保持纯 Pascal 零依赖（只参考开放 CVTool 特征生态与纯 Pascal 19 维特征实现，不依赖任何外部算法库），便于 Windows/Linux 双平台与 FPC/Delphi 双编译器复用。
- 视频只做资源登记、检查、播放与剪辑入口，不在 IconStudio 内重复实现编解码器。

# MCP API · ziconstudio-mcp 2.3

`ziconstudio-mcp.exe` 为 stdio JSON-RPC 2.0 服务，协议版本 `2024-11-05`，stdout 只输出 JSON-RPC 帧。支持 `initialize`、`notifications/initialized`、`tools/list`、`tools/call`、`ping`。

## 工具列表（23）

- 元数据与目录：`iconstudio_capabilities`、`iconstudio_list_assets`、`iconstudio_search_assets`、`iconstudio_scan_library`、`iconstudio_inspect_asset`、`iconstudio_export_catalog`、`iconstudio_selfcheck`。
- 图像处理：`iconstudio_image_info`（path）、`iconstudio_convert_image`（src/dst/format/quality/maxWidth/maxHeight）、`iconstudio_resize_image`（src/dst/width/height/mode）、`iconstudio_crop_image`（src/dst/x/y/width/height）。
- 图标工程：`iconstudio_compile_ico`（src/dst/sizes/fit）、`iconstudio_extract_ico`（ico/outDir）、`iconstudio_batch_convert`（folder/outDir/format/quality/size）、`iconstudio_generate_icon_set`（src/outDir/baseName）。
- Z 系工具体系集成（v2.1 新增）：
  - `iconstudio_integration_status`：无参数；返回 PaintFE / Shotcut / MediaStudio / LingoFuse 运行时与桥接程序解析状态。
  - `iconstudio_paintfe_edit`（src/path、dst 可选、format、quality）：PaintFE-LF 图片深度精修，宿主返回协议；未给 dst 时自动命名 `<stem>_paintfe_<时间戳>.png`；用户取消返回 `cancelled:true` 且原图不变。
  - `iconstudio_shotcut_edit`（input、output 可选、project 可选）：经桥接程序调用 Z-Shotcut-LF 剪辑视频，导出新文件不覆盖原视频。
  - `iconstudio_play_video`（path）：调用 Z-MediaStudio `--play=<绝对路径>` 播放视频。
- zSD Studio AI 图标与色键（v2.2 新增）：
  - `iconstudio_sd_status`（api_url、api_token、sd_exe、backend、timeout_ms 均可选）：探测 `zSDStudio.exe` HTTP API（`/health`）、解析 exe/API/token/backend 与模型目录，返回可用状态及模型/风格预设。
  - `iconstudio_generate_icon`（必有 `prompt`）：调用本地 zSD Studio 生成图标。自动构造“纯黑底单体居中、无文字无阴影无外发光”的提示词并提交异步任务；默认用 `z-image-turbo`、512×512、8 步（turbo/schnell 4、flux 20）、CFG 1.0、seed -1；下载后默认自动色键转透明（`key_mode=edge` 边缘连通保护内部深色、容差 16、柔边 48、去黑边）、可选 `icon_size` 正方形定尺并保留黑底母版 `keep_raw`。支持 `style`(flat/glass/neon/3d)、`width/height/steps/cfg/seed/sampler/scheduler/count(1..4)`、`out/outdir/name`、`auto_transparent`、`key_color`、`tolerance`、`softness`、`decontaminate`、`timeout_seconds`、`api_url`、`api_token`、`sd_exe`、`backend`、`auto_start`。服务不可达且 `auto_start=true`（默认）时会拉起 `zSDStudio.exe --api-only`。**不调用豆包图像模型。**
  - `iconstudio_chroma_key`（src、dst 可选、color 默认 `#000000`、tolerance 默认 16、softness 默认 48、mode=`edge|global` 默认 `edge`、decontaminate 默认 true）：把纯黑/近黑或自定义键色背景转透明 PNG；输出必须是 `.png`，未给 dst 时自动命名。
- 智能分类（v2.3 新增）：
  - `iconstudio_classify`（必有 `path` 文件或目录；可选 `mode`=`gray|all` 默认 `gray`、`deep` 布尔默认 false 再调用本地视觉 LLM 精分、`outFile` 另存完整 JSON）：运行 19 维视觉特征 + 规则/最近原型算法快速分类；`deep=true` 时对灰区或全部项调用 Z-AgentHub 视觉 LLM 精分，失败保留算法结果并返回 `aiError`。单文件返回 `{ok, path, mode, deep, aiApplied, aiError, elapsedMs, classification:{role, style, subject, tags, source, confidence, needLLM, ...}}`；目录返回 `{ok, folder, total, algorithmClassified, grayZone, llmRefined, llmFailed, items:[...]}`。

`iconstudio_scan_library` 会同时列出视频资源（`kind:"video"`、format=MP4/MKV/MOV/AVI/WEBM 等），`iconstudio_inspect_asset` 对视频返回 `kind:"video"`、`playable`、`editableWithShotcut`。`iconstudio_batch_convert` 会跳过视频资源，不把视频当位图转换。`iconstudio_integration_status` 的返回新增 `sdstudio` 块（available、exePath、apiUrl、health 等）。

## 调用示例

```json
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"agent","version":"1.0"}}}
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"iconstudio_image_info","arguments":{"path":"examples/sample-icons/app/zeditor.png"}}}
{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"iconstudio_compile_ico","arguments":{"src":"examples/sample-icons/app/zeditor.png","dst":"examples/sample-icons/app/zeditor.ico","sizes":"16,24,32,48,64,128,256","fit":"fit"}}}
{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"iconstudio_integration_status","arguments":{}}}
{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"examples/sample-videos"}}}
{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"iconstudio_play_video","arguments":{"path":"examples/sample-videos/app_demo.mp4"}}}
{"jsonrpc":"2.0","id":8,"method":"tools/call","params":{"name":"iconstudio_sd_status","arguments":{}}}
{"jsonrpc":"2.0","id":9,"method":"tools/call","params":{"name":"iconstudio_generate_icon","arguments":{"prompt":"friendly robot head with expressive cyan eyes","style":"flat","model":"z-image-turbo","icon_size":256,"keep_raw":true,"outdir":"output/icons"}}}
{"jsonrpc":"2.0","id":10,"method":"tools/call","params":{"name":"iconstudio_chroma_key","arguments":{"src":"tests/fixtures/raw_black_icon.png","dst":"output/icon_transparent.png","mode":"edge"}}}
{"jsonrpc":"2.0","id":11,"method":"tools/call","params":{"name":"iconstudio_classify","arguments":{"path":"examples/sample-icons/app/zeditor.png"}}}
{"jsonrpc":"2.0","id":12,"method":"tools/call","params":{"name":"iconstudio_classify","arguments":{"path":"examples/sample-icons","mode":"gray","deep":true,"outFile":"output/classify.json"}}}
```

结果位于 `result.content[0].text`（JSON 字符串）。`iconstudio_image_info` 返回 `{ok, info:{format,width,height,bytes,hasAlpha,layers,...}}`；`iconstudio_scan_library` 返回 `{ok, total, count, assets:[...]}`；`iconstudio_integration_status` 返回 `{ok, version, integrations:{paintfe,shotcut,mediastudio,sdstudio}}`；`iconstudio_sd_status` 返回 `{ok, available, apiUrl, exePath, modelsDir, health, presets}`；`iconstudio_generate_icon` 返回 `{ok, output, rawOutput, width, height, model, seed, key:{...}, job:{...}}`；`iconstudio_classify` 返回算法/LLM 分类结果（见上文）。

## 客户端配置

默认可与 Z-AgentHub 联调，也可被任意标准 MCP 客户端（LM Studio、Claude Desktop 等）拉起：command 指向 `ziconstudio-mcp.exe`，args 为空，stdio 传输。无网络端口、无鉴权需求；文件读写仅限调用参数指定的本地路径；zSD Studio 访问仅限本地 HTTP API（可用 token）。PaintFE / Shotcut / MediaStudio / zSD Studio 集成通过环境变量或发布包 `bin\` 解析，详见 [CLI.md](CLI.md#集成环境变量)。
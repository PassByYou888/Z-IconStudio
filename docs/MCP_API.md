# MCP API · ziconstudio-mcp 2.1

`ziconstudio-mcp.exe` 为 stdio JSON-RPC 2.0 服务，协议版本 `2024-11-05`，stdout 只输出 JSON-RPC 帧。支持 `initialize`、`notifications/initialized`、`tools/list`、`tools/call`、`ping`。

## 工具列表（19）

- 元数据与目录：`iconstudio_capabilities`、`iconstudio_list_assets`、`iconstudio_search_assets`、`iconstudio_scan_library`、`iconstudio_inspect_asset`、`iconstudio_export_catalog`、`iconstudio_selfcheck`。
- 图像处理：`iconstudio_image_info`（path）、`iconstudio_convert_image`（src/dst/format/quality/maxWidth/maxHeight）、`iconstudio_resize_image`（src/dst/width/height/mode）、`iconstudio_crop_image`（src/dst/x/y/width/height）。
- 图标工程：`iconstudio_compile_ico`（src/dst/sizes/fit）、`iconstudio_extract_ico`（ico/outDir）、`iconstudio_batch_convert`（folder/outDir/format/quality/size）、`iconstudio_generate_icon_set`（src/outDir/baseName）。
- Z 系工具体系集成（v2.1 新增）：
  - `iconstudio_integration_status`：无参数；返回 PaintFE / Shotcut / MediaStudio / LingoFuse 运行时与桥接程序解析状态。
  - `iconstudio_paintfe_edit`（src/path、dst 可选、format、quality）：PaintFE-LF 图片深度精修，宿主返回协议；未给 dst 时自动命名 `<stem>_paintfe_<时间戳>.png`；用户取消返回 `cancelled:true` 且原图不变。
  - `iconstudio_shotcut_edit`（input、output 可选、project 可选）：经桥接程序调用 Z-Shotcut-LF 剪辑视频，导出新文件不覆盖原视频。
  - `iconstudio_play_video`（path）：调用 Z-MediaStudio `--play=<绝对路径>` 播放视频。

`iconstudio_scan_library` 现在会同时列出视频资源（`kind:"video"`、format=MP4/MKV/MOV/AVI/WEBM 等），`iconstudio_inspect_asset` 对视频返回 `kind:"video"`、`playable`、`editableWithShotcut`。`iconstudio_batch_convert` 会跳过视频资源，不把视频当位图转换。

## 调用示例

```json
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"agent","version":"1.0"}}}
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"iconstudio_image_info","arguments":{"path":"examples/sample-icons/app/zeditor.png"}}}
{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"iconstudio_compile_ico","arguments":{"src":"examples/sample-icons/app/zeditor.png","dst":"examples/sample-icons/app/zeditor.ico","sizes":"16,24,32,48,64,128,256","fit":"fit"}}}
{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"iconstudio_integration_status","arguments":{}}}
{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"examples/sample-videos"}}}
{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"iconstudio_play_video","arguments":{"path":"examples/sample-videos/app_demo.mp4"}}}
```

结果位于 `result.content[0].text`（JSON 字符串）。`iconstudio_image_info` 返回 `{ok, info:{format,width,height,bytes,hasAlpha,layers,...}}`；`iconstudio_scan_library` 返回 `{ok, total, count, assets:[...]}`；`iconstudio_integration_status` 返回 `{ok, version, integrations:{paintfe,shotcut,mediastudio}}`。

## 客户端配置

默认可与 Z-AgentHub 联调，也可被任意标准 MCP 客户端（LM Studio、Claude Desktop 等）拉起：command 指向 `ziconstudio-mcp.exe`，args 为空，stdio 传输。无网络端口、无鉴权需求；文件读写仅限调用参数指定的本地路径。PaintFE / Shotcut / MediaStudio 集成通过环境变量或发布包 `bin\` 解析，详见 [CLI.md](CLI.md#集成环境变量)。
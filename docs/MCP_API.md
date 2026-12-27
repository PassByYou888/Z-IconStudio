# Z-IconStudio MCP API

`ziconstudio-mcp.exe` 是本地 stdio MCP 服务：JSON-RPC 2.0，按行分隔（每行一个完整 JSON 对象），UTF-8 编码。协议版本 `2024-11-05`。

## 启动配置

```json
{
  "mcpServers": {
    "z-iconstudio": {
      "command": "ziconstudio-mcp.exe",
      "args": []
    }
  }
}
```

可将 Z-AgentHub 或任意 MCP host 的 command 指向 `bin/ziconstudio-mcp.exe` 的绝对路径。服务只使用 stdin/stdout，不需要网络端口；调试日志不要写到 stdout，否则会破坏 JSON-RPC 帧。

## 协议方法

- `initialize`：返回 `protocolVersion`、`capabilities.tools`、`serverInfo{name:"ziconstudio-mcp",version:"1.0.0"}`。
- `notifications/initialized`：通知，无响应。
- `ping`：返回空结果对象。
- `tools/list`：返回 7 个工具及 JSON Schema。
- `tools/call`：参数 `{ "name": "...", "arguments": {...} }`。
- `resources/list` / `prompts/list`：返回空列表。

未知 method 返回 JSON-RPC error `-32601`。

## 工具清单（7）

### 1. iconstudio_capabilities
无参数。返回版本、入口、分类、格式、扫描扩展名、功能、CLI 命令、MCP 工具、平台边界。

### 2. iconstudio_list_assets
参数：
- `category`（string，可选）：`导航` / `操作` / `状态` / `媒体` / `品牌` 或 `all`；空值不过滤。
- `format`（string，可选）：`SVG` / `PNG` / `ICO` 或 `all`。
- `query`（string，可选）：关键词。

返回 `{ok, source:"builtin", version, total, count, assets:[...]}`。

### 3. iconstudio_search_assets
参数：
- `query`（string，必填）：跨名称、中文名、分类、格式、标签、路径、说明搜索。
- `limit`（integer，可选，默认 50）。

返回与 `list` 相同集合结构，`source:"builtin-search"`。

### 4. iconstudio_scan_library
参数：
- `folder`（string，必填）：本地目录路径（相对或绝对）。

递归扫描 `.ico/.png/.svg`，跳过 `.git`、`node_modules`、`__pycache__`、`.svn`；最大目录深度 8，最多返回 500 条。每条返回 `name/title/category(父目录名)/format/size(bytes)/tags/path/description/usage`。

目录不存在返回 `{"ok":false,"error":"folder_not_found","errorCode":404,"folder":"..."}`。

### 5. iconstudio_inspect_asset
参数：
- `query`（string，必填）：内置名称（如 `home`）、内置逻辑路径（如 `assets/nav/home.svg`）或外部文件路径。

返回：
- 内置命中：`{ok:true,found:true,source:"builtin",asset:{...}}`
- 文件命中：`{ok:true,found:true,source:"file",asset:{...}}`
- 未命中：`{ok:true,found:false,error:"asset_not_found",errorCode:404,query:"..."}`

### 6. iconstudio_export_catalog
参数：
- `output`（string，必填）：导出 JSON 文件路径（自动创建父目录，写入绝对路径）。

返回 `{ok:true,exported:20,path:"..."}`；写入异常返回 `{"ok":false,"error":"export_failed","errorCode":500,"message":"..."}`。

### 7. iconstudio_selfcheck
无参数。返回 `{ok, check:"selfcheck", status:"PASS"|"FAIL", checks:[...]}`，检查内置 20 图标、搜索 arrow 返回 2、导航分类返回 5。

## tools/call 响应格式

成功时：

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "result": {
    "content": [
      {"type": "text", "text": "{\"ok\":true,\"status\":\"PASS\",...}"}
    ],
    "isError": false
  }
}
```

`text` 是字符串化 JSON，调用方需再解析一次；业务错误也通过内层 `ok:false` 表达，因此 `isError` 固定为 `false`。未知工具名返回内层 `{"ok":false,"error":"unknown_tool","errorCode":404,"tool":"..."}`。

## 调试示例（stdio 请求）

```json
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke","version":"1.0.0"}}}
{"jsonrpc":"2.0","method":"notifications/initialized"}
{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"iconstudio_scan_library","arguments":{"folder":"."}}}
```

## 验证与边界

- `scripts/smoke_test.ps1` 已验证 initialize、tools/list（7 个）、selfcheck、search、scan。
- 未提供 HTTP/SSE 传输与鉴权；服务限定为本机 stdio 子进程。
- 未做并发请求队列：调用方顺序写入/读取即可；服务逐行同步处理。
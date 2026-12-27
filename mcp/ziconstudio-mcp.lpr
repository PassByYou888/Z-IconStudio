{ Z-IconStudio MCP server - JSON-RPC 2.0 over stdio }
program ziconstudio_mcp;

{$mode objfpc}{$H+}
{$IFDEF MSWINDOWS}{$CODEPAGE UTF8}{$ENDIF}

uses
  SysUtils,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  Z.IconStudio.Types, Z.IconStudio.Service;

const
  ProtocolVersion = '2024-11-05';

function ToolListJSON: string;
begin
  Result := '{"tools":[' +
    '{"name":"iconstudio_capabilities","description":"Return Z-IconStudio version, CLI commands, MCP tools, filters and platform boundary.","inputSchema":{"type":"object","properties":{}}},' +
    '{"name":"iconstudio_list_assets","description":"List built-in icon assets with optional category, format and keyword filters.","inputSchema":{"type":"object","properties":{"category":{"type":"string","description":"导航/操作/状态/媒体/品牌 or all"},"format":{"type":"string","description":"SVG/PNG/ICO or all"},"query":{"type":"string","description":"optional keyword"}}}},' +
    '{"name":"iconstudio_search_assets","description":"Search built-in icon assets by keyword across name, Chinese title, tags, path and description.","inputSchema":{"type":"object","properties":{"query":{"type":"string"},"limit":{"type":"integer"}},"required":["query"]}},' +
    '{"name":"iconstudio_scan_library","description":"Recursively scan a local folder for .ico/.png/.svg icon files (max 500 results, depth 8).","inputSchema":{"type":"object","properties":{"folder":{"type":"string"}},"required":["folder"]}},' +
    '{"name":"iconstudio_inspect_asset","description":"Inspect one built-in asset by name/path, or one external icon file by path.","inputSchema":{"type":"object","properties":{"query":{"type":"string"}},"required":["query"]}},' +
    '{"name":"iconstudio_export_catalog","description":"Export the built-in 20-icon catalog as JSON to a local file.","inputSchema":{"type":"object","properties":{"output":{"type":"string"}},"required":["output"]}},' +
    '{"name":"iconstudio_selfcheck","description":"Run built-in catalog, search and category filter self checks.","inputSchema":{"type":"object","properties":{}}}' +
    ']}';
end;

function CallTool(const Name, Args: string): string;
var
  Q, Cat, Fmt, Folder, OutFile: string;
  Limit: Integer;
begin
  if Name = 'iconstudio_capabilities' then
    Result := CapabilitiesJSON
  else if Name = 'iconstudio_list_assets' then
  begin
    Cat := JsonGetString(Args, 'category');
    Fmt := JsonGetString(Args, 'format');
    Q := JsonGetString(Args, 'query');
    Result := ListAssetsJSON(Cat, Fmt, Q);
  end
  else if Name = 'iconstudio_search_assets' then
  begin
    Q := JsonGetString(Args, 'query');
    Limit := JsonGetInt(Args, 'limit', 50);
    Result := SearchAssetsJSON(Q, Limit);
  end
  else if Name = 'iconstudio_scan_library' then
  begin
    Folder := JsonGetString(Args, 'folder');
    Result := ScanLibraryJSON(Folder);
  end
  else if Name = 'iconstudio_inspect_asset' then
  begin
    Q := JsonGetString(Args, 'query');
    Result := InspectAssetJSON(Q);
  end
  else if Name = 'iconstudio_export_catalog' then
  begin
    OutFile := JsonGetString(Args, 'output');
    Result := ExportCatalogJSON(OutFile);
  end
  else if Name = 'iconstudio_selfcheck' then
    Result := SelfcheckJSON
  else
    Result := '{"ok":false,"error":"unknown_tool","errorCode":404,"tool":"' +
      JsonEscape(Name) + '"}';
end;

function ExtractId(const Req: string): string;
var
  P, I: Integer;
begin
  Result := 'null';
  P := Pos('"id"', Req);
  if P = 0 then Exit;
  P := P + 4;
  while (P <= Length(Req)) and (Req[P] <> ':') do Inc(P);
  Inc(P);
  while (P <= Length(Req)) and (Req[P] in [' ', #9, #10, #13]) do Inc(P);
  if P > Length(Req) then Exit;
  if Req[P] = '"' then
  begin
    I := P + 1;
    while (I <= Length(Req)) and (Req[I] <> '"') do Inc(I);
    Result := Copy(Req, P, I - P + 1);
  end
  else
  begin
    I := P;
    while (I <= Length(Req)) and not (Req[I] in [',','}',' ', #10, #13]) do Inc(I);
    Result := Copy(Req, P, I - P);
    if Result = '' then Result := 'null';
  end;
end;

function ExtractMethod(const Req: string): string;
begin
  Result := JsonGetString(Req, 'method');
end;

function ExtractParams(const Req: string): string;
var
  P, Depth, Start: Integer;
  InStr, Esc: Boolean;
begin
  Result := '';
  P := Pos('"params"', Req);
  if P = 0 then Exit;
  P := P + 8;
  while (P <= Length(Req)) and (Req[P] <> ':') do Inc(P);
  Inc(P);
  while (P <= Length(Req)) and (Req[P] in [' ', #9, #10, #13]) do Inc(P);
  if P > Length(Req) then Exit;
  Start := P;
  if Req[P] = '{' then
  begin
    Depth := 0; InStr := False; Esc := False;
    while P <= Length(Req) do
    begin
      if InStr then
      begin
        if Esc then Esc := False
        else if Req[P] = '\' then Esc := True
        else if Req[P] = '"' then InStr := False;
      end
      else
      begin
        if Req[P] = '"' then InStr := True
        else if Req[P] = '{' then Inc(Depth)
        else if Req[P] = '}' then
        begin
          Dec(Depth);
          if Depth = 0 then
          begin
            Result := Copy(Req, Start, P - Start + 1);
            Exit;
          end;
        end;
      end;
      Inc(P);
    end;
  end;
end;

function ExtractArguments(const Params: string): string;
var
  P, Depth, Start: Integer;
  InStr, Esc: Boolean;
begin
  Result := '{}';
  P := Pos('"arguments"', Params);
  if P = 0 then P := Pos('"args"', Params);
  if P = 0 then Exit;
  while (P <= Length(Params)) and (Params[P] <> ':') do Inc(P);
  Inc(P);
  while (P <= Length(Params)) and (Params[P] in [' ', #9, #10, #13]) do Inc(P);
  if P > Length(Params) then Exit;
  Start := P;
  if Params[P] = '{' then
  begin
    Depth := 0; InStr := False; Esc := False;
    while P <= Length(Params) do
    begin
      if InStr then
      begin
        if Esc then Esc := False
        else if Params[P] = '\' then Esc := True
        else if Params[P] = '"' then InStr := False;
      end
      else
      begin
        if Params[P] = '"' then InStr := True
        else if Params[P] = '{' then Inc(Depth)
        else if Params[P] = '}' then
        begin
          Dec(Depth);
          if Depth = 0 then
          begin
            Result := Copy(Params, Start, P - Start + 1);
            Exit;
          end;
        end;
      end;
      Inc(P);
    end;
  end;
end;

function ExtractToolName(const Params: string): string;
var
  P, I, Start: Integer;
  Key: string;
begin
  Result := '';
  Key := '"name"';
  P := Pos(Key, Params);
  if P = 0 then Exit;
  P := P + Length(Key);
  while (P <= Length(Params)) and (Params[P] <> ':') do Inc(P);
  Inc(P);
  while (P <= Length(Params)) and (Params[P] in [' ', #9, #10, #13]) do Inc(P);
  if (P > Length(Params)) or (Params[P] <> '"') then Exit;
  Inc(P); Start := P; I := P;
  while (I <= Length(Params)) and (Params[I] <> '"') do Inc(I);
  if I > Start then Result := Copy(Params, Start, I - Start);
end;

procedure Emit(const S: string);
begin
  WriteLn(S);
  Flush(Output);
end;

function MakeResult(const Id, Text: string): string;
begin
  Result := '{"jsonrpc":"2.0","id":' + Id +
    ',"result":{"content":[{"type":"text","text":"' + JsonEscape(Text) + '"}],"isError":false}}';
end;

function MakeError(const Id: string; Code: Integer; const Msg: string): string;
begin
  Result := '{"jsonrpc":"2.0","id":' + Id + ',"error":{"code":' + IntToStr(Code) +
    ',"message":"' + JsonEscape(Msg) + '"}}';
end;

var
  Line, Method, Id, Params, ToolName, ToolArgs, Output: string;
begin
  {$IFDEF MSWINDOWS}SetConsoleOutputCP(65001);{$ENDIF}
  SetMultiByteConversionCodePage(CP_UTF8);
  Id := 'null';
  while not EOF(Input) do
  begin
    ReadLn(Line);
    Line := Trim(Line);
    if Line = '' then Continue;
    Id := ExtractId(Line);
    Method := ExtractMethod(Line);
    if Method = 'initialize' then
    begin
      Emit('{"jsonrpc":"2.0","id":' + Id +
        ',"result":{"protocolVersion":"' + ProtocolVersion + '","capabilities":{"tools":{}},' +
        '"serverInfo":{"name":"ziconstudio-mcp","version":"' + IconStudioVersion + '"}}}');
    end
    else if Method = 'notifications/initialized' then
    begin
      { notification: no response }
    end
    else if Method = 'ping' then
      Emit('{"jsonrpc":"2.0","id":' + Id + ',"result":{}}')
    else if Method = 'tools/list' then
      Emit('{"jsonrpc":"2.0","id":' + Id + ',"result":' + ToolListJSON + '}')
    else if Method = 'tools/call' then
    begin
      Params := ExtractParams(Line);
      ToolName := ExtractToolName(Params);
      ToolArgs := ExtractArguments(Params);
      Output := CallTool(ToolName, ToolArgs);
      Emit(MakeResult(Id, Output));
    end
    else if Method = 'resources/list' then
      Emit('{"jsonrpc":"2.0","id":' + Id + ',"result":{"resources":[]}}')
    else if Method = 'prompts/list' then
      Emit('{"jsonrpc":"2.0","id":' + Id + ',"result":{"prompts":[]}}')
    else if Method <> '' then
      Emit(MakeError(Id, -32601, 'Method not found: ' + Method));
  end;
end.
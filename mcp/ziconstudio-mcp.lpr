{ Z-IconStudio MCP server - JSON-RPC 2.0 over stdio }
program ziconstudio_mcp;

{$mode objfpc}{$H+}
{$IFDEF MSWINDOWS}{$CODEPAGE UTF8}{$ENDIF}

uses
  SysUtils,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  Z.IconStudio.Types, Z.IconStudio.Service, Z.IconStudio.Imaging, Z.IconStudio.SDStudio;

const
  ProtocolVersion = '2024-11-05';

function ToolListJSON: string;
begin
  Result := '{"tools":[' +
    '{"name":"iconstudio_capabilities","description":"Return Z-IconStudio 2.2 version, supported image/video assets, launch options, integration env, CLI commands, MCP tools, filters and platform boundary.","inputSchema":{"type":"object","properties":{}}},' +
    '{"name":"iconstudio_integration_status","description":"Report availability and resolved paths of Z-IconStudio ecosystem integrations: PaintFE-LF image editor, Z-Shotcut-LF video editor (LingoFuse bridge + runtime), Z-MediaStudio playback, and zSD Studio (SD.Cpp Studio / zSDCPP-LF) AI icon generation HTTP API.","inputSchema":{"type":"object","properties":{}}},' +
    '{"name":"iconstudio_paintfe_edit","description":"Open an image in PaintFE-LF with the host-return protocol and wait for completion. Saves a new PNG (input is never overwritten); src/dst optional auto-naming when dst omitted.","inputSchema":{"type":"object","properties":{"src":{"type":"string"},"dst":{"type":"string"},"format":{"type":"string","description":"optional png/jpg/webp"},"quality":{"type":"integer"}},"required":["src"]}},' +
    '{"name":"iconstudio_shotcut_edit","description":"Open a video in Z-Shotcut-LF via its LingoFuse IPC service and wait for Finish/Export or Cancel. Exports to a new MP4 and MLT project (original untouched).","inputSchema":{"type":"object","properties":{"input":{"type":"string"},"output":{"type":"string"},"project":{"type":"string"}},"required":["input"]}},' +
    '{"name":"iconstudio_play_video","description":"Launch Z-MediaStudio to play a local video through its --play=<file> entry point.","inputSchema":{"type":"object","properties":{"path":{"type":"string"}},"required":["path"]}},' +
    '{"name":"iconstudio_list_assets","description":"List built-in icon assets with optional category, format and keyword filters.","inputSchema":{"type":"object","properties":{"category":{"type":"string","description":"导航/操作/状态/媒体/品牌 or all"},"format":{"type":"string","description":"SVG/PNG/ICO or all"},"query":{"type":"string","description":"optional keyword"}}}},' +
    '{"name":"iconstudio_search_assets","description":"Search built-in icon assets by keyword across name, Chinese title, tags, path and description.","inputSchema":{"type":"object","properties":{"query":{"type":"string"},"limit":{"type":"integer"}},"required":["query"]}},' +
    '{"name":"iconstudio_scan_library","description":"Recursively scan a local folder for icon/image/video files (.ico .png .jpg .jpeg .bmp .gif .tga .tif .tiff .svg .mp4 .m4v .mkv .mov .avi .webm .wmv), returning format/kind metadata (max 500 results, depth 8).","inputSchema":{"type":"object","properties":{"folder":{"type":"string"}},"required":["folder"]}},' +
    '{"name":"iconstudio_inspect_asset","description":"Inspect one built-in asset by name/path, or one external icon/image file by path.","inputSchema":{"type":"object","properties":{"query":{"type":"string"}},"required":["query"]}},' +
    '{"name":"iconstudio_export_catalog","description":"Export the built-in 20-icon catalog as JSON to a local file.","inputSchema":{"type":"object","properties":{"output":{"type":"string"}},"required":["output"]}},' +
    '{"name":"iconstudio_selfcheck","description":"Run catalog, search, category, imaging (PNG/ICO/JPEG), integration contract, zSD Studio contract and chroma-key pipeline self checks.","inputSchema":{"type":"object","properties":{}}},' +
    '{"name":"iconstudio_image_info","description":"Read metadata of an ICO/PNG/JPG/BMP/GIF/TGA/TIFF file: format, dimensions, alpha, bytes and ICO layer list.","inputSchema":{"type":"object","properties":{"path":{"type":"string"}},"required":["path"]}},' +
    '{"name":"iconstudio_convert_image","description":"Convert an image between ICO/PNG/JPG/BMP/TGA/TIFF with optional JPEG quality and max width/height bounds.","inputSchema":{"type":"object","properties":{"src":{"type":"string"},"dst":{"type":"string"},"format":{"type":"string"},"quality":{"type":"integer"},"maxWidth":{"type":"integer"},"maxHeight":{"type":"integer"}},"required":["src","dst"]}},' +
    '{"name":"iconstudio_resize_image","description":"Resize an image to exact width x height (bilinear or nearest) and save as PNG/JPG/BMP/TGA/TIFF/ICO.","inputSchema":{"type":"object","properties":{"src":{"type":"string"},"dst":{"type":"string"},"width":{"type":"integer"},"height":{"type":"integer"},"mode":{"type":"string","description":"bilinear or nearest"}},"required":["src","dst","width","height"]}},' +
    '{"name":"iconstudio_crop_image","description":"Crop a rectangle (x, y, width, height) from an image and save the result.","inputSchema":{"type":"object","properties":{"src":{"type":"string"},"dst":{"type":"string"},"x":{"type":"integer"},"y":{"type":"integer"},"width":{"type":"integer"},"height":{"type":"integer"}},"required":["src","dst","width","height"]}},' +
    '{"name":"iconstudio_compile_ico","description":"Compile a source image into a multi-size Windows .ico (default sizes 16,24,32,48,64,128,256; fit modes: fit, stretch, crop).","inputSchema":{"type":"object","properties":{"src":{"type":"string"},"dst":{"type":"string"},"sizes":{"type":"string"},"fit":{"type":"string"}},"required":["src","dst"]}},' +
    '{"name":"iconstudio_extract_ico","description":"Extract every layer of an .ico file into PNG files under outDir (defaults to the ico folder).","inputSchema":{"type":"object","properties":{"ico":{"type":"string"},"outDir":{"type":"string"}},"required":["ico"]}},' +
    '{"name":"iconstudio_batch_convert","description":"Recursively convert all supported images in a folder to a target format (or square size) into outDir.","inputSchema":{"type":"object","properties":{"folder":{"type":"string"},"outDir":{"type":"string"},"format":{"type":"string"},"quality":{"type":"integer"},"size":{"type":"integer"}},"required":["folder"]}},' +
    '{"name":"iconstudio_generate_icon_set","description":"Generate an app icon set from one source image: multi-size .ico plus PNG sizes 16/24/32/48/64/128/256 and 512.","inputSchema":{"type":"object","properties":{"src":{"type":"string"},"outDir":{"type":"string"},"name":{"type":"string"}},"required":["src"]}},' +
    '{"name":"iconstudio_sd_status","description":"Probe zSD Studio (SD.Cpp Studio / zSDCPP-LF stable-diffusion.cpp) HTTP API: reachability, /health payload, resolved zSDStudio.exe path, API URL/token/backend config, model and style presets.","inputSchema":{"type":"object","properties":{"api_url":{"type":"string"},"api_token":{"type":"string"},"sd_exe":{"type":"string"},"backend":{"type":"string","description":"auto/gpu/cpu"},"timeout_ms":{"type":"integer"}}}},' +
    '{"name":"iconstudio_generate_icon","description":"Generate an app icon with local zSD Studio (SD.Cpp Studio / stable-diffusion.cpp). Sends an icon prompt forcing a solid pure-black background, waits for the diffusion job, downloads the PNG, then by default chroma-keys black to transparent (soft edge + color decontamination) and optionally fits to icon_size. Auto-launches zSDStudio.exe --api-only when the API is not running. No Doubao image model is used.","inputSchema":{"type":"object","properties":{"prompt":{"type":"string","description":"icon subject, e.g. cute robot head"},"style":{"type":"string","description":"flat/glass/neon/3d"},"negative_prompt":{"type":"string"},"model":{"type":"string","description":"default z-image-turbo (best real-world pure black background adherence); sd-turbo is faster but weaker at background control"},"width":{"type":"integer"},"height":{"type":"integer"},"steps":{"type":"integer"},"cfg":{"type":"number"},"seed":{"type":"integer"},"sampler":{"type":"string"},"scheduler":{"type":"string"},"count":{"type":"integer","description":"1..4"},"out":{"type":"string","description":"output PNG path"},"outdir":{"type":"string"},"name":{"type":"string"},"keep_raw":{"type":"boolean"},"auto_transparent":{"type":"boolean","description":"default true: pure-black background to transparent"},"key_color":{"type":"string","description":"default #000000"},"tolerance":{"type":"integer"},"softness":{"type":"integer"},"key_mode":{"type":"string","description":"edge (default: border-connected background only, preserves dark interior details) or global (removes all near-key pixels)"},"decontaminate":{"type":"boolean"},"icon_size":{"type":"integer","description":"optional square fit, e.g. 256"},"timeout_seconds":{"type":"integer"},"api_url":{"type":"string"},"api_token":{"type":"string"},"sd_exe":{"type":"string"},"backend":{"type":"string"},"auto_start":{"type":"boolean"}},"required":["prompt"]}},' +
    '{"name":"iconstudio_chroma_key","description":"Convert a solid or near-black background (or custom #RRGGBB key color) to a transparent PNG. mode=global removes all near-key pixels; mode=edge only removes border-connected background. Soft edge recovery and color decontamination remove dark halos. Output must be .png.","inputSchema":{"type":"object","properties":{"src":{"type":"string"},"dst":{"type":"string","description":"output .png path (auto-named when omitted)"},"color":{"type":"string","description":"key color, default #000000"},"tolerance":{"type":"integer","description":"0..255, default 16"},"softness":{"type":"integer","description":"0..255, default 48"},"mode":{"type":"string","description":"edge (default) or global"},"decontaminate":{"type":"boolean","description":"default true"}},"required":["src"]}},' +
    '{"name":"iconstudio_classify","description":"Classify icons/small images (ICO/PNG/JPG/BMP/GIF/TGA/TIFF) by role/style/subject/tags. Fast algorithm path uses Z.Learn.IconClassify rules + prototype kNN and returns confidence + gray-zone flag. Optional deep=true calls local Z-AgentHub vision LLM only for gray-zone (mode=gray, default) or all items (mode=all) and caches results. Accepts a single file or a folder.","inputSchema":{"type":"object","properties":{"path":{"type":"string","description":"image file or folder"},"deep":{"type":"boolean","description":"enable local Z-AgentHub vision LLM refinement"},"mode":{"type":"string","description":"gray (default) or all"},"output":{"type":"string","description":"optional JSON output file for folder classification"}},"required":["path"]}}' +
    ']}';
end;

function JsonGetBool(const Json, Key: string; Def: Boolean): Boolean;
var
  P: Integer;
  T: string;
begin
  Result := Def;
  P := Pos('"' + Key + '"', Json);
  if P = 0 then Exit;
  P := P + Length(Key) + 2;
  while (P <= Length(Json)) and (Json[P] <> ':') do Inc(P);
  if P > Length(Json) then Exit;
  Inc(P);
  while (P <= Length(Json)) and (Json[P] in [' ', #9, #10, #13]) do Inc(P);
  T := LowerCase(Copy(Json, P, 5));
  if (Copy(T, 1, 4) = 'true') or (T[1] = '1') then Result := True
  else if (Copy(T, 1, 5) = 'false') or (T[1] = '0') then Result := False;
end;

function CallTool(const Name, Args: string): string;
var
  Q, Cat, Fmt, Folder, OutFile, Src, Dst, Mode, FitMode, Sizes, NameBase: string;
  Color, Style, Neg, Model, Sampler, Scheduler, ApiUrl, ApiToken, SDExe, Backend: string;
  Limit, Quality, MaxW, MaxH, W, H, Size, X, Y: Integer;
  Tol, Soft, IconSize, TimeoutSec: Int64;
  SD: TIconGenOptions;
begin
  if Name = 'iconstudio_capabilities' then
    Result := CapabilitiesJSON
  else if Name = 'iconstudio_integration_status' then
    Result := IntegrationsJSONPublic
  else if Name = 'iconstudio_paintfe_edit' then
  begin
    Src := JsonGetString(Args, 'src');
    Dst := JsonGetString(Args, 'dst');
    Fmt := JsonGetString(Args, 'format');
    Quality := JsonGetInt(Args, 'quality', 0);
    Result := PaintFEEditToolJSON(Src, Dst, Fmt, Quality);
  end
  else if Name = 'iconstudio_shotcut_edit' then
  begin
    Src := JsonGetString(Args, 'input');
    Dst := JsonGetString(Args, 'output');
    OutFile := JsonGetString(Args, 'project');
    Result := ShotcutEditToolJSON(Src, Dst, OutFile);
  end
  else if Name = 'iconstudio_play_video' then
  begin
    Src := JsonGetString(Args, 'path');
    Result := PlayVideoToolJSON(Src);
  end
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
  else if Name = 'iconstudio_image_info' then
    Result := ImageInfoJSON(JsonGetString(Args, 'path'))
  else if Name = 'iconstudio_convert_image' then
  begin
    Src := JsonGetString(Args, 'src');
    Dst := JsonGetString(Args, 'dst');
    Fmt := JsonGetString(Args, 'format');
    Quality := JsonGetInt(Args, 'quality', 90);
    MaxW := JsonGetInt(Args, 'maxWidth', 0);
    MaxH := JsonGetInt(Args, 'maxHeight', 0);
    Result := ConvertImageJSON(Src, Dst, Fmt, Quality, MaxW, MaxH);
  end
  else if Name = 'iconstudio_resize_image' then
  begin
    Src := JsonGetString(Args, 'src');
    Dst := JsonGetString(Args, 'dst');
    W := JsonGetInt(Args, 'width', 0);
    H := JsonGetInt(Args, 'height', 0);
    Mode := JsonGetString(Args, 'mode');
    if Mode = '' then Mode := 'bilinear';
    Result := ResizeImageJSON(Src, Dst, W, H, Mode);
  end
  else if Name = 'iconstudio_crop_image' then
  begin
    Src := JsonGetString(Args, 'src');
    Dst := JsonGetString(Args, 'dst');
    X := JsonGetInt(Args, 'x', 0);
    Y := JsonGetInt(Args, 'y', 0);
    W := JsonGetInt(Args, 'width', 0);
    H := JsonGetInt(Args, 'height', 0);
    Result := CropImageJSON(Src, Dst, X, Y, W, H);
  end
  else if Name = 'iconstudio_compile_ico' then
  begin
    Src := JsonGetString(Args, 'src');
    Dst := JsonGetString(Args, 'dst');
    Sizes := JsonGetString(Args, 'sizes');
    if Sizes = '' then Sizes := '16,24,32,48,64,128,256';
    FitMode := JsonGetString(Args, 'fit');
    if FitMode = '' then FitMode := 'fit';
    Result := CompileIcoJSON(Src, Dst, Sizes, FitMode);
  end
  else if Name = 'iconstudio_extract_ico' then
  begin
    Src := JsonGetString(Args, 'ico');
    Dst := JsonGetString(Args, 'outDir');
    Result := ExtractIcoJSON(Src, Dst);
  end
  else if Name = 'iconstudio_batch_convert' then
  begin
    Folder := JsonGetString(Args, 'folder');
    OutFile := JsonGetString(Args, 'outDir');
    Fmt := JsonGetString(Args, 'format');
    if Fmt = '' then Fmt := 'PNG';
    Quality := JsonGetInt(Args, 'quality', 90);
    Size := JsonGetInt(Args, 'size', 0);
    Result := BatchConvertJSON(Folder, Fmt, OutFile, Quality, Size);
  end
  else if Name = 'iconstudio_generate_icon_set' then
  begin
    Src := JsonGetString(Args, 'src');
    OutFile := JsonGetString(Args, 'outDir');
    NameBase := JsonGetString(Args, 'name');
    Result := IconSetJSON(Src, OutFile, NameBase);
  end
  else if Name = 'iconstudio_sd_status' then
  begin
    ApiUrl := JsonGetString(Args, 'api_url');
    ApiToken := JsonGetString(Args, 'api_token');
    SDExe := JsonGetString(Args, 'sd_exe');
    Backend := JsonGetString(Args, 'backend');
    if ApiUrl = '' then ApiUrl := ResolveSDApiUrl;
    if ApiToken = '' then ApiToken := ResolveSDApiToken;
    if SDExe = '' then SDExe := ResolveSDStudioExe;
    if Backend = '' then Backend := ResolveSDBackend;
    TimeoutSec := JsonGetInt(Args, 'timeout_ms', 1200);
    Result := SDStatusJSON(SDExe, ApiUrl, ApiToken, Backend, TimeoutSec);
  end
  else if Name = 'iconstudio_generate_icon' then
  begin
    FillChar(SD, SizeOf(SD), 0);
    SD.Prompt := JsonGetString(Args, 'prompt');
    SD.Style := JsonGetString(Args, 'style');
    if SD.Style = '' then SD.Style := 'flat';
    Neg := JsonGetString(Args, 'negative_prompt');
    if Neg = '' then Neg := JsonGetString(Args, 'negative');
    SD.NegativePrompt := Neg;
    Model := JsonGetString(Args, 'model');
    if Model = '' then Model := 'z-image-turbo';
    SD.Model := Model;
    SD.Sampler := JsonGetString(Args, 'sampler');
    SD.Scheduler := JsonGetString(Args, 'scheduler');
    SD.Width := JsonGetInt(Args, 'width', 512);
    SD.Height := JsonGetInt(Args, 'height', 512);
    SD.Steps := JsonGetInt(Args, 'steps', 0);
    SD.Cfg := StrToFloatDef(JsonGetString(Args, 'cfg'), 0.0);
    SD.Seed := JsonGetInt(Args, 'seed', -1);
    SD.Count := JsonGetInt(Args, 'count', 1);
    OutFile := JsonGetString(Args, 'out');
    if OutFile = '' then OutFile := JsonGetString(Args, 'dst');
    SD.OutFile := OutFile;
    SD.OutDir := JsonGetString(Args, 'outdir');
    if SD.OutDir = '' then SD.OutDir := JsonGetString(Args, 'out_dir');
    SD.BaseName := JsonGetString(Args, 'name');
    SD.TimeoutSec := JsonGetInt(Args, 'timeout_seconds', 300);
    SD.KeepRaw := JsonGetBool(Args, 'keep_raw', False);
    SD.AutoTransparent := JsonGetBool(Args, 'auto_transparent', True);
    Color := JsonGetString(Args, 'key_color');
    if Color = '' then Color := JsonGetString(Args, 'color');
    if Color = '' then Color := '#000000';
    SD.KeyColor := Color;
    Tol := JsonGetInt(Args, 'tolerance', 16);
    if Tol < 0 then Tol := 16;
    Soft := JsonGetInt(Args, 'softness', 48);
    if Soft < 0 then Soft := 48;
    SD.Tolerance := Tol;
    SD.Softness := Soft;
    SD.KeyMode := JsonGetString(Args, 'key_mode');
    if SD.KeyMode = '' then SD.KeyMode := JsonGetString(Args, 'mode');
    if SD.KeyMode = '' then SD.KeyMode := 'edge';
    SD.Decontaminate := JsonGetBool(Args, 'decontaminate', True);
    IconSize := JsonGetInt(Args, 'icon_size', 0);
    if IconSize < 0 then IconSize := 0;
    SD.IconSize := IconSize;
    SD.ApiUrl := JsonGetString(Args, 'api_url');
    SD.ApiToken := JsonGetString(Args, 'api_token');
    SD.SdExe := JsonGetString(Args, 'sd_exe');
    SD.Backend := JsonGetString(Args, 'backend');
    SD.AutoStart := JsonGetBool(Args, 'auto_start', True);
    Result := SDGenerateIconJSON(SD);
  end
  else if Name = 'iconstudio_chroma_key' then
  begin
    Src := JsonGetString(Args, 'src');
    Dst := JsonGetString(Args, 'dst');
    if Dst = '' then Dst := JsonGetString(Args, 'out');
    Color := JsonGetString(Args, 'color');
    if Color = '' then Color := '#000000';
    Tol := JsonGetInt(Args, 'tolerance', 16);
    if Tol < 0 then Tol := 16;
    Soft := JsonGetInt(Args, 'softness', 48);
    if Soft < 0 then Soft := 48;
    Mode := JsonGetString(Args, 'mode');
    if Mode = '' then Mode := 'edge';
    Result := ChromaKeyToolJSON(Src, Dst, Color, Tol, Soft, Mode,
      JsonGetBool(Args, 'decontaminate', True));
  end
  else if Name = 'iconstudio_classify' then
  begin
    Q := JsonGetString(Args, 'path');
    Mode := JsonGetString(Args, 'mode');
    if Mode = '' then Mode := 'gray';
    OutFile := JsonGetString(Args, 'output');
    Result := ClassifyToolJSON(Q, Mode, OutFile, JsonGetBool(Args, 'deep', False));
  end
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
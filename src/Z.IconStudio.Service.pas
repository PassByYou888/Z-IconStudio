{ Z-IconStudio service layer: catalog query, folder scanning and JSON output }
unit Z.IconStudio.Service;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses SysUtils, Classes, Z.IconStudio.Types, Z.IconStudio.Imaging,
  PaintFE.Editor.Host, Z.IconStudio.Integrations, Z.IconStudio.SDStudio,
  Z.IconStudio.Classify;

function CapabilitiesJSON: string;
function IntegrationsJSONPublic: string;
function PaintFEEditToolJSON(const Src, Dst, Format: string; Quality: Integer): string;
function ShotcutEditToolJSON(const InputFile, OutputFile, ProjectFile: string): string;
function PlayVideoToolJSON(const VideoFile: string): string;
function ListAssetsJSON(const Category, FormatName, Query: string): string;
function SearchAssetsJSON(const Query: string; Limit: Integer): string;
function ScanLibraryJSON(const Folder: string): string;
function InspectAssetJSON(const Query: string): string;
function ExportCatalogJSON(const OutputFile: string): string;
function ClassifyToolJSON(const Path, Mode, OutFile: string; Deep: Boolean): string;
function SelfcheckJSON: string;
function JsonGetString(const Json, Key: string): string;
function JsonGetInt(const Json, Key: string; DefaultValue: Integer): Integer;

implementation

function IfThenStr(B: Boolean; const A, Z: string): string;
begin
  if B then Result := A else Result := Z;
end;

function AssetToJSON(const A: TIconAsset; IncludeUsage: Boolean): string;
var
  Tags: TStringList;
  I: Integer;
  TagsJson: string;
begin
  Tags := TStringList.Create;
  try
    Tags.StrictDelimiter := True;
    Tags.Delimiter := ',';
    Tags.DelimitedText := A.Tags;
    TagsJson := '';
    for I := 0 to Tags.Count - 1 do
    begin
      if TagsJson <> '' then TagsJson := TagsJson + ',';
      TagsJson := TagsJson + '"' + JsonEscape(Trim(Tags[I])) + '"';
    end;
    Result := '{"name":"' + JsonEscape(A.Name) + '"' +
      ',"title":"' + JsonEscape(A.CnName) + '"' +
      ',"category":"' + JsonEscape(A.Category) + '"' +
      ',"format":"' + JsonEscape(A.Fmt) + '"' +
      ',"size":"' + JsonEscape(A.SizeText) + '"' +
      ',"tags":[' + TagsJson + ']' +
      ',"path":"' + JsonEscape(A.Path) + '"' +
      ',"description":"' + JsonEscape(A.Desc) + '"';
    if IncludeUsage then
      Result := Result + ',"usage":"' + JsonEscape(UsageForCategory(A.Category)) + '"';
    Result := Result + '}';
  finally
    Tags.Free;
  end;
end;

function MatchAsset(const A: TIconAsset; const Category, FormatName, Query: string): Boolean;
var
  LCat, LFmt, LQ, Hay: string;
begin
  LCat := LowerCase(Trim(Category));
  LFmt := LowerCase(Trim(FormatName));
  LQ := LowerCase(Trim(Query));
  if (LCat <> '') and (LCat <> 'all') and (LCat <> '全部') and
     (LowerCase(A.Category) <> LCat) then
    Exit(False);
  if (LFmt <> '') and (LFmt <> 'all') and (LFmt <> '全部') and
     (LowerCase(A.Fmt) <> LFmt) then
    Exit(False);
  if LQ <> '' then
  begin
    Hay := LowerCase(A.Name + ' ' + A.CnName + ' ' + A.Category + ' ' +
      A.Fmt + ' ' + A.SizeText + ' ' + A.Tags + ' ' + A.Path + ' ' + A.Desc);
    if Pos(LQ, Hay) = 0 then Exit(False);
  end;
  Result := True;
end;

function CapabilitiesJSON: string;
begin
  Result := '{"ok":true,"name":"Z-IconStudio","version":"' + IconStudioVersion + '"' +
    ',"kind":"tool","ui":"Lazarus/LCL desktop workbench (lfm+pas)"' +
    ',"cli":"ziconstudio-cli","mcp":"ziconstudio-mcp (JSON-RPC 2.0 stdio)"' +
    ',"categories":["导航","操作","状态","媒体","品牌"]' +
    ',"readFormats":["ICO","PNG","JPG","JPEG","BMP","GIF","TGA","TIFF","SVG(metadata)","MP4/M4V/MKV/MOV/AVI/WEBM/WMV(video asset)"]' +
    ',"writeFormats":["ICO","PNG","JPG","BMP","TGA","TIFF"]' +
    ',"scanExtensions":[".ico",".png",".jpg",".jpeg",".bmp",".gif",".tga",".tif",".tiff",".svg",".mp4",".m4v",".mkv",".mov",".avi",".webm",".wmv"]' +
    ',"builtinCount":20' +
    ',"features":["folder path launch (--path)","image viewer","image editor (resize/crop/rotate/flip/adjust)","multi-size ICO compiler (16..256)","ICO layer extraction","format conversion PNG/JPG/BMP/GIF/TGA/TIFF","icon set generator (ico + png sizes)","batch convert","category/format/search/favorites","dual theme","catalog export","video assets in folder library","PaintFE-LF deep image editing (host-return protocol)","Z-Shotcut-LF deep video editing (LingoFuse service via bridge)","Z-MediaStudio video playback (--play=<file>)","zSD Studio / SD.Cpp Studio AI icon generation (local stable-diffusion.cpp HTTP API, auto-launch)","pure-black background chroma key to transparent PNG (soft edge, color decontamination, optional square icon fit)","AI icon prompt templates: solid black background, centered, flat/glass/neon/3d styles","fast icon classification (portable Z.Learn.IconClassify rules + prototype kNN: role/style/confidence/gray-zone)","LLM fine-grained classification fallback (local Z-AgentHub vision model, gray-zone/selected only, JSON-constrained, cached)"]' +
    ',"launchOptions":["--path=<dir>","--file=<file>","--theme=light|dark","--scenario=<n|editor|ico|ai>"]' +
    ',"cliCommands":["capabilities","integrations","list","search","scan","inspect","export","selfcheck","info","convert","resize","crop","compile-ico","extract-ico","batch","icon-set","paintfe-edit","shotcut-edit","play-video","sd-status","sd-generate-icon","chroma-key","classify"]' +
    ',"mcpTools":["iconstudio_capabilities","iconstudio_integration_status","iconstudio_paintfe_edit","iconstudio_shotcut_edit","iconstudio_play_video","iconstudio_list_assets","iconstudio_search_assets","iconstudio_scan_library","iconstudio_inspect_asset","iconstudio_export_catalog","iconstudio_selfcheck","iconstudio_image_info","iconstudio_convert_image","iconstudio_resize_image","iconstudio_crop_image","iconstudio_compile_ico","iconstudio_extract_ico","iconstudio_batch_convert","iconstudio_generate_icon_set","iconstudio_sd_status","iconstudio_generate_icon","iconstudio_chroma_key","iconstudio_classify"]' +
    ',"integrationEnv":["ZICONSTUDIO_PAINTFE_EXE","ZSNAP_PAINTFE_EXE","ZICONSTUDIO_SHOTCUT_EXE","ZSNAP_SHOTCUT_EXE","ZICONSTUDIO_MEDIASTUDIO_EXE","Z_MEDIASTUDIO_EXE","ZICONSTUDIO_SDSTUDIO_EXE","ZSDSTUDIO_EXE","ZICONSTUDIO_SD_API_URL","ZSDCPP_API_URL","Z_SD_API_URL","ZICONSTUDIO_SD_API_TOKEN","ZSDCPP_API_TOKEN","ZICONSTUDIO_SD_BACKEND","ZICONSTUDIO_AGENTHUB_URL","ZAGENTHUB_URL","ZICONSTUDIO_VISION_MODEL","ZAGENTHUB_VISION_MODEL","ZICONSTUDIO_AGENTHUB_TOKEN","ZAGENTHUB_TOKEN"]' +
    ',"platformBoundary":{"ui":"Windows/Linux Lazarus LCL","scan":"local filesystem readable by process","mcp":"stdio; client must spawn or bridge","externalEditors":"Path resolution and host-return contract follow Z-Snap dual-editor integration; Shotcut bridge needs LingoFuse runtime DLLs","aiGeneration":"Requires zSD Studio / zSDCPP-LF (stable-diffusion.cpp); generates icons with a pure-black background locally and chroma-keys them to alpha. No Doubao image model is used.","classification":"Fast path uses dependency-free Z.Learn.IconClassify (rules + nearest-prototype kNN) compiled for FPC/Delphi + Windows/Linux. Gray-zone/fine semantics optionally call local Z-AgentHub OpenAI-compatible vision endpoint; remote/cloud LLM is never called implicitly."}}';
end;

function IntegrationsJSONPublic: string;
begin
  Result := IntegrationsJSON;
end;

function PaintFEEditToolJSON(const Src, Dst, Format: string; Quality: Integer): string;
var
  OutPath: string;
  Res: TPaintFEReturnResult;
begin
  if Trim(Src) = '' then
    Exit('{"ok":false,"error":"source_required","errorCode":400}');
  if not FileExists(Src) then
    Exit('{"ok":false,"error":"source_not_found","errorCode":404,"source":"' +
      JsonEscape(Src) + '"}');
  if not CanPaintFEEdit(Src) then
    Exit('{"ok":false,"error":"unsupported_image_type","errorCode":400,"source":"' +
      JsonEscape(Src) + '"}');
  OutPath := Trim(Dst);
  if OutPath = '' then OutPath := BuildPaintFEOutputPath(Src)
  else
  begin
    OutPath := ExpandFileName(OutPath);
    if ExtractFileExt(OutPath) = '' then OutPath := OutPath + '.png';
  end;
  RunPaintFEEdit(Src, OutPath, Trim(Format), Quality, Res);
  Result := PaintFEResultJSON(Src, Res);
end;

function ShotcutEditToolJSON(const InputFile, OutputFile, ProjectFile: string): string;
var
  OutPath, ProjPath: string;
  Res: TShotcutEditResult;
begin
  if Trim(InputFile) = '' then
    Exit('{"ok":false,"error":"input_required","errorCode":400}');
  if not FileExists(InputFile) then
    Exit('{"ok":false,"error":"input_not_found","errorCode":404,"input":"' +
      JsonEscape(InputFile) + '"}');
  if not CanShotcutEdit(InputFile) then
    Exit('{"ok":false,"error":"not_video","errorCode":400,"input":"' +
      JsonEscape(InputFile) + '"}');
  OutPath := Trim(OutputFile);
  ProjPath := Trim(ProjectFile);
  if OutPath = '' then
  begin
    BuildShotcutOutputPaths(InputFile, OutPath, ProjPath);
    if ProjPath = '' then ProjPath := ChangeFileExt(OutPath, '.mlt');
  end
  else
  begin
    OutPath := ExpandFileName(OutPath);
    if ProjPath = '' then ProjPath := ChangeFileExt(OutPath, '.mlt')
    else ProjPath := ExpandFileName(ProjPath);
  end;
  RunShotcutEdit(InputFile, OutPath, ProjPath, Res);
  Result := ShotcutResultJSON(Res);
end;

function PlayVideoToolJSON(const VideoFile: string): string;
begin
  if Trim(VideoFile) = '' then
    Exit('{"ok":false,"error":"video_required","errorCode":400}');
  if not FileExists(VideoFile) then
    Exit('{"ok":false,"error":"video_not_found","errorCode":404,"file":"' +
      JsonEscape(VideoFile) + '"}');
  if not CanMediaStudioPlay(VideoFile) then
    Exit('{"ok":false,"error":"not_video","errorCode":400,"file":"' +
      JsonEscape(VideoFile) + '"}');
  Result := PlayVideoJSON(VideoFile);
end;

function BuildCollectionJSON(const Assets: TIconAssetArray; const Source: string): string;
var
  I, Emitted: Integer;
begin
  Emitted := 0;
  Result := '{"ok":true,"source":"' + JsonEscape(Source) + '"' +
    ',"version":"' + IconStudioVersion + '","total":' + IntToStr(Length(Assets)) +
    ',"count":0,"assets":['; 
  for I := 0 to High(Assets) do
  begin
    if Emitted > 0 then Result := Result + ',';
    Result := Result + AssetToJSON(Assets[I], True);
    Inc(Emitted);
  end;
  Result := Result + ']}';
  Result := StringReplace(Result, '"count":0', '"count":' + IntToStr(Emitted), []);
end;

function ListAssetsJSON(const Category, FormatName, Query: string): string;
var
  All, Picked: TIconAssetArray;
  I: Integer;
begin
  All := BuiltInCatalog;
  SetLength(Picked, 0);
  for I := 0 to High(All) do
    if MatchAsset(All[I], Category, FormatName, Query) then
    begin
      SetLength(Picked, Length(Picked) + 1);
      Picked[High(Picked)] := All[I];
    end;
  Result := BuildCollectionJSON(Picked, 'builtin');
end;

function SearchAssetsJSON(const Query: string; Limit: Integer): string;
var
  All, Picked: TIconAssetArray;
  I: Integer;
begin
  All := BuiltInCatalog;
  SetLength(Picked, 0);
  if Limit <= 0 then Limit := 50;
  for I := 0 to High(All) do
    if MatchAsset(All[I], '', '', Query) then
    begin
      if Length(Picked) >= Limit then Break;
      SetLength(Picked, Length(Picked) + 1);
      Picked[High(Picked)] := All[I];
    end;
  Result := BuildCollectionJSON(Picked, 'builtin-search');
end;

function ScanLibraryJSON(const Folder: string): string;
var
  Files: TStringList;
  FolderPath, Name, ParentCat, Fmt, Kind: string;
  I, Count, W, H, Total: Integer;
  Size: Int64;
  FS: TFileStream;
begin
  FolderPath := Trim(Folder);
  if (FolderPath = '') or not DirectoryExists(FolderPath) then
    Exit('{"ok":false,"error":"folder_not_found","errorCode":404,"folder":"' +
      JsonEscape(FolderPath) + '"}');
  Files := TStringList.Create;
  try
    ScanMediaFiles(FolderPath, Files, 2000);
    Total := Files.Count;
    Result := '{"ok":true,"source":"folder","folder":"' + JsonEscape(ExpandFileName(FolderPath)) +
      '","total":' + IntToStr(Total) + ',"count":0,"truncated":' + BoolJson(Total > 500) +
      ',"extensions":[".ico",".png",".jpg",".jpeg",".bmp",".gif",".tga",".tif",".tiff",".svg",".mp4",".m4v",".mkv",".mov",".avi",".webm",".wmv"],"assets":['; 
    Count := 0;
    for I := 0 to Files.Count - 1 do
    begin
      if Count >= 500 then Break;
      if Count > 0 then Result := Result + ',';
      Name := ChangeFileExt(ExtractFileName(Files[I]), '');
      ParentCat := ExtractFileName(ExcludeTrailingPathDelimiter(ExtractFileDir(Files[I])));
      if ParentCat = '' then ParentCat := 'root';
      Size := 0;
      try
        if FileExists(Files[I]) then
        begin
          FS := TFileStream.Create(Files[I], fmOpenRead or fmShareDenyNone);
          try
            Size := FS.Size;
          finally
            FS.Free;
          end;
        end;
      except
        Size := 0;
      end;
      Fmt := DetectImageFormat(Files[I]);
      if IsVideoMedia(Files[I]) then
      begin
        Fmt := UpperCase(StringReplace(ExtractFileExt(Files[I]), '.', '', []));
        if Fmt = 'M4V' then Fmt := 'M4V';
        Kind := 'video';
        W := 0; H := 0;
      end
      else
      begin
        if Fmt = 'SVG' then Kind := 'vector'
        else if Fmt = 'ICO' then Kind := 'icon'
        else Kind := 'image';
        W := 0; H := 0;
        TryReadImageSize(Files[I], W, H);
      end;
      Result := Result + '{"name":"' + JsonEscape(Name) +
        '","title":"' + JsonEscape(Name) + '","category":"' + JsonEscape(ParentCat) +
        '","format":"' + JsonEscape(Fmt) +
        '","kind":"' + Kind +
        '","width":' + IntToStr(W) + ',"height":' + IntToStr(H) +
        ',"size":"' + IntToStr(Size) + ' bytes"' +
        ',"bytes":' + IntToStr(Size) +
        ',"tags":[],"path":"' + JsonEscape(ExpandFileName(Files[I])) +
        '","description":"' + IfThenStr(Kind = 'video', 'local video asset for playback or Shotcut editing', 'external icon or image file') +
        '","usage":"' + IfThenStr(Kind = 'video', 'video playback (Z-MediaStudio) or editing (Z-Shotcut-LF)', 'local icon or image library asset') + '"}';
      Inc(Count);
    end;
    Result := Result + ']}';
    Result := StringReplace(Result, '"count":0', '"count":' + IntToStr(Count), []);
  finally
    Files.Free;
  end;
end;

function InspectAssetJSON(const Query: string): string;
var
  All: TIconAssetArray;
  I: Integer;
  Q, P: string;
  Size: Int64;
  Ext, Fmt: string;
  FS: TFileStream;
  Meta: TImageMeta;
begin
  Q := Trim(Query);
  if Q = '' then Exit('{"ok":false,"found":false,"error":"query_required","errorCode":400}');
  All := BuiltInCatalog;
  for I := 0 to High(All) do
    if (LowerCase(Q) = LowerCase(All[I].Name)) or
       (LowerCase(Q) = LowerCase(All[I].Path)) or
       (LowerCase(Q) = LowerCase(All[I].Name + '.' + All[I].Fmt)) then
      Exit('{"ok":true,"found":true,"source":"builtin","asset":' + AssetToJSON(All[I], True) + '}');
  P := Q;
  if not FileExists(P) then
    Exit('{"ok":true,"found":false,"error":"asset_not_found","errorCode":404,"query":"' +
      JsonEscape(Q) + '"}');
  FS := TFileStream.Create(P, fmOpenRead or fmShareDenyNone);
  try
    Size := FS.Size;
  finally
    FS.Free;
  end;
  Ext := StringReplace(ExtractFileExt(P), '.', '', []);
  Fmt := DetectImageFormat(P);
  Result := '{"ok":true,"found":true,"source":"file","asset":{"name":"' +
    JsonEscape(ChangeFileExt(ExtractFileName(P), '')) + '","title":"' +
    JsonEscape(ChangeFileExt(ExtractFileName(P), '')) + '","category":"external",' +
    '"format":"' + JsonEscape(Fmt) + '","size":"' + IntToStr(Size) + ' bytes' +
    '","tags":[],"path":"' + JsonEscape(P) + '","description":"external icon or image file",' +
    '"usage":"local icon or image library asset"';
  if IsVideoMedia(P) then
    Result := Result +
      ',"width":0,"height":0,"layers":0,"layerText":"","hasAlpha":false,' +
      '"kind":"video","playable":' + BoolJson(ResolveMediaStudioExe <> '') +
      ',"editableWithShotcut":' + BoolJson(ResolveShotcutExe <> '') + '}'
  else if ReadImageMeta(P, Meta) then
    Result := Result +
      ',"width":' + IntToStr(Meta.Width) + ',"height":' + IntToStr(Meta.Height) +
      ',"layers":' + IntToStr(Meta.Layers) + ',"layerText":"' + JsonEscape(Meta.LayerText) +
      '","hasAlpha":' + BoolJson(Meta.HasAlpha) + ',"kind":"' + JsonEscape(Meta.Kind) + '"}';
  Result := Result + '}';
end;

function ExportCatalogJSON(const OutputFile: string): string;
var
  All: TIconAssetArray;
  I: Integer;
  Body: string;
begin
  if Trim(OutputFile) = '' then
    Exit('{"ok":false,"error":"output_required","errorCode":400}');
  All := BuiltInCatalog;
  Body := '{"catalog":"Z-IconStudio built-in icon library",' +
    '"version":"' + IconStudioVersion + '","count":' + IntToStr(Length(All)) + ',"assets":['; 
  for I := 0 to High(All) do
  begin
    if I > 0 then Body := Body + ',';
    Body := Body + AssetToJSON(All[I], True);
  end;
  Body := Body + ']}';
  try
    if ExtractFileDir(ExpandFileName(Trim(OutputFile))) <> '' then
      ForceDirectories(ExtractFileDir(ExpandFileName(Trim(OutputFile))));
    with TStringList.Create do
    try
      Text := Body;
      SaveToFile(ExpandFileName(Trim(OutputFile)));
    finally
      Free;
    end;
    Result := '{"ok":true,"exported":' + IntToStr(Length(All)) + ',"path":"' +
      JsonEscape(ExpandFileName(Trim(OutputFile))) + '"}';
  except
    on E: Exception do
      Result := '{"ok":false,"error":"export_failed","errorCode":500,"message":"' +
        JsonEscape(E.Message) + '"}';
  end;
end;

function ClassifyToolJSON(const Path, Mode, OutFile: string; Deep: Boolean): string;
var
  P, OutPath: string;
  SL: TStringList;
begin
  P := Trim(Path);
  if P = '' then
    Exit('{"ok":false,"error":"path_required","errorCode":400,"hint":"pass a file or folder as path"}');
  if DirectoryExists(P) then
    Result := ClassifyFolderJSON(P, Mode, OutFile, Deep)
  else if FileExists(P) then
  begin
    Result := ClassifyImageFileJSON(P, Mode, Deep);
    if Trim(OutFile) <> '' then
    begin
      try
        OutPath := ExpandFileName(Trim(OutFile));
        ForceDirectories(ExtractFileDir(OutPath));
        SL := TStringList.Create;
        try
          SL.Text := Result;
          SL.SaveToFile(OutPath);
        finally
          SL.Free;
        end;
      except
        { optional output file failure must not hide the JSON result }
      end;
    end;
  end
  else
    Result := '{"ok":false,"error":"path_not_found","errorCode":404,"path":"' +
      JsonEscape(P) + '"}';
end;

function SelfcheckJSON: string;
var
  All, Nav, Arrows: TIconAssetArray;
  I: Integer;
  OkCount, OkSearch, OkInspect, OkImg, OkInteg, OkSD, OkKey, OkClassify, Ok: Boolean;
  IntJson, KeyJson, ClassJson: string;
begin
  All := BuiltInCatalog;
  OkCount := Length(All) = 20;
  OkSearch := False;
  SetLength(Arrows, 0);
  for I := 0 to High(All) do
    if Pos('arrow', LowerCase(All[I].Name)) > 0 then
    begin
      SetLength(Arrows, Length(Arrows) + 1);
      Arrows[High(Arrows)] := All[I];
    end;
  OkSearch := Length(Arrows) = 2;
  SetLength(Nav, 0);
  for I := 0 to High(All) do
    if All[I].Category = '导航' then
    begin
      SetLength(Nav, Length(Nav) + 1);
      Nav[High(Nav)] := All[I];
    end;
  OkInspect := Length(Nav) = 5;
  OkImg := Pos('"status":"PASS"', ImagingSelfcheckJSON) > 0;
  IntJson := IntegrationsJSON;
  OkInteg := (Pos('"integrations":{', IntJson) > 0) and
    (Pos('"paintfe":{"available":', IntJson) > 0) and
    (Pos('"shotcut":{"available":', IntJson) > 0) and
    (Pos('"mediastudio":{"available":', IntJson) > 0);
  OkSD := (Pos('"sdstudio":{"available":', IntJson) > 0) and
    (Pos('"reachable":', IntJson) > 0);
  KeyJson := ChromaKeySelfcheckJSON;
  OkKey := Pos('"ok":true', KeyJson) > 0;
  ClassJson := ClassifySelfcheckJSON;
  OkClassify := (Pos('"rulesSelfcheck":true', ClassJson) > 0) and
    (Pos('"featureCount":19', ClassJson) > 0);
  Ok := OkCount and OkSearch and OkInspect and OkImg and OkInteg and OkSD and
    OkKey and OkClassify;
  Result := '{"ok":' + BoolJson(Ok) + ',"check":"selfcheck","status":"' +
    IfThenStr(Ok, 'PASS', 'FAIL') + '","checks":[' +
    '{"name":"builtin_catalog_20","ok":' + BoolJson(OkCount) + '},' +
    '{"name":"search_arrow_returns_2","ok":' + BoolJson(OkSearch) + '},' +
    '{"name":"category_nav_returns_5","ok":' + BoolJson(OkInspect) + '},' +
    '{"name":"imaging_png_ico_pipeline","ok":' + BoolJson(OkImg) + '},' +
    '{"name":"integration_status_contract","ok":' + BoolJson(OkInteg) + '},' +
    '{"name":"sdstudio_integration_contract","ok":' + BoolJson(OkSD) + '},' +
    '{"name":"chroma_key_pipeline","ok":' + BoolJson(OkKey) + '},' +
    '{"name":"icon_classification_rules","ok":' + BoolJson(OkClassify) + '}]}';
end;

function JsonGetString(const Json, Key: string): string;
var
  P, I: Integer;
  K: string;
  C: Char;
begin
  Result := '';
  K := '"' + Key + '"';
  P := Pos(K, Json);
  if P = 0 then Exit;
  P := P + Length(K);
  while (P <= Length(Json)) and (Json[P] <> ':') do Inc(P);
  if P > Length(Json) then Exit;
  Inc(P);
  while (P <= Length(Json)) and ((Json[P] = ' ') or (Json[P] = #9) or
    (Json[P] = #10) or (Json[P] = #13)) do Inc(P);
  if P > Length(Json) then Exit;
  if Json[P] <> '"' then
  begin
    I := P;
    while (I <= Length(Json)) and not (Json[I] in [',','}',' ',']']) do Inc(I);
    Result := Copy(Json, P, I - P);
    Exit;
  end;
  Inc(P);
  while P <= Length(Json) do
  begin
    C := Json[P];
    if C = '\' then
    begin
      Inc(P);
      if P > Length(Json) then Break;
      case Json[P] of
        'n': Result := Result + #10;
        'r': Result := Result + #13;
        't': Result := Result + #9;
      else
        Result := Result + Json[P];
      end;
    end
    else if C = '"' then
      Break
    else
      Result := Result + C;
    Inc(P);
  end;
end;

function JsonGetInt(const Json, Key: string; DefaultValue: Integer): Integer;
var
  S: string;
begin
  S := JsonGetString(Json, Key);
  if (S = '') or not TryStrToInt(S, Result) then Result := DefaultValue;
end;

end.
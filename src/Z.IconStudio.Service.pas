{ Z-IconStudio service layer: catalog query, folder scanning and JSON output }
unit Z.IconStudio.Service;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses SysUtils, Classes, Z.IconStudio.Types;

function CapabilitiesJSON: string;
function ListAssetsJSON(const Category, FormatName, Query: string): string;
function SearchAssetsJSON(const Query: string; Limit: Integer): string;
function ScanLibraryJSON(const Folder: string): string;
function InspectAssetJSON(const Query: string): string;
function ExportCatalogJSON(const OutputFile: string): string;
function SelfcheckJSON: string;
function JsonGetString(const Json, Key: string): string;
function JsonGetInt(const Json, Key: string; DefaultValue: Integer): Integer;

implementation

const
  ScanExtensions: array[0..2] of string = ('.ico', '.png', '.svg');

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
    ',"formats":["SVG","PNG","ICO"]' +
    ',"scanExtensions":[".ico",".png",".svg"]' +
    ',"builtinCount":20' +
    ',"features":["catalog browsing","category filter","format filter","keyword search","favorites","path copy","multi-size preview","folder scan","catalog export","theme option"]' +
    ',"cliCommands":["capabilities","list","search","scan","inspect","export","selfcheck"]' +
    ',"mcpTools":["iconstudio_capabilities","iconstudio_list_assets","iconstudio_search_assets","iconstudio_scan_library","iconstudio_inspect_asset","iconstudio_export_catalog","iconstudio_selfcheck"]' +
    ',"platformBoundary":{"ui":"Windows/Linux Lazarus LCL","scan":"local filesystem readable by process","mcp":"stdio; client must spawn or bridge"}}';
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

procedure ScanFolder(const Folder: string; List: TStrings; Depth: Integer);
var
  SR: TSearchRec;
  Full, Ext, NameOnly: string;
  I: Integer;
  Excluded: Boolean;
begin
  if Depth > 8 then Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Folder) + '*', faAnyFile, SR) <> 0 then Exit;
  try
    repeat
      if (SR.Name = '.') or (SR.Name = '..') then Continue;
      if (SR.Attr and faDirectory) <> 0 then
      begin
        Excluded := (SR.Name = '.git') or (SR.Name = 'node_modules') or
          (SR.Name = '__pycache__') or (SR.Name = '.svn');
        if not Excluded then
          ScanFolder(IncludeTrailingPathDelimiter(Folder) + SR.Name, List, Depth + 1);
        Continue;
      end;
      Ext := LowerCase(ExtractFileExt(SR.Name));
      for I := Low(ScanExtensions) to High(ScanExtensions) do
        if Ext = ScanExtensions[I] then
        begin
          Full := IncludeTrailingPathDelimiter(Folder) + SR.Name;
          List.Add(Full);
          Break;
        end;
    until FindNext(SR) <> 0;
  finally
    FindClose(SR);
  end;
  NameOnly := '';
end;

function ScanLibraryJSON(const Folder: string): string;
var
  Files: TStringList;
  FS: TFileStream;
  FolderPath, Ext, Name, ParentCat: string;
  I, Count: Integer;
  Size: Int64;
begin
  FolderPath := Trim(Folder);
  if (FolderPath = '') or not DirectoryExists(FolderPath) then
    Exit('{"ok":false,"error":"folder_not_found","errorCode":404,"folder":"' +
      JsonEscape(FolderPath) + '"}');
  Files := TStringList.Create;
  try
    ScanFolder(FolderPath, Files, 0);
    Result := '{"ok":true,"source":"folder","folder":"' + JsonEscape(FolderPath) +
      '","count":0,"truncated":' + BoolJson(Files.Count > 500) +
      ',"extensions":[".ico",".png",".svg"],"assets":[';
    Count := 0;
    for I := 0 to Files.Count - 1 do
    begin
      if Count >= 500 then Break;
      if Count > 0 then Result := Result + ',';
      Ext := LowerCase(ExtractFileExt(Files[I]));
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
      Result := Result + '{"name":"' + JsonEscape(Name) +
        '","title":"' + JsonEscape(Name) + '","category":"' + JsonEscape(ParentCat) +
        '","format":"' + JsonEscape(UpperCase(Copy(Ext, 2, Length(Ext) - 1))) +
        '","size":"' + IntToStr(Size) + ' bytes' +
        '","tags":[],"path":"' + JsonEscape(Files[I]) +
        '","description":"external icon file","usage":"local icon library asset"}';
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
  Ext: string;
  FS: TFileStream;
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
  Ext := UpperCase(StringReplace(ExtractFileExt(P), '.', '', []));
  Result := '{"ok":true,"found":true,"source":"file","asset":{"name":"' +
    JsonEscape(ChangeFileExt(ExtractFileName(P), '')) + '","title":"' +
    JsonEscape(ChangeFileExt(ExtractFileName(P), '')) + '","category":"external",' +
    '"format":"' + JsonEscape(Ext) + '","size":"' + IntToStr(Size) + ' bytes' +
    '","tags":[],"path":"' + JsonEscape(P) + '","description":"external icon file",' +
    '"usage":"local icon library asset"}}';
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

function IfThenStr(B: Boolean; const A, Z: string): string;
begin
  if B then Result := A else Result := Z;
end;

function SelfcheckJSON: string;
var
  All, Nav, Arrows: TIconAssetArray;
  I: Integer;
  OkCount, OkSearch, OkInspect, Ok: Boolean;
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
  Ok := OkCount and OkSearch and OkInspect;
  Result := '{"ok":' + BoolJson(Ok) + ',"check":"selfcheck","status":"' +
    IfThenStr(Ok, 'PASS', 'FAIL') + '","checks":[' +
    '{"name":"builtin_catalog_20","ok":' + BoolJson(OkCount) + '},' +
    '{"name":"search_arrow_returns_2","ok":' + BoolJson(OkSearch) + '},' +
    '{"name":"category_nav_returns_5","ok":' + BoolJson(OkInspect) + '}]}';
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
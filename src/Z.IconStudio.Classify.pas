{ Z-IconStudio classification service layer.
  Wraps the portable Z.Learn.IconClassify core (fast explainable algorithm),
  adds per-file cache and optional local Z-AgentHub vision LLM refinement
  for gray-zone / fine-grained semantic tags. Shared by GUI, CLI and MCP. }
unit Z.IconStudio.Classify;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Math, fpjson, jsonparser, fphttpclient, base64,
  Z.IconStudio.Types, Z.IconStudio.Imaging, Z.Learn.IconClassify;

type
  TIconClassRecord = record
    Path: string;
    Role: string;
    Style: string;
    Theme: string;
    Subject: string;
    Tags: string;
    Source: string;
    Reason: string;
    DominantHex: string;
    Confidence: Double;
    NeedLLM: Boolean;
    HasLLM: Boolean;
    HasAlpha: Boolean;
    FileSize: Int64;
    FileMTime: Int64;
    UpdatedAt: string;
  end;

function ResolveAgentHubUrl: string;
function ResolveVisionModel: string;
function ResolveAgentHubToken: string;
function RoleDisplayName(const Role: string): string;
function StyleDisplayName(const Style: string): string;
function RoleShortLabel(const Role: string): string;
function ClassRecordSummary(const Rec: TIconClassRecord): string;
function ClassRecordJSON(const Rec: TIconClassRecord; IncludeFeatures: Boolean = False): string;
function ClassifyCachePath: string;
procedure FlushClassifyCache;
procedure ClearClassifyCache;
function ClassifyImageFile(const Path: string; UseCache: Boolean = True): TIconClassRecord;
function LoadCachedClass(const Path: string; out Rec: TIconClassRecord): Boolean;
function AiRefineRecord(const Path: string; const Alg: TIconClassRecord;
  out Rec: TIconClassRecord; out Err: string; TimeoutMs: Integer = 20000): Boolean;
function AgentHubVisionStatusJSON(TimeoutMs: Integer = 1500): string;
function ClassifyImageFileJSON(const Path, Mode: string; Deep: Boolean): string;
function ClassifyFolderJSON(const Folder, Mode, OutFile: string; Deep: Boolean): string;
function ClassifySelfcheckJSON: string;

implementation

const
  HttpUA = 'ziconstudio-classify/1.0';

var
  FCache: TJSONObject = nil;
  FCacheLoaded: Boolean = False;
  FCacheDirty: Boolean = False;

{ ---------- small helpers ---------- }

function Base64OfBytes(const Data: TBytes): string;
var
  S: string;
begin
  Result := '';
  if Length(Data) = 0 then Exit;
  SetLength(S, Length(Data));
  Move(Data[0], S[1], Length(Data));
  Result := EncodeStringBase64(S);
end;

function NowISO: string;
var
  DT: TDateTime;
begin
  DT := Now;
  Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', DT);
end;

function IfThenS(B: Boolean; const A, Z: string): string;
begin
  if B then Result := A else Result := Z;
end;

function ClampB(V: Integer): Byte;
begin
  if V < 0 then Result := 0
  else if V > 255 then Result := 255
  else Result := Byte(V);
end;

function NumStr(V: Double): string;
var
  FS: TFormatSettings;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  Result := FloatToStrF(V, ffFixed, 8, 3, FS);
end;

function RoleDisplayName(const Role: string): string;
begin
  if Role = ZicRoleUiGlyph then Result := '线稿图标'
  else if Role = ZicRoleColorTile then Result := '彩色图标'
  else if Role = ZicRoleBanner then Result := '横幅/宽图'
  else if Role = ZicRolePhoto then Result := '照片/浅色图'
  else if Role = 'other' then Result := '其他图像'
  else Result := '待定';
end;

function RoleShortLabel(const Role: string): string;
begin
  if Role = ZicRoleUiGlyph then Result := '线稿'
  else if Role = ZicRoleColorTile then Result := '实底'
  else if Role = ZicRoleBanner then Result := '横幅'
  else if Role = ZicRolePhoto then Result := '照片'
  else if Role = 'other' then Result := '其他'
  else Result := '待定';
end;

function StyleDisplayName(const Style: string): string;
begin
  if Style = ZicStyleLineArt then Result := '单色线稿'
  else if Style = ZicStyleGlyphMulticolor then Result := '多彩小图标'
  else if Style = ZicStyleFlatColor then Result := '扁平实底'
  else if Style = ZicStyleGradientOrRich then Result := '渐变/立体/质感'
  else if Style = ZicStylePhotoBanner then Result := '照片/渐变横幅'
  else if Style = ZicStyleFlatBanner then Result := '扁平横幅'
  else if Style = ZicStyleLightPhoto then Result := '浅色照片/白底图'
  else if Style = ZicStyleDarkPhoto then Result := '深色照片/暗底图'
  else if Style = 'flat_color' then Result := '扁平实底'
  else if Style = 'pixel_art' then Result := '像素风'
  else if Style = 'glass' then Result := '玻璃质感'
  else if Style = 'neon' then Result := '霓虹光效'
  else if Style = '3d' then Result := '3D 立体'
  else if (Style = '') or (Style = ZicStyleUnknown) then Result := '未知风格'
  else Result := Style;
end;

function ClassRecordSummary(const Rec: TIconClassRecord): string;
var
  Src: string;
begin
  if Rec.HasLLM then Src := 'AI 精分'
  else if Rec.Source <> '' then Src := '算法'
  else Src := '未分类';
  Result := Format('%s / %s · %d%% · %s%s',
    [RoleDisplayName(Rec.Role), StyleDisplayName(Rec.Style),
     Round(Rec.Confidence * 100), Src,
     IfThenS(Rec.NeedLLM and (not Rec.HasLLM), ' · 灰区待精分', '')]);
  if Rec.Subject <> '' then Result := Rec.Subject + ' · ' + Result;
  if Rec.Tags <> '' then Result := Result + ' · ' + Rec.Tags;
end;

function ClassRecordJSON(const Rec: TIconClassRecord; IncludeFeatures: Boolean): string;
begin
  Result := '{"path":"' + JsonEscape(Rec.Path) + '"' +
    ',"role":"' + JsonEscape(Rec.Role) + '"' +
    ',"roleLabel":"' + JsonEscape(RoleDisplayName(Rec.Role)) + '"' +
    ',"style":"' + JsonEscape(Rec.Style) + '"' +
    ',"styleLabel":"' + JsonEscape(StyleDisplayName(Rec.Style)) + '"' +
    ',"theme":"' + JsonEscape(Rec.Theme) + '"' +
    ',"subject":"' + JsonEscape(Rec.Subject) + '"' +
    ',"tags":"' + JsonEscape(Rec.Tags) + '"' +
    ',"source":"' + JsonEscape(Rec.Source) + '"' +
    ',"reason":"' + JsonEscape(Rec.Reason) + '"' +
    ',"dominantColor":"' + JsonEscape(Rec.DominantHex) + '"' +
    ',"confidence":' + NumStr(Rec.Confidence) + 
    ',"needLLM":' + BoolJson(Rec.NeedLLM) +
    ',"hasLLM":' + BoolJson(Rec.HasLLM) +
    ',"hasAlpha":' + BoolJson(Rec.HasAlpha) +
    ',"fileSize":' + IntToStr(Rec.FileSize) +
    ',"updatedAt":"' + JsonEscape(Rec.UpdatedAt) + '"}';
end;

{ ---------- cache ---------- }

function ClassifyCachePath: string;
var
  Base, Dir: string;
begin
  {$IFDEF MSWINDOWS}
  Base := Trim(GetEnvironmentVariable('LOCALAPPDATA'));
  if Base = '' then Base := GetAppConfigDir(False);
  Dir := IncludeTrailingPathDelimiter(Base) + 'Z-IconStudio';
  {$ELSE}
  Base := GetEnvironmentVariable('XDG_CONFIG_HOME');
  if Base = '' then Base := IncludeTrailingPathDelimiter(GetHomeDir) + '.config';
  Dir := IncludeTrailingPathDelimiter(Base) + 'z-iconstudio';
  {$ENDIF}
  Dir := IncludeTrailingPathDelimiter(Dir) + 'classify';
  Result := IncludeTrailingPathDelimiter(Dir) + 'classify-cache.json';
end;

procedure EnsureCacheLoaded;
var
  SL: TStringList;
  Data: TJSONData;
  P: string;
begin
  if FCacheLoaded then Exit;
  FCacheLoaded := True;
  FCache := TJSONObject.Create;
  P := ClassifyCachePath;
  if not FileExists(P) then Exit;
  SL := TStringList.Create;
  try
    try
      SL.LoadFromFile(P);
      Data := GetJSON(SL.Text);
      if (Data <> nil) and (Data.JSONType = jtObject) then
      begin
        FCache.Free;
        FCache := TJSONObject(Data);
      end
      else
        Data.Free;
    except
      { corrupt cache: start clean, never break classification }
    end;
  finally
    SL.Free;
  end;
end;

procedure FlushClassifyCache;
var
  Dir: string;
  SL: TStringList;
begin
  if (not FCacheDirty) or (FCache = nil) then Exit;
  Dir := ExtractFileDir(ClassifyCachePath);
  if Dir <> '' then ForceDirectories(Dir);
  SL := TStringList.Create;
  try
    SL.Text := FCache.AsJSON;
    SL.SaveToFile(ClassifyCachePath);
    FCacheDirty := False;
  finally
    SL.Free;
  end;
end;

procedure ClearClassifyCache;
var
  P: string;
begin
  P := ClassifyCachePath;
  if FCache <> nil then
  begin
    FCache.Free;
    FCache := TJSONObject.Create;
    FCacheLoaded := True;
    FCacheDirty := True;
  end;
  if FileExists(P) then DeleteFile(P);
end;

function CacheEntryToRecord(Obj: TJSONObject; out Rec: TIconClassRecord): Boolean;
var
  D: TJSONData;
begin
  Result := False;
  Rec := Default(TIconClassRecord);
  if Obj = nil then Exit;
  Rec.Path := Obj.Get('path', '');
  Rec.Role := Obj.Get('role', '');
  Rec.Style := Obj.Get('style', '');
  Rec.Theme := Obj.Get('theme', '');
  Rec.Subject := Obj.Get('subject', '');
  Rec.Tags := Obj.Get('tags', '');
  Rec.Source := Obj.Get('source', '');
  Rec.Reason := Obj.Get('reason', '');
  Rec.DominantHex := Obj.Get('dominantColor', '');
  Rec.Confidence := Obj.Get('confidence', 0.0);
  Rec.NeedLLM := Obj.Get('needLLM', False);
  Rec.HasLLM := Obj.Get('hasLLM', False);
  Rec.HasAlpha := Obj.Get('hasAlpha', False);
  Rec.FileSize := Obj.Get('fileSize', Int64(0));
  Rec.FileMTime := Obj.Get('fileMTime', Int64(0));
  Rec.UpdatedAt := Obj.Get('updatedAt', '');
  D := Obj.Find('mtime');
  if D <> nil then Rec.FileMTime := D.AsInt64;
  Result := Rec.Role <> '';
end;

function RecordToCacheObj(const Rec: TIconClassRecord): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('path', Rec.Path);
  Result.Add('role', Rec.Role);
  Result.Add('style', Rec.Style);
  Result.Add('theme', Rec.Theme);
  Result.Add('subject', Rec.Subject);
  Result.Add('tags', Rec.Tags);
  Result.Add('source', Rec.Source);
  Result.Add('reason', Rec.Reason);
  Result.Add('dominantColor', Rec.DominantHex);
  Result.Add('confidence', Rec.Confidence);
  Result.Add('needLLM', Rec.NeedLLM);
  Result.Add('hasLLM', Rec.HasLLM);
  Result.Add('hasAlpha', Rec.HasAlpha);
  Result.Add('fileSize', Rec.FileSize);
  Result.Add('fileMTime', Rec.FileMTime);
  Result.Add('updatedAt', Rec.UpdatedAt);
end;

function CacheLookup(const Path: string; Size, MTime: Int64;
  out Rec: TIconClassRecord): Boolean;
var
  D: TJSONData;
  Key: string;
begin
  Result := False;
  EnsureCacheLoaded;
  Key := ExpandFileName(Path);
  D := FCache.Find(Key);
  if (D = nil) or (D.JSONType <> jtObject) then Exit;
  if not CacheEntryToRecord(TJSONObject(D), Rec) then Exit;
  if (Rec.FileSize <> Size) or (Rec.FileMTime <> MTime) then Exit;
  Rec.Path := Key;
  Result := True;
end;

procedure CacheStore(const Rec: TIconClassRecord);
var
  Key: string;
  Old: TJSONData;
  Obj: TJSONObject;
begin
  EnsureCacheLoaded;
  Key := ExpandFileName(Rec.Path);
  Old := FCache.Extract(Key);
  if Old <> nil then Old.Free;
  Obj := RecordToCacheObj(Rec);
  FCache.Add(Key, Obj);
  FCacheDirty := True;
end;

function GetFileFingerprint(const Path: string; out Size, MTime: Int64): Boolean;
var
  FS: TFileStream;
  Age: LongInt;
begin
  Result := False;
  Size := 0;
  MTime := 0;
  if not FileExists(Path) then Exit;
  try
    FS := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
    try
      Size := FS.Size;
    finally
      FS.Free;
    end;
    Age := FileAge(Path);
    if Age > 0 then MTime := Age;
    Result := True;
  except
    Result := False;
  end;
end;

{ ---------- algorithm classification ---------- }

function DetectImageExt(const Path: string): Boolean;
var
  E: string;
begin
  E := LowerCase(ExtractFileExt(Path));
  Result := (E = '.ico') or (E = '.png') or (E = '.jpg') or (E = '.jpeg') or
    (E = '.bmp') or (E = '.gif') or (E = '.tga') or (E = '.tif') or (E = '.tiff');
end;

function LoadCachedClass(const Path: string; out Rec: TIconClassRecord): Boolean;
var
  Size, MTime: Int64;
begin
  Rec := Default(TIconClassRecord);
  Result := False;
  if not GetFileFingerprint(Path, Size, MTime) then Exit;
  Result := CacheLookup(Path, Size, MTime, Rec);
end;

function ClassifyImageFile(const Path: string; UseCache: Boolean): TIconClassRecord;
var
  Full, Err: string;
  Img, Canvas: TRgbaImage;
  F: TZicFeatures;
  ZRes: TZicResult;
  Size, MTime: Int64;
  Key: string;
  CachedRec: TIconClassRecord;
begin
  Result := Default(TIconClassRecord);
  Full := ExpandFileName(Path);
  Result.Path := Full;
  if not FileExists(Full) then
  begin
    Result.Role := ZicRolePending;
    Result.Style := ZicStyleUnknown;
    Result.Source := 'error';
    Result.Reason := 'file_not_found';
    Exit;
  end;
  GetFileFingerprint(Full, Size, MTime);
  Result.FileSize := Size;
  Result.FileMTime := MTime;
  if UseCache then
  begin
    Key := Full;
    if CacheLookup(Key, Size, MTime, CachedRec) then
    begin
      CachedRec.Path := Full;
      Result := CachedRec;
      Exit;
    end;
  end;
  if (not DetectImageExt(Full)) or (DetectImageFormat(Full) = 'SVG') then
  begin
    Result.Role := 'other';
    Result.Style := ZicStyleUnknown;
    Result.Source := 'unsupported';
    Result.Reason := 'not_a_raster_image';
    Exit;
  end;
  if not LoadImageFile(Full, Img, Err) then
  begin
    Result.Role := ZicRolePending;
    Result.Style := ZicStyleUnknown;
    Result.Source := 'error';
    Result.Reason := Err;
    Exit;
  end;
  Canvas := FitSquareImage(Img, ZicCanvasSize, 'fit');
  F := ZicExtractFeatures(Canvas.Width, Canvas.Height, @Canvas.Data[0],
    Img.Width, Img.Height);
  { FitSquareImage letterboxes opaque images with transparent padding; that
    padding must not be mistaken for real source transparency. }
  if not HasAlphaChannel(Img) then
  begin
    F.TransparentRatio := 0.0;
    F.SemiRatio := 0.0;
  end;
  ZRes := ZicClassifyFeatures(F, Img.Width, Img.Height);
  Result.Role := ZRes.Role;
  Result.Style := ZRes.Style;
  Result.Theme := ZRes.Theme;
  Result.Subject := '';
  Result.Tags := '';
  Result.Source := ZRes.Source;
  Result.Reason := ZRes.Reason;
  Result.DominantHex := ZRes.DominantHex;
  Result.Confidence := ZRes.Confidence;
  Result.NeedLLM := ZRes.NeedLLM;
  Result.HasLLM := False;
  Result.HasAlpha := ZRes.HasAlpha or HasAlphaChannel(Img);
  Result.UpdatedAt := NowISO;
  CacheStore(Result);
end;

{ ---------- LLM refinement via local Z-AgentHub vision model ---------- }

function ResolveAgentHubUrl: string;
var
  U: string;
begin
  U := Trim(GetEnvironmentVariable('ZICONSTUDIO_AGENTHUB_URL'));
  if U = '' then U := Trim(GetEnvironmentVariable('ZAGENTHUB_URL'));
  if U = '' then U := 'http://127.0.0.1:19100';
  if (Pos('http://', LowerCase(U)) <> 1) and (Pos('https://', LowerCase(U)) <> 1) then
    U := 'http://' + U;
  while (Length(U) > 1) and (U[Length(U)] = '/') do Delete(U, Length(U), 1);
  Result := U;
end;

function ResolveVisionModel: string;
begin
  Result := Trim(GetEnvironmentVariable('ZICONSTUDIO_VISION_MODEL'));
  if Result = '' then Result := Trim(GetEnvironmentVariable('ZAGENTHUB_VISION_MODEL'));
  if Result = '' then Result := 'local/qwen3-vl-4b-instruct';
end;

function ResolveAgentHubToken: string;
begin
  Result := Trim(GetEnvironmentVariable('ZICONSTUDIO_AGENTHUB_TOKEN'));
  if Result = '' then Result := Trim(GetEnvironmentVariable('ZAGENTHUB_TOKEN'));
end;

function JsonFloat(Obj: TJSONObject; const Key: string; Def: Double): Double;
var
  D: TJSONData;
begin
  Result := Def;
  D := Obj.Find(Key);
  if D = nil then Exit;
  try
    Result := D.AsFloat;
  except
    Result := Def;
  end;
end;

function JsonStr(Obj: TJSONObject; const Key, Def: string): string;
var
  D: TJSONData;
begin
  Result := Def;
  D := Obj.Find(Key);
  if D = nil then Exit;
  try
    Result := D.AsString;
  except
    Result := Def;
  end;
end;

function ExtractJsonObject(const S: string): string;
var
  I, StartPos, Depth, Len: Integer;
  InStr, Esc: Boolean;
  C: Char;
begin
  Result := '';
  StartPos := Pos('{', S);
  if StartPos <= 0 then Exit;
  Depth := 0;
  InStr := False;
  Esc := False;
  Len := Length(S);
  for I := StartPos to Len do
  begin
    C := S[I];
    if InStr then
    begin
      if Esc then Esc := False
      else if C = '\' then Esc := True
      else if C = '"' then InStr := False;
    end
    else
    begin
      if C = '"' then InStr := True
      else if C = '{' then Inc(Depth)
      else if C = '}' then
      begin
        Dec(Depth);
        if Depth = 0 then
        begin
          Result := Copy(S, StartPos, I - StartPos + 1);
          Exit;
        end;
      end;
    end;
  end;
end;

function NormalizeRole(const S, Fallback: string): string;
var
  L: string;
begin
  L := LowerCase(Trim(S));
  if (L = 'ui_glyph') or (L = 'icon') or (L = 'glyph') or (L = 'line_icon') then Exit(ZicRoleUiGlyph);
  if (L = 'color_tile') or (L = 'app_icon') or (L = 'tile') then Exit(ZicRoleColorTile);
  if (L = 'banner') or (L = 'banner_photo') or (L = 'wide') then Exit(ZicRoleBanner);
  if (L = 'photo') or (L = 'photo_or_image') then Exit(ZicRolePhoto);
  if L = 'other' then Exit('other');
  if Fallback <> '' then Result := Fallback else Result := ZicRolePending;
end;

function NormalizeStyle(const S, Fallback: string): string;
var
  L: string;
begin
  L := LowerCase(Trim(S));
  if L = '' then Exit(Fallback);
  if Pos('line', L) >= 0 then Exit(ZicStyleLineArt);
  if Pos('pixel', L) >= 0 then Exit('pixel_art');
  if Pos('glass', L) >= 0 then Exit('glass');
  if Pos('neon', L) >= 0 then Exit('neon');
  if (Pos('3d', L) >= 0) or (Pos('拟物', L) >= 0) then Exit('3d');
  if (Pos('gradient', L) >= 0) or (Pos('rich', L) >= 0) then Exit(ZicStyleGradientOrRich);
  if (Pos('flat', L) >= 0) or (Pos('扁平', L) >= 0) then
  begin
    if Fallback = ZicStyleFlatBanner then Exit(ZicStyleFlatBanner);
    Exit(ZicStyleFlatColor);
  end;
  if (Pos('photo', L) >= 0) or (Pos('照片', L) >= 0) then Exit(ZicStylePhotoBanner);
  if L <> '' then Result := L else Result := Fallback;
end;

function FlattenForVision(const Img: TRgbaImage; Size: Integer): TRgbaImage;
var
  Canvas: TRgbaImage;
  I, P: Integer;
  A, Inv: Double;
begin
  Canvas := FitSquareImage(Img, Size, 'fit');
  Result := MakeRgbaImage(Canvas.Width, Canvas.Height);
  for I := 0 to Canvas.Width * Canvas.Height - 1 do
  begin
    P := I * 4;
    A := Canvas.Data[P + 3] / 255.0;
    Inv := 1.0 - A;
    { neutral gray background keeps light and dark line art visible }
    Result.Data[P] := ClampB(Round(Canvas.Data[P] * A + 216.0 * Inv));
    Result.Data[P + 1] := ClampB(Round(Canvas.Data[P + 1] * A + 220.0 * Inv));
    Result.Data[P + 2] := ClampB(Round(Canvas.Data[P + 2] * A + 226.0 * Inv));
    Result.Data[P + 3] := 255;
  end;
end;

function PostAgentHub(Url, Token, Body: string; TimeoutMs: Integer;
  out Status: Integer; out Resp, Err: string): Boolean;
var
  Client: TFPHTTPClient;
  MS: TMemoryStream;
begin
  Result := False;
  Status := 0;
  Resp := '';
  Err := '';
  Client := TFPHTTPClient.Create(nil);
  MS := TMemoryStream.Create;
  try
    try
      Client.ConnectTimeout := Min(3000, Max(600, TimeoutMs));
      Client.IOTimeout := Max(1000, TimeoutMs);
      Client.AddHeader('Accept', 'application/json');
      Client.AddHeader('User-Agent', HttpUA);
      if Token <> '' then
      begin
        Client.AddHeader('Authorization', 'Bearer ' + Token);
        Client.AddHeader('X-API-Key', Token);
      end;
      Client.AddHeader('Content-Type', 'application/json');
      if Length(Body) > 0 then MS.WriteBuffer(Body[1], Length(Body));
      MS.Position := 0;
      Client.RequestBody := MS;
      Resp := Client.Post(Url);
      Status := Client.ResponseStatusCode;
      Result := True;
    except
      on E: Exception do
      begin
        Err := E.ClassName + ': ' + E.Message;
        try Status := Client.ResponseStatusCode; except Status := 0; end;
      end;
    end;
  finally
    MS.Free;
    Client.Free;
  end;
end;

function BuildVisionPrompt(const Alg: TIconClassRecord): string;
begin
  Result :=
    '你是图标与小型图片分类器。请只输出一个 JSON 对象，不要 markdown、不要解释。' + LineEnding +
    '字段：role（只能取 ui_glyph/color_tile/banner/photo/other）、style（line_art/flat_color/gradient_or_rich/glyph_multicolor/photo_banner/pixel_art/glass/neon/3d/unknown）、subject（简短中文主体，如 房屋、齿轮、盾牌；抽象渐变/背景写 渐变背景）、tags（2-4 个中文标签字符串数组）、confidence（0 到 1）、reason（30 字以内中文）。' + LineEnding +
    'role 含义：ui_glyph=透明背景的界面线稿/小图标；color_tile=方形彩色应用图标；banner=宽幅横幅/宣传图/抽象渐变背景图；photo=照片或浅色图；other=其他。' + LineEnding +
    '算法初判：role=' + Alg.Role + '，style=' + Alg.Style +
    '。算法已按几何比例判定宽幅横幅时，role 保持 banner；你的主要任务是细化 style、subject、tags。' + LineEnding +
    '示例：{"role":"ui_glyph","style":"line_art","subject":"设置齿轮","tags":["线稿","设置","导航"],"confidence":0.93,"reason":"透明背景单色齿轮"}';
end;

function ParseAiResult(Text: string; const Alg: TIconClassRecord; out Rec: TIconClassRecord; out Err: string): Boolean;
var
  JsonText, TagsText, RoleS, StyleS, SubjectS, ReasonS: string;
  Data: TJSONData;
  Obj: TJSONObject;
  D: TJSONData;
  I: Integer;
  Conf: Double;
begin
  Result := False;
  Err := '';
  Rec := Alg;
  JsonText := ExtractJsonObject(Text);
  if JsonText = '' then
  begin
    Err := 'llm_invalid_json';
    Exit;
  end;
  Data := nil;
  try
    Data := GetJSON(JsonText);
    if (Data = nil) or (Data.JSONType <> jtObject) then
    begin
      Err := 'llm_json_not_object';
      Exit;
    end;
    Obj := TJSONObject(Data);
    RoleS := JsonStr(Obj, 'role', Alg.Role);
    StyleS := JsonStr(Obj, 'style', Alg.Style);
    SubjectS := Trim(JsonStr(Obj, 'subject', ''));
    ReasonS := Trim(JsonStr(Obj, 'reason', ''));
    Conf := JsonFloat(Obj, 'confidence', Alg.Confidence);
    if Conf > 1.0 then Conf := Conf / 100.0;
    if Conf < 0.0 then Conf := 0.0;
    if Conf > 1.0 then Conf := 1.0;
    TagsText := '';
    D := Obj.Find('tags');
    if (D <> nil) and (D.JSONType = jtArray) then
    begin
      for I := 0 to TJSONArray(D).Count - 1 do
      begin
        if TagsText <> '' then TagsText := TagsText + ',';
        TagsText := TagsText + Trim(TJSONArray(D).Strings[I]);
      end;
    end
    else if D <> nil then
      TagsText := Trim(D.AsString);

    Rec.Role := NormalizeRole(RoleS, Alg.Role);
    Rec.Style := NormalizeStyle(StyleS, Alg.Style);
    { Technical role from geometry is authoritative for wide banners. }
    if (Alg.Role = ZicRoleBanner) and (Alg.Role <> '') then
    begin
      Rec.Role := ZicRoleBanner;
      if (Rec.Style = ZicStyleLineArt) or (Rec.Style = ZicStyleFlatColor) or
        (Rec.Style = ZicStyleGlyphMulticolor) then
        Rec.Style := ZicStylePhotoBanner;
    end;
    Rec.Subject := SubjectS;
    Rec.Tags := TagsText;
    Rec.Reason := ReasonS;
    Rec.Confidence := Conf;
    Rec.Source := 'llm-qwen3vl';
    Rec.HasLLM := True;
    Rec.NeedLLM := False;
    Rec.UpdatedAt := NowISO;
    Result := True;
  except
    on E: Exception do
    begin
      Err := 'llm_parse_error: ' + E.Message;
      Result := False;
    end;
  end;
  Data.Free;
end;

function AiRefineRecord(const Path: string; const Alg: TIconClassRecord;
  out Rec: TIconClassRecord; out Err: string; TimeoutMs: Integer): Boolean;
var
  Img, Flat: TRgbaImage;
  Png: TBytes;
  DataUrl, Prompt, Body, Url, Token, Resp, Msg, Err2: string;
  Status, I: Integer;
  Obj, MsgObj, TextPart, ImagePart, UrlObj, UserMsg: TJSONObject;
  Messages, Content: TJSONArray;
  RData: TJSONData;
  RObj, ChoiceObj: TJSONObject;
  ChoiceArr, MsgContent: TJSONArray;
  ContentText: string;
begin
  Result := False;
  Err := '';
  Rec := Alg;
  if not FileExists(Path) then
  begin
    Err := 'file_not_found';
    Exit;
  end;
  if not LoadImageFile(Path, Img, Err2) then
  begin
    Err := 'decode_failed: ' + Err2;
    Exit;
  end;
  Flat := FlattenForVision(Img, 128);
  Png := RgbaToPngBytes(Flat);
  if Length(Png) = 0 then
  begin
    Err := 'png_encode_failed';
    Exit;
  end;
  DataUrl := 'data:image/png;base64,' + Base64OfBytes(Png);
  Prompt := BuildVisionPrompt(Alg);

  { OpenAI-compatible multimodal chat completions payload. }
  Messages := TJSONArray.Create;
  UserMsg := TJSONObject.Create;
  UserMsg.Add('role', 'user');
  Content := TJSONArray.Create;
  TextPart := TJSONObject.Create;
  TextPart.Add('type', 'text');
  TextPart.Add('text', Prompt);
  Content.Add(TextPart);
  ImagePart := TJSONObject.Create;
  ImagePart.Add('type', 'image_url');
  UrlObj := TJSONObject.Create;
  UrlObj.Add('url', DataUrl);
  ImagePart.Add('image_url', UrlObj);
  Content.Add(ImagePart);
  UserMsg.Add('content', Content);
  Messages.Add(UserMsg);

  Obj := TJSONObject.Create;
  try
    Obj.Add('model', ResolveVisionModel);
    Obj.Add('temperature', 0.1);
    Obj.Add('max_tokens', 220);
    Obj.Add('z_agenthub_mcp', False);
    Obj.Add('messages', Messages);
    Body := Obj.AsJSON;
  finally
    Obj.Free;
  end;

  Url := ResolveAgentHubUrl + '/v1/chat/completions';
  Token := ResolveAgentHubToken;
  if not PostAgentHub(Url, Token, Body, TimeoutMs, Status, Resp, Err2) then
  begin
    Err := 'llm_request_failed: ' + Err2;
    Exit;
  end;
  if (Status < 200) or (Status >= 300) then
  begin
    Err := Format('llm_http_%d: %s', [Status, Copy(Resp, 1, 200)]);
    Exit;
  end;
  RData := nil;
  try
    RData := GetJSON(Resp);
    if (RData = nil) or (RData.JSONType <> jtObject) then
    begin
      Err := 'llm_response_not_json';
      Exit;
    end;
    RObj := TJSONObject(RData);
    ContentText := '';
    if (RObj.Find('choices') <> nil) and (RObj.Find('choices').JSONType = jtArray) then
    begin
      ChoiceArr := TJSONArray(RObj.Find('choices'));
      if ChoiceArr.Count > 0 then
      begin
        ChoiceObj := TJSONObject(ChoiceArr.Items[0]);
        if (ChoiceObj.Find('message') <> nil) and (ChoiceObj.Find('message').JSONType = jtObject) then
        begin
          MsgObj := TJSONObject(ChoiceObj.Find('message'));
          if (MsgObj.Find('content') <> nil) and (MsgObj.Find('content').JSONType = jtArray) then
          begin
            MsgContent := TJSONArray(MsgObj.Find('content'));
            for I := 0 to MsgContent.Count - 1 do
            begin
              if MsgContent.Items[I].JSONType = jtObject then
              begin
                ContentText := ContentText + JsonStr(TJSONObject(MsgContent.Items[I]), 'text', '');
              end
              else if MsgContent.Items[I].JSONType = jtString then
                ContentText := ContentText + MsgContent.Strings[I];
            end;
          end
          else
            ContentText := JsonStr(MsgObj, 'content', '');
        end;
      end;
    end;
    if ContentText = '' then
    begin
      { tolerate relay variants }
      ContentText := JsonStr(RObj, 'reply', '');
      if ContentText = '' then ContentText := JsonStr(RObj, 'content', '');
      if ContentText = '' then ContentText := JsonStr(RObj, 'description', '');
    end;
    RData.Free;
    RData := nil;
    if ContentText = '' then
    begin
      Err := 'llm_empty_content';
      Exit;
    end;
    if not ParseAiResult(ContentText, Alg, Rec, Err) then Exit;
    Rec.Path := ExpandFileName(Path);
    CacheStore(Rec);
    Result := True;
  except
    on E: Exception do
    begin
      Err := 'llm_parse_error: ' + E.Message;
      Result := False;
    end;
  end;
  RData.Free;
end;

function AgentHubVisionStatusJSON(TimeoutMs: Integer): string;
var
  Url, Token, Resp, Err: string;
  Client: TFPHTTPClient;
  Status: Integer;
  Reachable: Boolean;
begin
  Url := ResolveAgentHubUrl;
  Token := ResolveAgentHubToken;
  Reachable := False;
  Err := '';
  Status := 0;
  Client := TFPHTTPClient.Create(nil);
  try
    try
      Client.ConnectTimeout := 600;
      Client.IOTimeout := Max(600, TimeoutMs);
      Client.AddHeader('Accept', 'application/json');
      if Token <> '' then Client.AddHeader('Authorization', 'Bearer ' + Token);
      Resp := Client.Get(Url + '/v1/models');
      Status := Client.ResponseStatusCode;
      Reachable := (Status >= 200) and (Status < 300);
    except
      on E: Exception do Err := E.Message;
    end;
  finally
    Client.Free;
  end;
  Result := '{"ok":' + BoolJson(Reachable) +
    ',"reachable":' + BoolJson(Reachable) +
    ',"url":"' + JsonEscape(Url) + '"' +
    ',"chatEndpoint":"' + JsonEscape(Url + '/v1/chat/completions') + '"' +
    ',"model":"' + JsonEscape(ResolveVisionModel) + '"' +
    ',"httpStatus":' + IntToStr(Status) +
    ',"error":"' + JsonEscape(Err) + '"}';
end;

{ ---------- JSON service commands ---------- }

function ClassifyImageFileJSON(const Path, Mode: string; Deep: Boolean): string;
var
  Rec, BaseRec, AIRec: TIconClassRecord;
  Err: string;
  DidAI: Boolean;
  T0: QWord;
  Ms: Int64;
  ModeL: string;
begin
  T0 := GetTickCount64;
  ModeL := LowerCase(Trim(Mode));
  BaseRec := ClassifyImageFile(Path, True);
  Rec := BaseRec;
  DidAI := False;
  if Deep and (Rec.Role <> 'unsupported') then
  begin
    if (ModeL = '') or (ModeL = 'all') or (ModeL = 'file') or Rec.NeedLLM then
    begin
      AIRec := Default(TIconClassRecord);
      DidAI := AiRefineRecord(Path, BaseRec, AIRec, Err);
      if DidAI then Rec := AIRec;
    end;
  end;
  FlushClassifyCache;
  Ms := Int64(GetTickCount64 - T0);
  Result := '{"ok":true,"path":"' + JsonEscape(ExpandFileName(Path)) + '"' +
    ',"mode":"' + JsonEscape(Mode) + '"' +
    ',"deep":' + BoolJson(Deep) +
    ',"aiApplied":' + BoolJson(DidAI) +
    ',"aiError":"' + JsonEscape(Err) + '"' +
    ',"elapsedMs":' + IntToStr(Ms) +
    ',"classification":' + ClassRecordJSON(Rec) + '}';
end;

function ClassifyFolderJSON(const Folder, Mode, OutFile: string; Deep: Boolean): string;
var
  List: TStringList;
  I, Total, OkN, GrayN, AiN, FailN, Emitted, Limit: Integer;
  Root, Full, Err: string;
  Rec, BaseRec, AIRec: TIconClassRecord;
  DeepAll: Boolean;
  T0: QWord;
  Ms: Int64;
  ItemsJson, Summary: string;
  OutPath: string;
begin
  Root := Trim(Folder);
  if (Root = '') or (not DirectoryExists(Root)) then
    Exit('{"ok":false,"error":"folder_not_found","errorCode":404,"folder":"' +
      JsonEscape(Root) + '"}');
  Root := ExpandFileName(Root);
  DeepAll := LowerCase(Trim(Mode)) = 'all';
  T0 := GetTickCount64;
  List := TStringList.Create;
  try
    ScanMediaFiles(Root, List, 2000);
    Total := 0;
    OkN := 0;
    GrayN := 0;
    AiN := 0;
    FailN := 0;
    Emitted := 0;
    ItemsJson := '';
    Limit := 2000;

    for I := 0 to List.Count - 1 do
    begin
      Full := List[I];
      if not DetectImageExt(Full) then Continue;
      Inc(Total);
      if Total > Limit then Break;
      Rec := ClassifyImageFile(Full, True);
      Rec.Path := Full;
      Inc(OkN);
      if Rec.NeedLLM and (not Rec.HasLLM) then Inc(GrayN);
      if Deep and (Rec.Role <> 'unsupported') and (Rec.Role <> 'other') then
      begin
        if (DeepAll or Rec.NeedLLM) then
        begin
          BaseRec := Rec;
          AIRec := Default(TIconClassRecord);
          if AiRefineRecord(Full, BaseRec, AIRec, Err) then
          begin
            Rec := AIRec;
            Inc(AiN);
          end
          else
            Inc(FailN);
        end;
      end;
      if Emitted > 0 then ItemsJson := ItemsJson + ',';
      ItemsJson := ItemsJson + ClassRecordJSON(Rec);
      Inc(Emitted);
    end;
    FlushClassifyCache;
    Ms := Int64(GetTickCount64 - T0);
    Summary := '{"ok":true,"folder":"' + JsonEscape(Root) + '"' +
      ',"total":' + IntToStr(Emitted) +
      ',"algorithmClassified":' + IntToStr(OkN) +
      ',"grayZone":' + IntToStr(GrayN) +
      ',"llmRefined":' + IntToStr(AiN) +
      ',"llmFailed":' + IntToStr(FailN) +
      ',"deep":' + BoolJson(Deep) +
      ',"mode":"' + JsonEscape(Mode) + '"' +
      ',"elapsedMs":' + IntToStr(Ms) +
      ',"items":[' + ItemsJson + ']}';
    if Trim(OutFile) <> '' then
    begin
      OutPath := ExpandFileName(Trim(OutFile));
      try
        ForceDirectories(ExtractFileDir(OutPath));
        with TStringList.Create do
        try
          Text := Summary;
          SaveToFile(OutPath);
        finally
          Free;
        end;
      except
        { never lose the returned JSON because of optional file output }
      end;
    end;
    Result := Summary;
  finally
    List.Free;
  end;
end;

function ClassifySelfcheckJSON: string;
var
  F: TZicFeatures;
  R1, R2, R3: TZicResult;
begin
  FillChar(F, SizeOf(F), 0);
  { line-art glyph }
  F.AspectAbsLog := 0.0;
  F.TransparentRatio := 0.72;
  F.SatMean := 0.08;
  F.SatStd := 0.01;
  F.MonoRatio := 0.9;
  R1 := ZicClassifyFeatures(F, 24, 24);
  { color tile }
  F.TransparentRatio := 0.04;
  F.SatMean := 0.65;
  F.SatStd := 0.22;
  F.MonoRatio := 0.1;
  F.FlatRatio := 0.6;
  F.EdgeDensity := 0.1;
  F.SymmetryDiff := 0.05;
  R2 := ZicClassifyFeatures(F, 48, 48);
  { wide banner }
  F.AspectAbsLog := 0.58;
  F.TransparentRatio := 0.35;
  F.SatMean := 0.5;
  F.SatStd := 0.2;
  R3 := ZicClassifyFeatures(F, 512, 256);
  Result := '{"ok":true,"library":"Z.Learn.IconClassify","version":"' +
    ZicVersion + '"' +
    ',"featureCount":' + IntToStr(ZicFeatureCount) +
    ',"rulesSelfcheck":' + BoolJson(
      (R1.Role = ZicRoleUiGlyph) and (R2.Role = ZicRoleColorTile) and (R3.Role = ZicRoleBanner)) +
    ',"roles":["' + JsonEscape(R1.Role) + '","' + JsonEscape(R2.Role) + '","' + JsonEscape(R3.Role) + '"]' +
    ',"agentHub":' + AgentHubVisionStatusJSON(800) + '}';
end;

end.
{ Z-IconStudio CLI - JSON command line front end for icon and image workflows }
program ziconstudio_cli;

{$mode objfpc}{$H+}
{$IFDEF MSWINDOWS}{$CODEPAGE UTF8}{$ENDIF}

uses
  SysUtils,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  Z.IconStudio.Types, Z.IconStudio.Service, Z.IconStudio.Imaging;

{$IFDEF MSWINDOWS}
function ZCommandLineToArgvW(lpCmdLine: PWideChar; var pNumArgs: Integer): PPWideChar;
  stdcall; external 'shell32.dll' name 'CommandLineToArgvW';
{$ENDIF}
function RawArg(Index: Integer): string;
{$IFDEF MSWINDOWS}
var
  ArgCount: Integer;
  Argv: PPWideChar;
  W: WideString;
begin
  Result := '';
  Argv := ZCommandLineToArgvW(GetCommandLineW(), ArgCount);
  if (Argv <> nil) and (Index >= 0) and (Index < ArgCount) then
  begin
    W := WideString(Argv[Index]);
    Result := UTF8Encode(W);
  end;
  if Argv <> nil then LocalFree(HLOCAL(Argv));
end;
{$ELSE}
begin
  Result := ParamStr(Index);
end;
{$ENDIF}
function ArgValue(const Name, DefaultValue: string): string;
var
  I: Integer;
  P: string;
begin
  Result := DefaultValue;
  P := '--' + Name + '=';
  for I := 1 to ParamCount do
    if Copy(RawArg(I), 1, Length(P)) = P then
      Exit(Copy(RawArg(I), Length(P) + 1, MaxInt));
end;

function Positional(Index: Integer): string;
var
  I, Seen: Integer;
  S: string;
begin
  Result := '';
  Seen := 0;
  for I := 2 to ParamCount do
  begin
    S := RawArg(I);
    if (S = '') or (S[1] = '-') then Continue;
    Inc(Seen);
    if Seen = Index then Exit(S);
  end;
end;

function Pick2(First: Integer; const ArgName: string): string;
begin
  if Positional(First) <> '' then Result := Positional(First)
  else if ArgValue(ArgName, '') <> '' then Result := ArgValue(ArgName, '')
  else Result := '';
end;

procedure WriteOut(const S: string);
begin
  WriteLn(S);
end;

var
  Cmd, Q, Cat, Fmt, Folder, OutFile, Src, Dst, Mode, FitMode, Sizes, NameBase: string;
  Limit, Quality, MaxW, MaxH, W, H, Size, X, Y: Integer;
begin
  {$IFDEF MSWINDOWS}SetConsoleOutputCP(65001);{$ENDIF}
  SetMultiByteConversionCodePage(CP_UTF8);
  Cmd := LowerCase(ParamStr(1));
  if (Cmd = '') or (Cmd = 'help') or (Cmd = '--help') or (Cmd = '-h') then
  begin
    WriteOut('{"ok":true,"name":"ziconstudio-cli","version":"' + IconStudioVersion +
      '","usage":"ziconstudio-cli <capabilities|integrations|list|search|scan|inspect|export|selfcheck|info|convert|resize|crop|compile-ico|extract-ico|batch|icon-set|paintfe-edit|shotcut-edit|play-video> [options]",' +
      '"examples":[' +
      '{"cmd":"ziconstudio-cli list --category=导航 --format=SVG --json"},' +
      '{"cmd":"ziconstudio-cli search arrow --json"},' +
      '{"cmd":"ziconstudio-cli scan .\\assets --json"},' +
      '{"cmd":"ziconstudio-cli inspect home --json"},' +
      '{"cmd":"ziconstudio-cli info .\\app.png --json"},' +
      '{"cmd":"ziconstudio-cli convert .\\app.png .\\app.jpg --quality=90 --json"},' +
      '{"cmd":"ziconstudio-cli resize .\\app.png .\\app_256.png --width=256 --height=256 --mode=bilinear --json"},' +
      '{"cmd":"ziconstudio-cli crop .\\app.png .\\app_crop.png --x=0 --y=0 --width=128 --height=128 --json"},' +
      '{"cmd":"ziconstudio-cli compile-ico .\\app.png .\\app.ico --sizes=16,24,32,48,64,128,256 --fit=fit --json"},' +
      '{"cmd":"ziconstudio-cli extract-ico .\\app.ico --out=.\\ico_layers --json"},' +
      '{"cmd":"ziconstudio-cli batch .\\icons --out=.\\out --format=PNG --quality=90 --json"},' +
      '{"cmd":"ziconstudio-cli icon-set .\\app.png --out=.\\app_assets --name=app --json"},' +
      '{"cmd":"ziconstudio-cli export catalog.json --json"},' +
      '{"cmd":"ziconstudio-cli integrations --json"},' +
      '{"cmd":"ziconstudio-cli paintfe-edit .\\app.png --output=.\\app_refined.png --format=png --json"},' +
      '{"cmd":"ziconstudio-cli shotcut-edit .\\demo.mp4 --output=.\\demo_edit.mp4 --json"},' +
      '{"cmd":"ziconstudio-cli play-video .\\demo.mp4 --json"},' +
      '{"cmd":"ziconstudio-cli selfcheck --json"}]}');
    Exit;
  end;
  if Cmd = 'version' then
  begin
    WriteOut('{"ok":true,"name":"ziconstudio-cli","version":"' + IconStudioVersion + '"}');
    Exit;
  end;
  if Cmd = 'capabilities' then
  begin
    WriteOut(CapabilitiesJSON);
    Exit;
  end;
  if Cmd = 'list' then
  begin
    Cat := ArgValue('category', '');
    Fmt := ArgValue('format', '');
    Q := ArgValue('query', '');
    WriteOut(ListAssetsJSON(Cat, Fmt, Q));
    Exit;
  end;
  if Cmd = 'search' then
  begin
    Q := Positional(1);
    if Q = '' then Q := ArgValue('query', '');
    Limit := StrToIntDef(ArgValue('limit', '50'), 50);
    WriteOut(SearchAssetsJSON(Q, Limit));
    Exit;
  end;
  if Cmd = 'scan' then
  begin
    Folder := Pick2(1, 'folder');
    if Folder = '' then Folder := ArgValue('path', '');
    WriteOut(ScanLibraryJSON(Folder));
    Exit;
  end;
  if Cmd = 'inspect' then
  begin
    Q := Positional(1);
    if Q = '' then Q := ArgValue('path', '');
    if Q = '' then Q := ArgValue('name', '');
    WriteOut(InspectAssetJSON(Q));
    Exit;
  end;
  if Cmd = 'export' then
  begin
    OutFile := Positional(1);
    if OutFile = '' then OutFile := ArgValue('output', '');
    WriteOut(ExportCatalogJSON(OutFile));
    Exit;
  end;
  if Cmd = 'selfcheck' then
  begin
    WriteOut(SelfcheckJSON);
    Exit;
  end;
  if Cmd = 'info' then
  begin
    Src := Pick2(1, 'path');
    WriteOut(ImageInfoJSON(Src));
    Exit;
  end;
  if Cmd = 'convert' then
  begin
    Src := Pick2(1, 'src');
    Dst := Positional(2);
    if Dst = '' then Dst := ArgValue('dst', '');
    if Dst = '' then Dst := ArgValue('output', '');
    Fmt := ArgValue('format', '');
    Quality := StrToIntDef(ArgValue('quality', '90'), 90);
    MaxW := StrToIntDef(ArgValue('max-width', '0'), 0);
    MaxH := StrToIntDef(ArgValue('max-height', '0'), 0);
    WriteOut(ConvertImageJSON(Src, Dst, Fmt, Quality, MaxW, MaxH));
    Exit;
  end;
  if Cmd = 'resize' then
  begin
    Src := Pick2(1, 'src');
    Dst := Positional(2);
    if Dst = '' then Dst := ArgValue('dst', '');
    if Dst = '' then Dst := ArgValue('output', '');
    W := StrToIntDef(ArgValue('width', '0'), 0);
    H := StrToIntDef(ArgValue('height', '0'), 0);
    Mode := ArgValue('mode', 'bilinear');
    WriteOut(ResizeImageJSON(Src, Dst, W, H, Mode));
    Exit;
  end;
  if Cmd = 'crop' then
  begin
    Src := Pick2(1, 'src');
    Dst := Positional(2);
    if Dst = '' then Dst := ArgValue('dst', '');
    if Dst = '' then Dst := ArgValue('output', '');
    X := StrToIntDef(ArgValue('x', '0'), 0);
    Y := StrToIntDef(ArgValue('y', '0'), 0);
    W := StrToIntDef(ArgValue('width', '0'), 0);
    H := StrToIntDef(ArgValue('height', '0'), 0);
    WriteOut(CropImageJSON(Src, Dst, X, Y, W, H));
    Exit;
  end;
  if Cmd = 'compile-ico' then
  begin
    Src := Pick2(1, 'src');
    Dst := Positional(2);
    if Dst = '' then Dst := ArgValue('dst', '');
    if Dst = '' then Dst := ArgValue('output', '');
    Sizes := ArgValue('sizes', '16,24,32,48,64,128,256');
    FitMode := ArgValue('fit', 'fit');
    WriteOut(CompileIcoJSON(Src, Dst, Sizes, FitMode));
    Exit;
  end;
  if Cmd = 'extract-ico' then
  begin
    Src := Pick2(1, 'src');
    Dst := Positional(2);
    if Dst = '' then Dst := ArgValue('out', '');
    if Dst = '' then Dst := ArgValue('outdir', '');
    WriteOut(ExtractIcoJSON(Src, Dst));
    Exit;
  end;
  if Cmd = 'batch' then
  begin
    Folder := Pick2(1, 'folder');
    OutFile := ArgValue('out', '');
    if OutFile = '' then OutFile := ArgValue('outdir', '');
    Fmt := ArgValue('format', 'PNG');
    Quality := StrToIntDef(ArgValue('quality', '90'), 90);
    Size := StrToIntDef(ArgValue('size', '0'), 0);
    WriteOut(BatchConvertJSON(Folder, Fmt, OutFile, Quality, Size));
    Exit;
  end;
  if Cmd = 'icon-set' then
  begin
    Src := Pick2(1, 'src');
    OutFile := ArgValue('out', '');
    if OutFile = '' then OutFile := ArgValue('outdir', '');
    NameBase := ArgValue('name', '');
    WriteOut(IconSetJSON(Src, OutFile, NameBase));
    Exit;
  end;
  if Cmd = 'integrations' then
  begin
    WriteOut(IntegrationsJSONPublic);
    Exit;
  end;
  if Cmd = 'paintfe-edit' then
  begin
    Src := Pick2(1, 'src');
    if Src = '' then Src := ArgValue('input', '');
    Dst := ArgValue('dst', '');
    if Dst = '' then Dst := ArgValue('output', '');
    if Dst = '' then Dst := Positional(2);
    Fmt := ArgValue('format', '');
    Quality := StrToIntDef(ArgValue('quality', '0'), 0);
    WriteOut(PaintFEEditToolJSON(Src, Dst, Fmt, Quality));
    Exit;
  end;
  if Cmd = 'shotcut-edit' then
  begin
    Src := Pick2(1, 'input');
    if Src = '' then Src := ArgValue('src', '');
    Dst := ArgValue('output', '');
    if Dst = '' then Dst := ArgValue('dst', '');
    if Dst = '' then Dst := ArgValue('out', '');
    if Dst = '' then Dst := Positional(2);
    OutFile := ArgValue('project', '');
    if OutFile = '' then OutFile := ArgValue('mlt', '');
    WriteOut(ShotcutEditToolJSON(Src, Dst, OutFile));
    Exit;
  end;
  if Cmd = 'play-video' then
  begin
    Src := Pick2(1, 'path');
    if Src = '' then Src := ArgValue('video', '');
    if Src = '' then Src := ArgValue('file', '');
    WriteOut(PlayVideoToolJSON(Src));
    Exit;
  end;
  WriteOut('{"ok":false,"error":"unknown_command","errorCode":2,"command":"' +
    JsonEscape(Cmd) + '"}');
  Halt(2);
end.
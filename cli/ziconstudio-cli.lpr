{ Z-IconStudio CLI - JSON command line front end for icon library workflows }
program ziconstudio_cli;

{$mode objfpc}{$H+}
{$IFDEF MSWINDOWS}{$CODEPAGE UTF8}{$ENDIF}

uses
  SysUtils,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  Z.IconStudio.Types, Z.IconStudio.Service;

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

function HasFlag(const Name: string): Boolean;
var
  I: Integer;
begin
  for I := 1 to ParamCount do
    if RawArg(I) = '--' + Name then Exit(True);
  Result := False;
end;

procedure WriteOut(const S: string);
begin
  WriteLn(S);
end;

var
  Cmd, Q, Cat, Fmt, Folder, OutFile: string;
  Limit: Integer;
begin
  {$IFDEF MSWINDOWS}SetConsoleOutputCP(65001);{$ENDIF}
  SetMultiByteConversionCodePage(CP_UTF8);
  Cmd := LowerCase(ParamStr(1));
  if (Cmd = '') or (Cmd = 'help') or (Cmd = '--help') or (Cmd = '-h') then
  begin
    WriteOut('{"ok":true,"name":"ziconstudio-cli","version":"' + IconStudioVersion +
      '","usage":"ziconstudio-cli <capabilities|list|search|scan|inspect|export|selfcheck> [options]",' +
      '"examples":[' +
      '{"cmd":"ziconstudio-cli list --category=导航 --format=SVG --json"},' +
      '{"cmd":"ziconstudio-cli search arrow --json"},' +
      '{"cmd":"ziconstudio-cli scan .\\assets --json"},' +
      '{"cmd":"ziconstudio-cli inspect home --json"},' +
      '{"cmd":"ziconstudio-cli export catalog.json --json"},' +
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
    Folder := Positional(1);
    if Folder = '' then Folder := ArgValue('folder', '');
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
  WriteOut('{"ok":false,"error":"unknown_command","errorCode":2,"command":"' +
    JsonEscape(Cmd) + '"}');
  Halt(2);
end.
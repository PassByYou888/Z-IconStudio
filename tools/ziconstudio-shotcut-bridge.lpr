{ Z-IconStudio Shotcut bridge.
  Runs one interactive Z-Shotcut-LF edit session through the LingoFuse Pascal
  client and prints one JSON result line. The main GUI/CLI/MCP binaries spawn
  this helper only when the user invokes video editing, so they do not carry
  the LingoFuse static DLL import themselves.

  Requires LingoFuse64.dll, z_ipc_64.dll, mimalloc64.dll and
  mimalloc-redirect.dll next to this executable. }
program ziconstudio_shotcut_bridge;

{$mode objfpc}{$H+}
{$IFDEF MSWINDOWS}{$CODEPAGE UTF8}{$ENDIF}

uses
  SysUtils,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  Z.IconStudio.Integrations, Shotcut.Video.Host, Z.Shotcut.LF.Client;

function ArgValue(const Name, DefaultValue: string): string;
var
  I: Integer;
  Prefix, S: string;
begin
  Result := DefaultValue;
  Prefix := '--' + Name + '=';
  for I := 1 to ParamCount do
  begin
    S := ParamStr(I);
    if Copy(S, 1, Length(Prefix)) = Prefix then
      Exit(Copy(S, Length(Prefix) + 1, MaxInt));
  end;
end;

function IfThenStr(Cond: Boolean; const A, B: string): string;
begin
  if Cond then Result := A else Result := B;
end;

function JEsc(const S: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    case C of
      '"': Result := Result + '\"';
      '\': Result := Result + '\\';
      #8: Result := Result + '\b';
      #9: Result := Result + '\t';
      #10: Result := Result + '\n';
      #12: Result := Result + '\f';
      #13: Result := Result + '\r';
    else
      if Ord(C) < 32 then Result := Result + '\u' + IntToHex(Ord(C), 4)
      else Result := Result + C;
    end;
  end;
end;

procedure Emit(const Status, ErrorCode, InputFile, OutputFile, ProjectFile, Msg: string);
var
  Ok, Cancelled: Boolean;
begin
  Ok := Status = 'completed';
  Cancelled := Status = 'cancelled';
  WriteLn('{"ok":' + LowerCase(BoolToStr(Ok, True)) +
    ',"cancelled":' + LowerCase(BoolToStr(Cancelled, True)) +
    ',"status":"' + JEsc(Status) + '"' +
    ',"error":"' + JEsc(ErrorCode) + '"' +
    ',"input":"' + JEsc(InputFile) + '"' +
    ',"output":"' + JEsc(OutputFile) + '"' +
    ',"project":"' + JEsc(ProjectFile) + '"' +
    ',"message":"' + JEsc(Msg) + '"}');
end;

var
  InputFile, OutputFile, ProjectFile, Exe: string;
  Host: TShotcutVideoHost;
  Res: TShotcutReturnResult;
  Ok: Boolean;
begin
  {$IFDEF MSWINDOWS}SetConsoleOutputCP(65001);{$ENDIF}
  SetMultiByteConversionCodePage(CP_UTF8);
  InputFile := ArgValue('input', '');
  OutputFile := ArgValue('output', '');
  ProjectFile := ArgValue('project', '');
  if (InputFile = '') or (OutputFile = '') then
  begin
    Emit('failed', 'invalid_arguments', InputFile, OutputFile, ProjectFile,
      'Usage: ziconstudio-shotcut-bridge --input=<video> --output=<mp4> [--project=<mlt>] [--exe=<shotcut.exe>]');
    Exit;
  end;
  Exe := ResolveShotcutExe;
  if (Exe = '') and (ArgValue('exe', '') <> '') then
  begin
    Exe := ExpandFileName(ArgValue('exe', ''));
    if not FileExists(Exe) then Exe := '';
  end;
  if Exe = '' then
  begin
    Emit('failed', 'shotcut_not_found', InputFile, OutputFile, ProjectFile,
      'shotcut.exe not found. Set ZICONSTUDIO_SHOTCUT_EXE or ZSNAP_SHOTCUT_EXE.');
    Exit;
  end;
  Host := TShotcutVideoHost.Create(Exe);
  try
    try
      Ok := Host.EditFile(InputFile, OutputFile, ProjectFile, Res);
    except
      on E: Exception do
      begin
        Emit('failed', 'edit_exception', InputFile, OutputFile, ProjectFile, E.Message);
        Exit;
      end;
    end;
    if Ok and (Res.Status = svsCompleted) and Res.Success then
      Emit('completed', '', InputFile,
        IfThenStr(Res.OutputFile <> '', Res.OutputFile, OutputFile),
        IfThenStr(Res.ProjectFile <> '', Res.ProjectFile, ProjectFile), Res.Message)
    else if Ok and (Res.Status = svsCancelled) then
      Emit('cancelled', '', InputFile, OutputFile, ProjectFile, Res.Message)
    else
      Emit('failed', 'edit_failed', InputFile, OutputFile, ProjectFile,
        IfThenStr(Res.Message <> '', Res.Message, Host.LastError));
  finally
    Host.Free;
  end;
end.
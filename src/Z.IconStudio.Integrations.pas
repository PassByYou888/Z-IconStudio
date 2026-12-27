{ Z-IconStudio ecosystem integrations.
  Implements the Z-Snap dual-editor integration pattern:
    * PaintFE-LF image editor host-return protocol
    * Z-Shotcut-LF video editor through the LingoFuse service bridge
    * Z-MediaStudio video playback entry (--play=<file>)
  Path resolution follows: explicit setting -> environment variable ->
  executable-relative / drive-relative / standard install candidates. }
unit Z.IconStudio.Integrations;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Process, fpjson, jsonparser,
  PaintFE.Editor.Host, Z.IconStudio.Types;

type
  TShotcutEditResult = record
    Ok: Boolean;
    Cancelled: Boolean;
    Status: string;
    ErrorCode: string;
    OutputFile: string;
    ProjectFile: string;
    Message: string;
    RawJSON: string;
  end;

function IsVideoMediaPath(const Path: string): Boolean;
function IsRasterEditPath(const Path: string): Boolean;
function CanPaintFEEdit(const Path: string): Boolean;
function CanShotcutEdit(const Path: string): Boolean;
function CanMediaStudioPlay(const Path: string): Boolean;

function ResolvePaintFEExe: string;
function ResolveShotcutExe: string;
function ResolveMediaStudioExe: string;
function ResolveShotcutBridgeExe: string;
function ResolveLingoFuseDir: string;
function LingoFuseRuntimeReady: Boolean;

function BuildPaintFEOutputPath(const SourcePath: string): string;
function BuildShotcutOutputPaths(const SourcePath: string;
  out OutputPath, ProjectPath: string): Boolean;

function RunPaintFEEdit(const InputFile, OutputFile, Format: string; Quality: Integer;
  out Res: TPaintFEReturnResult): Boolean;
function PaintFEResultJSON(const InputFile: string; const Res: TPaintFEReturnResult): string;
function RunShotcutEdit(const InputFile, OutputFile, ProjectFile: string;
  out Res: TShotcutEditResult): Boolean;
function ShotcutResultJSON(const Res: TShotcutEditResult): string;
function LaunchMediaStudio(const VideoFile: string; out Err: string): Boolean;
function PlayVideoJSON(const VideoFile: string): string;
function IntegrationsJSON: string;

implementation

uses Z.IconStudio.SDStudio;

const
  VideoExtensions: array[0..6] of string =
    ('.mp4', '.m4v', '.mkv', '.mov', '.avi', '.webm', '.wmv');
  RasterExtensions: array[0..8] of string =
    ('.ico', '.png', '.jpg', '.jpeg', '.bmp', '.gif', '.tga', '.tif', '.tiff');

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

function BoolS(B: Boolean): string;
begin
  if B then Result := 'true' else Result := 'false';
end;

function EnvValue(const Name: string): string;
begin
  Result := Trim(GetEnvironmentVariable(Name));
end;

function ExeDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFileDir(ExpandFileName(ParamStr(0))));
end;

function DriveRoot: string;
var
  D: string;
begin
  D := ExtractFileDrive(ExeDir);
  if D = '' then Result := ''
  else Result := IncludeTrailingPathDelimiter(D);
end;

function PickExisting(const Candidates: array of string): string;
var
  I: Integer;
  P: string;
begin
  Result := '';
  for I := Low(Candidates) to High(Candidates) do
  begin
    P := Trim(Candidates[I]);
    if P = '' then Continue;
    try
      P := ExpandFileName(P);
    except
      Continue;
    end;
    if FileExists(P) then Exit(P);
  end;
end;

function IsVideoMediaPath(const Path: string): Boolean;
var
  E: string;
  I: Integer;
begin
  E := LowerCase(ExtractFileExt(Path));
  for I := Low(VideoExtensions) to High(VideoExtensions) do
    if E = VideoExtensions[I] then Exit(True);
  Result := False;
end;

function IsRasterEditPath(const Path: string): Boolean;
var
  E: string;
  I: Integer;
begin
  E := LowerCase(ExtractFileExt(Path));
  for I := Low(RasterExtensions) to High(RasterExtensions) do
    if E = RasterExtensions[I] then Exit(True);
  Result := False;
end;

function CanPaintFEEdit(const Path: string): Boolean;
begin
  Result := IsRasterEditPath(Path);
end;

function CanShotcutEdit(const Path: string): Boolean;
begin
  Result := IsVideoMediaPath(Path);
end;

function CanMediaStudioPlay(const Path: string): Boolean;
begin
  Result := IsVideoMediaPath(Path);
end;

function ResolvePaintFEExe: string;
var
  D, V: string;
begin
  D := EnvValue('ZICONSTUDIO_PAINTFE_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := EnvValue('ZSNAP_PAINTFE_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := ExeDir;
  V := DriveRoot;
  Result := PickExisting([
    D + 'PaintFE\PaintFE.exe',
    D + 'PaintFE.exe',
    D + '..\PaintFE\PaintFE.exe',
    D + '..\PaintFE-LF\PaintFE.exe',
    D + '..\Z-Snap\demos\lazarus\Binary\PaintFE\PaintFE.exe',
    D + '..\..\Z-Snap\demos\lazarus\Binary\PaintFE\PaintFE.exe',
    V + 'Z-Snap\demos\lazarus\Binary\PaintFE\PaintFE.exe',
    V + 'Z-Snap\bin\PaintFE\PaintFE.exe',
    V + 'Z-Studio\PaintFE\PaintFE.exe',
    V + 'PaintFE-LF\PaintFE.exe',
    EnvValue('LOCALAPPDATA') + '\Z-Snap\PaintFE\PaintFE.exe',
    EnvValue('LOCALAPPDATA') + '\Z-Snap\Binary\PaintFE\PaintFE.exe',
    EnvValue('ProgramFiles') + '\Z-Snap\PaintFE\PaintFE.exe',
    EnvValue('ProgramFiles') + '\PaintFE-LF\PaintFE.exe'
  ]);
end;

function ResolveShotcutExe: string;
var
  D, V: string;
begin
  D := EnvValue('ZICONSTUDIO_SHOTCUT_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := EnvValue('ZSNAP_SHOTCUT_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := ExeDir;
  V := DriveRoot;
  Result := PickExisting([
    D + 'Shotcut\shotcut.exe',
    D + 'Shotcut\app\shotcut.exe',
    D + 'Z-Shotcut-LF\app\shotcut.exe',
    D + 'shotcut.exe',
    D + '..\Shotcut\shotcut.exe',
    D + '..\Shotcut\app\shotcut.exe',
    D + '..\Z-Shotcut-LF\app\shotcut.exe',
    D + '..\Z-Shotcut-LF\shotcut.exe',
    D + '..\Z-Shotcut-LF-Portable\app\shotcut.exe',
    D + '..\..\Z-Shotcut-LF\app\shotcut.exe',
    D + '..\..\Z-Shotcut-LF\shotcut.exe',
    V + 'Z-Shotcut-LF\app\shotcut.exe',
    V + 'Z-Shotcut-LF\shotcut.exe',
    V + 'Z-Shotcut-LF\portable\app\shotcut.exe',
    V + 'Shotcut\shotcut.exe',
    EnvValue('LOCALAPPDATA') + '\Z-Shotcut-LF\app\shotcut.exe',
    EnvValue('ProgramFiles') + '\Z-Shotcut-LF\app\shotcut.exe',
    EnvValue('ProgramFiles') + '\Z-Shotcut-LF\shotcut.exe',
    EnvValue('ProgramFiles') + '\Shotcut\shotcut.exe'
  ]);
end;

function ResolveMediaStudioExe: string;
var
  D, V: string;
begin
  D := EnvValue('ZICONSTUDIO_MEDIASTUDIO_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := EnvValue('Z_MEDIASTUDIO_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := EnvValue('ZMEDIASTUDIO_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := ExeDir;
  V := DriveRoot;
  Result := PickExisting([
    D + 'zmediastudio.exe',
    D + '..\Z-MediaStudio\dist\zmediastudio.exe',
    D + '..\Z-MediaStudio\bin\zmediastudio.exe',
    V + 'Z-MediaStudio\dist\zmediastudio.exe',
    V + 'Z-MediaStudio\bin\zmediastudio.exe',
    EnvValue('ProgramFiles') + '\Z-MediaStudio\zmediastudio.exe',
    EnvValue('LOCALAPPDATA') + '\Z-MediaStudio\zmediastudio.exe'
  ]);
end;

function ResolveShotcutBridgeExe: string;
var
  D: string;
begin
  D := EnvValue('ZICONSTUDIO_SHOTCUT_BRIDGE_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := ExeDir + 'ziconstudio-shotcut-bridge.exe';
  if FileExists(D) then Exit(ExpandFileName(D));
  Result := '';
end;

function ResolveLingoFuseDir: string;
var
  D: string;
begin
  D := EnvValue('ZICONSTUDIO_LINGOFUSE_DIR');
  if (D <> '') and DirectoryExists(D) then Exit(IncludeTrailingPathDelimiter(ExpandFileName(D)));
  D := ExeDir;
  if FileExists(D + 'LingoFuse64.dll') then Exit(D);
  Result := '';
end;

function LingoFuseRuntimeReady: Boolean;
var
  D: string;
begin
  D := ResolveLingoFuseDir;
  Result := (D <> '') and FileExists(D + 'LingoFuse64.dll') and
    FileExists(D + 'z_ipc_64.dll') and FileExists(D + 'mimalloc64.dll');
end;

function UniqueStemPath(const Dir, StemPrefix, Ext: string): string;
var
  Base: string;
  N: Integer;
begin
  Base := IncludeTrailingPathDelimiter(Dir) + StemPrefix;
  Result := Base + Ext;
  N := 2;
  while FileExists(Result) do
  begin
    Result := Base + '_' + IntToStr(N) + Ext;
    Inc(N);
  end;
end;

function BuildPaintFEOutputPath(const SourcePath: string): string;
var
  Dir, Stem, Stamp: string;
begin
  Dir := ExtractFileDir(ExpandFileName(SourcePath));
  Stem := ChangeFileExt(ExtractFileName(SourcePath), '');
  Stamp := FormatDateTime('yyyymmdd_hhnnss', Now);
  Result := UniqueStemPath(Dir, Stem + '_paintfe_' + Stamp, '.png');
end;

function BuildShotcutOutputPaths(const SourcePath: string;
  out OutputPath, ProjectPath: string): Boolean;
var
  Dir, Stem, Stamp, BaseOut: string;
  N: Integer;
begin
  OutputPath := '';
  ProjectPath := '';
  if Trim(SourcePath) = '' then Exit(False);
  Dir := ExtractFileDir(ExpandFileName(SourcePath));
  Stem := ChangeFileExt(ExtractFileName(SourcePath), '');
  Stamp := FormatDateTime('yyyymmdd_hhnnss', Now);
  BaseOut := IncludeTrailingPathDelimiter(Dir) + Stem + '_shotcut_' + Stamp;
  OutputPath := BaseOut + '.mp4';
  ProjectPath := BaseOut + '.mlt';
  N := 2;
  while FileExists(OutputPath) or FileExists(ProjectPath) do
  begin
    OutputPath := BaseOut + '_' + IntToStr(N) + '.mp4';
    ProjectPath := BaseOut + '_' + IntToStr(N) + '.mlt';
    Inc(N);
  end;
  Result := True;
end;

function RunPaintFEEdit(const InputFile, OutputFile, Format: string; Quality: Integer;
  out Res: TPaintFEReturnResult): Boolean;
var
  Exe: string;
  Host: TPaintFEEditorHost;
begin
  Res := Default(TPaintFEReturnResult);
  Res.ExitCode := -1;
  Result := False;
  Exe := ResolvePaintFEExe;
  if Exe = '' then
  begin
    Res.Status := phsLaunchFailed;
    Res.StatusText := 'paintfe-not-found';
    Res.Message := 'PaintFE.exe not found. Set ZICONSTUDIO_PAINTFE_EXE or ZSNAP_PAINTFE_EXE.';
    Exit;
  end;
  if not FileExists(InputFile) then
  begin
    Res.Status := phsLaunchFailed;
    Res.StatusText := 'input-not-found';
    Res.Message := 'Input image not found: ' + InputFile;
    Exit;
  end;
  if SameText(ExpandFileName(InputFile), ExpandFileName(OutputFile)) then
  begin
    Res.Status := phsLaunchFailed;
    Res.StatusText := 'same-output';
    Res.Message := 'Output must differ from input (original is never overwritten).';
    Exit;
  end;
  Host := TPaintFEEditorHost.Create(Exe);
  try
    Result := Host.RunAndWait(InputFile, OutputFile, Res, '', Format, Quality);
  finally
    Host.Free;
  end;
end;

function PaintFEResultJSON(const InputFile: string; const Res: TPaintFEReturnResult): string;
begin
  Result := '{"ok":' + BoolS(Res.Success) + ',"action":"paintfe_edit"' +
    ',"cancelled":' + BoolS(Res.Status = phsCancelled) +
    ',"protocol":"PaintFE-LF host-return"' +
    ',"status":"' + JEsc(Res.StatusText) + '"' +
    ',"source":"' + JEsc(ExpandFileName(InputFile)) + '"' +
    ',"output":"' + JEsc(Res.OutputFile) + '"' +
    ',"format":"' + JEsc(Res.Format) + '"' +
    ',"width":' + IntToStr(Res.Width) + ',"height":' + IntToStr(Res.Height) +
    ',"bytes":' + IntToStr(Res.Bytes) +
    ',"exitCode":' + IntToStr(Res.ExitCode) +
    ',"message":"' + JEsc(Res.Message) + '"}';
end;

function RunShotcutEdit(const InputFile, OutputFile, ProjectFile: string;
  out Res: TShotcutEditResult): Boolean;
var
  Bridge, OutText: string;
  P: TProcess;
  Buf: array[0..4095] of Byte;
  N: Integer;
  Data: TJSONData;
  Obj: TJSONObject;
  Temp: string;
  JStart, JEnd: Integer;
begin
  Res := Default(TShotcutEditResult);
  Res.OutputFile := OutputFile;
  Res.ProjectFile := ProjectFile;
  Res.Status := 'failed';
  Result := False;
  if not FileExists(InputFile) then
  begin
    Res.ErrorCode := 'input_not_found';
    Res.Message := 'Input video not found: ' + InputFile;
    Exit;
  end;
  if not IsVideoMediaPath(InputFile) then
  begin
    Res.ErrorCode := 'not_video';
    Res.Message := 'Shotcut editing accepts video files only.';
    Exit;
  end;
  if SameText(ExpandFileName(InputFile), ExpandFileName(OutputFile)) then
  begin
    Res.ErrorCode := 'same_output';
    Res.Message := 'Output must differ from input.';
    Exit;
  end;
  Bridge := ResolveShotcutBridgeExe;
  if Bridge = '' then
  begin
    Res.ErrorCode := 'shotcut_bridge_missing';
    Res.Message := 'ziconstudio-shotcut-bridge.exe is not next to the host executable.';
    Exit;
  end;
  if not LingoFuseRuntimeReady then
  begin
    Res.ErrorCode := 'lingofuse_runtime_missing';
    Res.Message := 'LingoFuse runtime DLLs are missing next to the host executable.';
    Exit;
  end;
  P := TProcess.Create(nil);
  try
    P.Executable := Bridge;
    P.Parameters.Add('--input=' + InputFile);
    P.Parameters.Add('--output=' + OutputFile);
    P.Parameters.Add('--project=' + ProjectFile);
    P.Options := [poUsePipes, poNoConsole, poWaitOnExit];
    OutText := '';
    try
      P.Execute;
      repeat
        N := P.Output.Read(Buf[0], SizeOf(Buf));
        if N > 0 then
        begin
          SetLength(Temp, N);
          Move(Buf[0], Temp[1], N);
          OutText := OutText + Temp;
        end;
      until N <= 0;
    except
      on E: Exception do
      begin
        Res.ErrorCode := 'bridge_start_failed';
        Res.Message := E.Message;
        Exit;
      end;
    end;
  finally
    P.Free;
  end;
  Res.RawJSON := Trim(OutText);
  // LingoFuse may print a banner line such as "Console Output = True" before
  // the bridge JSON, so isolate the first JSON object in the captured text.
  JStart := Pos('{', Res.RawJSON);
  JEnd := LastDelimiter('}', Res.RawJSON);
  if (JStart > 0) and (JEnd >= JStart) then
    Res.RawJSON := Copy(Res.RawJSON, JStart, JEnd - JStart + 1);
  if Res.RawJSON = '' then
  begin
    Res.ErrorCode := 'bridge_no_output';
    Res.Message := 'Shotcut bridge exited without a JSON result.';
    Exit;
  end;
  Data := nil;
  try
    try
      Data := GetJSON(Res.RawJSON);
    except
      on E: Exception do
      begin
        Res.ErrorCode := 'bridge_invalid_json';
        Res.Message := 'Invalid bridge JSON: ' + E.Message;
        Exit;
      end;
    end;
    if (Data = nil) or (Data.JSONType <> jtObject) then
    begin
      Res.ErrorCode := 'bridge_invalid_json';
      Res.Message := 'Bridge JSON is not an object.';
      Exit;
    end;
    Obj := TJSONObject(Data);
    Res.Ok := Obj.Get('ok', False);
    Res.Status := Obj.Get('status', 'failed');
    Res.ErrorCode := Obj.Get('error', '');
    Res.Message := Obj.Get('message', '');
    Res.OutputFile := Obj.Get('output', OutputFile);
    Res.ProjectFile := Obj.Get('project', ProjectFile);
    if Obj.Get('cancelled', False) or SameText(Res.Status, 'cancelled') then
    begin
      Res.Cancelled := True;
      Res.Ok := False;
    end;
    Result := Res.Ok and (not Res.Cancelled);
  finally
    Data.Free;
  end;
end;

function ShotcutResultJSON(const Res: TShotcutEditResult): string;
begin
  Result := '{"ok":' + BoolS(Res.Ok) +
    ',"cancelled":' + BoolS(Res.Cancelled) +
    ',"action":"shotcut_edit"' +
    ',"protocol":"Z-Shotcut-LF LingoFuse service"' +
    ',"status":"' + JEsc(Res.Status) + '"' +
    ',"error":"' + JEsc(Res.ErrorCode) + '"' +
    ',"output":"' + JEsc(Res.OutputFile) + '"' +
    ',"project":"' + JEsc(Res.ProjectFile) + '"' +
    ',"message":"' + JEsc(Res.Message) + '"}';
end;

function LaunchMediaStudio(const VideoFile: string; out Err: string): Boolean;
var
  Exe, Full: string;
  P: TProcess;
begin
  Result := False;
  Err := '';
  Full := ExpandFileName(Trim(VideoFile));
  if (Trim(VideoFile) = '') or (not FileExists(Full)) then
  begin
    Err := 'video file not found: ' + VideoFile;
    Exit;
  end;
  if not IsVideoMediaPath(Full) then
  begin
    Err := 'Z-MediaStudio playback accepts video files only';
    Exit;
  end;
  Exe := ResolveMediaStudioExe;
  if Exe = '' then
  begin
    Err := 'zmediastudio.exe not found. Set ZICONSTUDIO_MEDIASTUDIO_EXE or Z_MEDIASTUDIO_EXE.';
    Exit;
  end;
  P := TProcess.Create(nil);
  try
    P.Executable := Exe;
    P.Parameters.Add('--play=' + Full);
    P.Options := [];
    try
      P.Execute;
      Result := True;
    except
      on E: Exception do
      begin
        Err := E.Message;
        Result := False;
      end;
    end;
  finally
    P.Free;
  end;
end;

function PlayVideoJSON(const VideoFile: string): string;
var
  Err: string;
  Ok: Boolean;
begin
  Ok := LaunchMediaStudio(VideoFile, Err);
  Result := '{"ok":' + BoolS(Ok) + ',"action":"play_video","player":"Z-MediaStudio"' +
    ',"file":"' + JEsc(ExpandFileName(Trim(VideoFile))) + '"' +
    ',"exe":"' + JEsc(ResolveMediaStudioExe) + '"' +
    ',"message":"' + JEsc(Err) + '"}';
end;

function IntegrationsJSON: string;
var
  PExe, SExe, MExe, BExe, LDir: string;
  SDExe, SDApi, SDToken, SDBackend: string;
  PE, SE, ME, BE, LReady, SDExeOk, SDReach: Boolean;
  SDHealth, SDErr: string;
begin
  PExe := ResolvePaintFEExe;
  SExe := ResolveShotcutExe;
  MExe := ResolveMediaStudioExe;
  BExe := ResolveShotcutBridgeExe;
  LDir := ResolveLingoFuseDir;
  LReady := LingoFuseRuntimeReady;
  SDExe := ResolveSDStudioExe;
  SDApi := ResolveSDApiUrl;
  SDToken := ResolveSDApiToken;
  SDBackend := ResolveSDBackend;
  SDExeOk := (SDExe <> '') and FileExists(SDExe);
  SDReach := SDProbeHealth(SDApi, SDToken, 500, SDHealth, SDErr);
  PE := PExe <> '';
  SE := SExe <> '';
  ME := MExe <> '';
  BE := BExe <> '';
  Result := '{"ok":true,"name":"Z-IconStudio integrations","version":"' + IconStudioVersion + '"' +
    ',"pattern":"Z-Snap dual editor (PaintFE-LF + Z-Shotcut-LF), Z-MediaStudio playback and zSD Studio (SD.Cpp Studio) icon generation"' +
    ',"resolver":{"order":["explicit/env override","executable-relative","drive/standard install"]}' +
    ',"integrations":{' +
    '"paintfe":{"available":' + BoolS(PE) + ',"exe":"' + JEsc(PExe) + '","role":"deep image editing (host-return protocol)"' +
      ',"env":["ZICONSTUDIO_PAINTFE_EXE","ZSNAP_PAINTFE_EXE"],"protocol":"PaintFE-LF --return-output/--return-meta/--return-format/--return-quality"},' +
    '"shotcut":{"available":' + BoolS(SE and BE and LReady) + ',"exe":"' + JEsc(SExe) + '","bridge":"' + JEsc(BExe) +
      '","bridgeExists":' + BoolS(BE) + ',"lingoFuseDir":"' + JEsc(LDir) + '","lingoFuseReady":' + BoolS(LReady) +
      ',"role":"deep video editing (LingoFuse IPC service)"' +
      ',"env":["ZICONSTUDIO_SHOTCUT_EXE","ZSNAP_SHOTCUT_EXE"],"protocol":"shotcut.exe --lf-service --lf-endpoint ... + Z.Shotcut.LF.Client"},' +
    '"mediastudio":{"available":' + BoolS(ME) + ',"exe":"' + JEsc(MExe) + '","role":"video playback"' +
      ',"env":["ZICONSTUDIO_MEDIASTUDIO_EXE","Z_MEDIASTUDIO_EXE"],"launch":"--play=<video file>"},' +
    '"sdstudio":{"available":' + BoolS(SDExeOk or SDReach) + ',"reachable":' + BoolS(SDReach) +
      ',"exe":"' + JEsc(SDExe) + '","exeExists":' + BoolS(SDExeOk) +
      ',"apiUrl":"' + JEsc(SDApi) + '","apiTokenConfigured":' + BoolS(SDToken <> '') +
      ',"backend":"' + JEsc(SDBackend) + '"' +
      ',"role":"AI icon generation through local stable-diffusion.cpp (SD.Cpp Studio) + automatic black-background chroma key"' +
      ',"env":["ZICONSTUDIO_SDSTUDIO_EXE","ZSDSTUDIO_EXE","ZICONSTUDIO_SD_API_URL","ZSDCPP_API_URL","Z_SD_API_URL","ZICONSTUDIO_SD_API_TOKEN","ZSDCPP_API_TOKEN","ZICONSTUDIO_SD_BACKEND"],' +
      '"protocol":"zSDStudio HTTP API: GET /health, POST /v1/jobs, GET /v1/jobs/{id}, GET /v1/jobs/{id}/images/{index}; auto-launch zSDStudio.exe --api-only --backend=<auto|gpu|cpu>"' +
      '}' +
    '},"videoExtensions":[".mp4",".m4v",".mkv",".mov",".avi",".webm",".wmv"]}';
end;

end.
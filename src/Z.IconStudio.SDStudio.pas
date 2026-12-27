{ Z-IconStudio x zSD Studio (SD.Cpp Studio / zSDCPP-LF) integration.

  Capabilities:
    * Resolve zSDStudio.exe / HTTP API URL / token / backend from env or standard paths.
    * Probe /health, optionally auto-launch "zSDStudio.exe --api-only" and wait for readiness.
    * Build icon-focused prompts (solid pure black background, centered, flat, no text),
      submit async diffusion jobs to POST /v1/jobs, poll to completion and download PNG.
    * Chroma-key a solid/near-black background to transparent with soft edge recovery and
      color decontamination, optionally fitting to a square transparent icon size.
    * Export JSON service entry points shared by the GUI, CLI and MCP front ends. }
unit Z.IconStudio.SDStudio;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Math, Process, fphttpclient, fpjson, jsonparser,
  Z.IconStudio.Types, Z.IconStudio.Imaging;

type
  TIconGenOptions = record
    Prompt: string;
    Style: string;
    NegativePrompt: string;
    Model: string;
    Sampler: string;
    Scheduler: string;
    Width: Integer;
    Height: Integer;
    Steps: Integer;
    Cfg: Double;              { <= 0 means auto default }
    Seed: Int64;              { < 0 means random }
    Count: Integer;
    OutDir: string;
    OutFile: string;
    BaseName: string;
    TimeoutSec: Integer;
    KeepRaw: Boolean;
    AutoTransparent: Boolean;
    KeyColor: string;
    Tolerance: Integer;
    Softness: Integer;
    KeyMode: string;
    Decontaminate: Boolean;
    IconSize: Integer;
    ApiUrl: string;
    ApiToken: string;
    SdExe: string;
    Backend: string;
    AutoStart: Boolean;
  end;

  TChromaKeyStats = record
    Width: Integer;
    Height: Integer;
    RemovedPixels: Integer;
    SemiTransparentPixels: Integer;
    KeptPixels: Integer;
    Color: string;
    Tolerance: Integer;
    Softness: Integer;
    Mode: string;
    Decontaminate: Boolean;
  end;

const
  SDApiDefaultUrl = 'http://127.0.0.1:8795';
  SDModelPresets: array[0..7] of string =
    ('z-image-turbo', 'flux1-schnell', 'sdxl-turbo', 'sd-turbo', 'sd15',
     'sdxl-base', 'flux1-dev', 'qwen-image');
  SDStylePresets: array[0..3] of string =
    ('flat', 'glass', 'neon', '3d');

{ resolution / status }
function ResolveSDStudioExe: string;
function ResolveSDApiUrl: string;
function ResolveSDApiToken: string;
function ResolveSDBackend: string;
function ResolveSDModelsDir: string;

function DefaultStylePhrase(const Style: string): string;
function BuildSDIconPrompt(const Subject, Style: string): string;
function BuildSDNegativePrompt(const Extra: string): string;
function DefaultStepsForModel(const Model: string): Integer;
function DefaultCfgForModel(const Model: string): Double;

{ chroma key: solid background -> transparent PNG }
function ParseKeyColor(const S: string; out R, G, B: Byte; out Rational: string): Boolean;
function ChromaKeyImage(const Src: TRgbaImage; const Color: string;
  Tolerance, Softness: Integer; Mode: string; Decontaminate: Boolean;
  out Stats: TChromaKeyStats): TRgbaImage;
function ChromaKeyToolJSON(const Src, Dst, Color: string;
  Tolerance, Softness: Integer; Mode: string; Decontaminate: Boolean): string;
function ChromaKeySelfcheckJSON: string;

{ zSD Studio HTTP API }
function SDProbeHealth(const ApiUrl, Token: string; TimeoutMs: Integer;
  out HealthJSON, Err: string): Boolean;
function SDEnsureService(const ApiUrl, Token, ExePath, Backend: string;
  AutoStart: Boolean; out AutoStarted: Boolean; out HealthJSON, Err: string): Boolean;
function SDStatusJSON(const ExePath, ApiUrl, Token, Backend: string;
  TimeoutMs: Integer): string;

{ icon generation }
procedure InitIconGenDefaults(var Opt: TIconGenOptions);
function SDGenerateIconJSON(const Opt: TIconGenOptions): string;

implementation

{$IFDEF MSWINDOWS}
uses
  Windows;
{$ENDIF}

const
  SDHttpUserAgent = 'ziconstudio-sd/2.2';

function JE(const S: string): string;
begin
  Result := JsonEscape(S);
end;

function JB(B: Boolean): string;
begin
  if B then Result := 'true' else Result := 'false';
end;

function JNum(V: Double): string;
var
  S: string;
begin
  S := FormatFloat('0.#####', V);
  if Pos(',', S) > 0 then S := StringReplace(S, ',', '.', [rfReplaceAll]);
  Result := S;
end;

function EnvVal(const Name: string): string;
begin
  Result := Trim(SysUtils.GetEnvironmentVariable(Name));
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

function UniqueFilePath(const BaseNoExt, Ext: string): string;
var
  N: Integer;
begin
  Result := BaseNoExt + Ext;
  N := 2;
  while FileExists(Result) do
  begin
    Result := BaseNoExt + '_' + IntToStr(N) + Ext;
    Inc(N);
  end;
end;

function ClampI(V, Lo, Hi: Integer): Integer;
begin
  if V < Lo then Result := Lo
  else if V > Hi then Result := Hi
  else Result := V;
end;

function Slugify(const S: string): string;
var
  I: Integer;
  C: Char;
  T: string;
begin
  Result := '';
  T := LowerCase(Trim(S));
  for I := 1 to Length(T) do
  begin
    C := T[I];
    if (C in ['a'..'z', '0'..'9']) then Result := Result + C
    else if (C = ' ') or (C = '-') or (C = '_') then
      if (Result <> '') and (Result[Length(Result)] <> '_') then
        Result := Result + '_';
    if Length(Result) >= 28 then Break;
  end;
  while (Result <> '') and (Result[Length(Result)] = '_') do
    Delete(Result, Length(Result), 1);
  if Result = '' then Result := 'icon';
end;

function SaveBytesToFile(const Path: string; const Data: string): Boolean;
var
  FS: TFileStream;
  Dir: string;
begin
  Result := False;
  Dir := ExtractFileDir(ExpandFileName(Path));
  if Dir <> '' then ForceDirectories(Dir);
  if Length(Data) = 0 then Exit;
  FS := TFileStream.Create(Path, fmCreate);
  try
    FS.WriteBuffer(Data[1], Length(Data));
    Result := True;
  finally
    FS.Free;
  end;
end;

function FileBytesOf(const Path: string): Int64;
var
  FS: TFileStream;
begin
  Result := 0;
  if not FileExists(Path) then Exit;
  try
    FS := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
    try
      Result := FS.Size;
    finally
      FS.Free;
    end;
  except
    Result := 0;
  end;
end;

function CopyLocalFile(const Src, Dst: string): Boolean;
var
  FS, FD: TFileStream;
begin
  Result := False;
  try
    FS := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
    try
      FD := TFileStream.Create(Dst, fmCreate);
      try
        if FS.Size > 0 then FD.CopyFrom(FS, FS.Size);
        Result := FileExists(Dst);
      finally
        FD.Free;
      end;
    finally
      FS.Free;
    end;
  except
    Result := False;
  end;
end;

function JIIf(B: Boolean; const A, Z: string): string;
begin
  if B then Result := A else Result := Z;
end;

{ ---------- resolution ---------- }

function ResolveSDStudioExe: string;
var
  D, V: string;
begin
  D := EnvVal('ZICONSTUDIO_SDSTUDIO_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := EnvVal('ZSDSTUDIO_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := EnvVal('ZSTUDIO_SD_EXE');
  if (D <> '') and FileExists(D) then Exit(ExpandFileName(D));
  D := ExeDir;
  V := DriveRoot;
  Result := PickExisting([
    D + 'zSDStudio.exe',
    D + '..\zSDStudio.exe',
    D + '..\zSDCPP-LF\deploy\zSDStudio.exe',
    D + '..\..\zSDCPP-LF\deploy\zSDStudio.exe',
    V + 'zSDCPP-LF\deploy\zSDStudio.exe',
    V + 'zSDCPP-LF\bin\zSDStudio.exe',
    V + 'Z-Studio\zSDCPP-LF\deploy\zSDStudio.exe',
    EnvVal('LOCALAPPDATA') + '\zSDCPP-LF\zSDStudio.exe',
    EnvVal('ProgramFiles') + '\zSDCPP-LF\zSDStudio.exe'
  ]);
end;

function ResolveSDApiUrl: string;
var
  U: string;
begin
  U := EnvVal('ZICONSTUDIO_SD_API_URL');
  if U = '' then U := EnvVal('ZSDCPP_API_URL');
  if U = '' then U := EnvVal('Z_SD_API_URL');
  if U = '' then U := SDApiDefaultUrl;
  if (Pos('http://', LowerCase(U)) <> 1) and (Pos('https://', LowerCase(U)) <> 1) then
    U := 'http://' + U;
  while (Length(U) > 1) and (U[Length(U)] = '/') do
    Delete(U, Length(U), 1);
  Result := U;
end;

function ResolveSDApiToken: string;
begin
  Result := EnvVal('ZICONSTUDIO_SD_API_TOKEN');
  if Result = '' then Result := EnvVal('ZSDCPP_API_TOKEN');
end;

function ResolveSDBackend: string;
begin
  Result := LowerCase(EnvVal('ZICONSTUDIO_SD_BACKEND'));
  if Result = '' then Result := 'auto';
end;

function ResolveSDModelsDir: string;
var
  D: Char;
  Cand: string;

  function LooksLikeModelsRoot(const P: string): Boolean;
  var
    R: string;
  begin
    R := ExcludeTrailingPathDelimiter(Trim(P));
    Result := (R <> '') and DirectoryExists(R) and
      (DirectoryExists(IncludeTrailingPathDelimiter(R) + 'sd') or
       DirectoryExists(IncludeTrailingPathDelimiter(R) + 'flux1') or
       DirectoryExists(IncludeTrailingPathDelimiter(R) + 'image'));
  end;

begin
  Result := Trim(EnvVal('ZICONSTUDIO_SD_MODELS_DIR'));
  if Result = '' then Result := Trim(EnvVal('ZSDCPP_MODELS_DIR'));
  if Result = '' then Result := Trim(EnvVal('ZSD_MODELS_DIR'));
  if Result <> '' then
  begin
    Result := ExcludeTrailingPathDelimiter(Result);
    Exit;
  end;
  { Auto-detect a populated models root for auto-launched zSDStudio. The
    deploy\models folder next to zSDStudio.exe is often empty; real downloads
    usually live in <drive>:\SD_Models (auto-detected). }
  for D := 'C' to 'Z' do
  begin
    Cand := D + ':\SD_Models';
    if LooksLikeModelsRoot(Cand) then begin Result := Cand; Exit; end;
    Cand := D + ':\zSDCPP-LF\deploy\models';
    if LooksLikeModelsRoot(Cand) then begin Result := Cand; Exit; end;
    Cand := D + ':\zSDCPPStudio_Demo\Binary\models';
    if LooksLikeModelsRoot(Cand) then begin Result := Cand; Exit; end;
  end;
  Result := '';
end;

{ ---------- prompts ---------- }

function DefaultStylePhrase(const Style: string): string;
var
  S: string;
begin
  S := LowerCase(Trim(Style));
  if (S = 'glass') or (S = '玻璃') then
    Result := 'glassy translucent material, frosted glass highlights, icy blue and white tones, glossy 3D render, crisp hard edges'
  else if (S = 'neon') or (S = '霓虹') then
    Result := 'neon sign style, luminous electric cyan and magenta lines, vivid saturated colors, crisp glowing edges, modern app icon'
  else if (S = '3d') or (S = '立体') then
    Result := 'polished 3D render, glossy plastic and soft clay material, soft studio lighting, rich saturated colors, crisp clean edges'
  else
    Result := 'flat vector style, bold saturated colors, crisp hard edges, clean geometric shapes';
end;

function BuildSDIconPrompt(const Subject, Style: string): string;
var
  Subj, Phrase: string;
begin
  Subj := Trim(Subject);
  if Subj = '' then Subj := 'app icon';
  Phrase := DefaultStylePhrase(Style);
  { Keep instructions in English (all SD model CLIP/LLM encoders handle it reliably)
    and force a pure black backdrop so the chroma-key step can produce clean alpha.
    The wording was tuned against real z-image-turbo output on zSD Studio: a verbose
    "bright light-colored subject ... glowing" phrasing caused halo blobs, while this
    compact framing yields a centered, detailed icon on pure black. }
  Result := 'professional app icon of ' + Subj + ', ' + Phrase +
    ', single centered icon, one subject only, centered, symmetrical, bold clean silhouette, rich saturated colors, crisp hard edges, ' +
    'isolated on a pure solid black background (#000000), the icon fits inside the frame ' +
    'with generous margin, minimal professional software icon, high detail, ' +
    'no text, no letters, no numbers, no watermark, no signature, ' +
    'no shadow, no drop shadow, no outer glow, no halo, no gradient background, ' +
    'no border, no frame, no grid, no multiple icons';
end;

function BuildSDNegativePrompt(const Extra: string): string;
begin
  Result := 'text, letters, numbers, watermark, signature, logo text, caption, ' +
    'frame, border, badge, grid, icon set, multiple icons, multiple subjects, ' +
    'collage, split image, white background, gray background, gradient background, ' +
    'drop shadow, cast shadow, outer glow, halo, photo, realistic scene, ' +
    'noisy, blurry, jpeg artifacts, low contrast, dark subject, black subject, ' +
    'dim lighting, cropped, off-center, cut off edges';
  if Trim(Extra) <> '' then
    Result := Trim(Extra) + ', ' + Result;
end;

function DefaultStepsForModel(const Model: string): Integer;
var
  M: string;
begin
  M := LowerCase(Model);
  if Pos('z-image', M) > 0 then Result := 8
  else if (Pos('turbo', M) > 0) or (Pos('schnell', M) > 0) then Result := 4
  else if Pos('flux', M) > 0 then Result := 20
  else Result := 20;
end;

function DefaultCfgForModel(const Model: string): Double;
var
  M: string;
begin
  M := LowerCase(Model);
  if (Pos('turbo', M) > 0) or (Pos('schnell', M) > 0) or (Pos('flux', M) > 0) then
    Result := 1.0
  else Result := 7.0;
end;

procedure InitIconGenDefaults(var Opt: TIconGenOptions);
begin
  Opt.Prompt := Trim(Opt.Prompt);
  Opt.Style := Trim(Opt.Style);
  Opt.Model := Trim(Opt.Model);
  if Opt.Model = '' then Opt.Model := 'z-image-turbo';
  if Opt.Width <= 0 then Opt.Width := 512;
  if Opt.Height <= 0 then Opt.Height := 512;
  Opt.Width := ClampI(Opt.Width, 64, 2048);
  Opt.Height := ClampI(Opt.Height, 64, 2048);
  if Opt.Steps <= 0 then Opt.Steps := DefaultStepsForModel(Opt.Model);
  Opt.Steps := ClampI(Opt.Steps, 1, 150);
  if Opt.Cfg <= 0 then Opt.Cfg := DefaultCfgForModel(Opt.Model);
  if Opt.Seed = 0 then ; { keep explicit 0 }
  if Opt.Count <= 0 then Opt.Count := 1;
  Opt.Count := ClampI(Opt.Count, 1, 4);
  if Opt.TimeoutSec <= 0 then Opt.TimeoutSec := 300;
  if Trim(Opt.KeyColor) = '' then Opt.KeyColor := '#000000';
  if Opt.Tolerance < 0 then Opt.Tolerance := 16;
  Opt.Tolerance := ClampI(Opt.Tolerance, 0, 255);
  if Opt.Softness < 0 then Opt.Softness := 48;
  Opt.Softness := ClampI(Opt.Softness, 0, 255);
  Opt.KeyMode := LowerCase(Trim(Opt.KeyMode));
  if Opt.KeyMode = '' then Opt.KeyMode := 'edge';
  if Opt.KeyMode = 'border' then Opt.KeyMode := 'edge';
  if (Opt.KeyMode <> 'global') and (Opt.KeyMode <> 'edge') then Opt.KeyMode := 'edge';
  if Opt.IconSize < 0 then Opt.IconSize := 0;
  if Opt.IconSize > 1024 then Opt.IconSize := 1024;
  if Opt.ApiUrl = '' then Opt.ApiUrl := ResolveSDApiUrl;
  if Opt.ApiToken = '' then Opt.ApiToken := ResolveSDApiToken;
  if Opt.SdExe = '' then Opt.SdExe := ResolveSDStudioExe;
  if Opt.Backend = '' then Opt.Backend := ResolveSDBackend;
end;

{ ---------- chroma key ---------- }

function ParseKeyColor(const S: string; out R, G, B: Byte;
  out Rational: string): Boolean;
var
  T: string;
  V: Integer;
begin
  R := 0; G := 0; B := 0;
  Rational := '#000000';
  T := LowerCase(Trim(S));
  if (T = '') or (T = 'black') or (T = '黑') or (T = '黑色') then Exit(True);
  if T = 'white' then begin R := 255; G := 255; B := 255; Rational := '#FFFFFF'; Exit(True); end;
  if T[1] = '#' then Delete(T, 1, 1);
  if Length(T) = 3 then
    T := T[1] + T[1] + T[2] + T[2] + T[3] + T[3];
  if Length(T) <> 6 then Exit(False);
  if not TryStrToInt('$' + T, V) then Exit(False);
  R := (V shr 16) and $FF;
  G := (V shr 8) and $FF;
  B := V and $FF;
  Rational := '#' + IntToHex(R, 2) + IntToHex(G, 2) + IntToHex(B, 2);
  Result := True;
end;

function ColorDistance(R, G, B, KR, KG, KB: Integer): Integer;
var
  DR, DG, DB: Integer;
begin
  DR := Abs(R - KR);
  DG := Abs(G - KG);
  DB := Abs(B - KB);
  Result := Max(DR, Max(DG, DB));
end;

function ChromaKeyImage(const Src: TRgbaImage; const Color: string;
  Tolerance, Softness: Integer; Mode: string; Decontaminate: Boolean;
  out Stats: TChromaKeyStats): TRgbaImage;
var
  KR, KG, KB: Byte;
  Rat, M: string;
  Tol, Soft, NPix, I, X, Y, NX, NY, DX, DY, D, A0, KA, AN, NR, NG, NB: Integer;
  Core, Visited, Adjacent: TBytes;
  Queue: array of Integer;
  Head, Tail, Idx: Integer;
  R, G, B, A: Byte;
  K: Double;
begin
  Result := CloneRgbaImage(Src);
  if not ParseKeyColor(Color, KR, KG, KB, Rat) then
  begin
    KR := 0; KG := 0; KB := 0; Rat := '#000000';
  end;
  Tol := ClampI(Tolerance, 0, 255);
  Soft := ClampI(Softness, 0, 255);
  M := LowerCase(Trim(Mode));
  if M = 'border' then M := 'edge';
  if (M <> 'edge') then M := 'global';

  NPix := Src.Width * Src.Height;
  Stats.Width := Src.Width;
  Stats.Height := Src.Height;
  Stats.RemovedPixels := 0;
  Stats.SemiTransparentPixels := 0;
  Stats.KeptPixels := 0;
  Stats.Color := Rat;
  Stats.Tolerance := Tol;
  Stats.Softness := Soft;
  Stats.Mode := M;
  Stats.Decontaminate := Decontaminate;
  if NPix <= 0 then Exit;

  SetLength(Core, NPix);
  SetLength(Visited, NPix);
  SetLength(Adjacent, NPix);
  FillChar(Core[0], NPix, 0);
  FillChar(Visited[0], NPix, 0);
  FillChar(Adjacent[0], NPix, 0);

  if M = 'edge' then
  begin
    { Flood-fill near-background pixels connected to the image border. Enclosed dark
      holes inside the icon stay opaque in edge mode. }
    SetLength(Queue, NPix);
    Head := 0; Tail := 0;
    for I := 0 to NPix - 1 do
    begin
      X := I mod Src.Width;
      Y := I div Src.Width;
      if (X = 0) or (Y = 0) or (X = Src.Width - 1) or (Y = Src.Height - 1) then
      begin
        R := Src.Data[I * 4]; G := Src.Data[I * 4 + 1]; B := Src.Data[I * 4 + 2];
        D := ColorDistance(R, G, B, KR, KG, KB);
        if (D <= Tol) or (Src.Data[I * 4 + 3] = 0) then
        begin
          Core[I] := 1; Visited[I] := 1; Queue[Tail] := I; Inc(Tail);
        end;
      end;
    end;
    while Head < Tail do
    begin
      Idx := Queue[Head]; Inc(Head);
      X := Idx mod Src.Width; Y := Idx div Src.Width;
      for DX := -1 to 1 do
        for DY := -1 to 1 do
        begin
          if (DX = 0) and (DY = 0) then Continue;
          if (Abs(DX) + Abs(DY) <> 1) then Continue;
          NX := X + DX; NY := Y + DY;
          if (NX < 0) or (NY < 0) or (NX >= Src.Width) or (NY >= Src.Height) then Continue;
          I := NY * Src.Width + NX;
          if Visited[I] <> 0 then Continue;
          R := Src.Data[I * 4]; G := Src.Data[I * 4 + 1]; B := Src.Data[I * 4 + 2];
          D := ColorDistance(R, G, B, KR, KG, KB);
          if (D <= Tol) or (Src.Data[I * 4 + 3] = 0) then
          begin
            Core[I] := 1; Visited[I] := 1; Queue[Tail] := I; Inc(Tail);
          end;
        end;
    end;
    { Boundary pixels one step outside the flood core can be anti-aliased mixes. }
    for Y := 0 to Src.Height - 1 do
      for X := 0 to Src.Width - 1 do
      begin
        I := Y * Src.Width + X;
        if Core[I] <> 0 then Continue;
        for DX := -1 to 1 do
          for DY := -1 to 1 do
          begin
            if (DX = 0) and (DY = 0) then Continue;
            NX := X + DX; NY := Y + DY;
            if (NX < 0) or (NY < 0) or (NX >= Src.Width) or (NY >= Src.Height) then Continue;
            if Core[NY * Src.Width + NX] <> 0 then Adjacent[I] := 1;
          end;
      end;
  end;

  for I := 0 to NPix - 1 do
  begin
    R := Src.Data[I * 4]; G := Src.Data[I * 4 + 1]; B := Src.Data[I * 4 + 2];
    A := Src.Data[I * 4 + 3];
    D := ColorDistance(R, G, B, KR, KG, KB);
    KA := -1;
    if M = 'global' then
    begin
      if (D <= Tol) or (A = 0) then KA := 0
      else if (Soft > 0) and (D < Tol + Soft) then
        KA := ClampI(Round(255.0 * (D - Tol) / Soft), 0, 255)
      else KA := 255;
    end
    else
    begin
      if (Core[I] <> 0) or (A = 0) then KA := 0
      else if (Adjacent[I] <> 0) and (D <= Tol) then KA := 0
      else if (Adjacent[I] <> 0) and (Soft > 0) and (D < Tol + Soft) then
        KA := ClampI(Round(255.0 * (D - Tol) / Soft), 0, 255)
      else KA := 255;
    end;

    if KA <= 0 then
    begin
      Result.Data[I * 4] := 0;
      Result.Data[I * 4 + 1] := 0;
      Result.Data[I * 4 + 2] := 0;
      Result.Data[I * 4 + 3] := 0;
      Inc(Stats.RemovedPixels);
      Continue;
    end;

    if KA < 255 then
    begin
      { Un-mix the key color from anti-aliased edge pixels: C = a*F + (1-a)*B. }
      if Decontaminate then
      begin
        K := KA / 255.0;
        NR := ClampI(Round(KR + (Integer(R) - KR) / K), 0, 255);
        NG := ClampI(Round(KG + (Integer(G) - KG) / K), 0, 255);
        NB := ClampI(Round(KB + (Integer(B) - KB) / K), 0, 255);
        Result.Data[I * 4] := NR;
        Result.Data[I * 4 + 1] := NG;
        Result.Data[I * 4 + 2] := NB;
      end;
      AN := (KA * A) div 255;
      if AN <= 0 then
      begin
        Result.Data[I * 4] := 0;
        Result.Data[I * 4 + 1] := 0;
        Result.Data[I * 4 + 2] := 0;
        Result.Data[I * 4 + 3] := 0;
        Inc(Stats.RemovedPixels);
        Continue;
      end;
      Result.Data[I * 4 + 3] := AN;
      Inc(Stats.SemiTransparentPixels);
    end
    else
      Inc(Stats.KeptPixels);
  end;
end;

function ChromaKeyToolJSON(const Src, Dst, Color: string;
  Tolerance, Softness: Integer; Mode: string; Decontaminate: Boolean): string;
var
  InPath, OutPath, Dir, Base, Ext, Err, Rat, ColorUse: string;
  Img, OutImg: TRgbaImage;
  Stats: TChromaKeyStats;
  KR, KG, KB: Byte;
  Tol, Soft: Integer;
  M: string;
  Sz: Int64;
begin
  if Trim(Src) = '' then
    Exit('{"ok":false,"error":"source_required","errorCode":400}');
  InPath := ExpandFileName(Trim(Src));
  if not FileExists(InPath) then
    Exit('{"ok":false,"error":"source_not_found","errorCode":404,"source":"' + JE(Trim(Src)) + '"}');
  Tol := ClampI(Tolerance, 0, 255);
  if Tolerance < 0 then Tol := 16;
  Soft := ClampI(Softness, 0, 255);
  if Softness < 0 then Soft := 48;
  ColorUse := Trim(Color);
  if ColorUse = '' then ColorUse := '#000000';
  if not ParseKeyColor(ColorUse, KR, KG, KB, Rat) then
    Exit('{"ok":false,"error":"invalid_color","errorCode":400,"color":"' + JE(ColorUse) + '"}');
  M := LowerCase(Trim(Mode));
  if M = 'border' then M := 'edge';
  if (M <> 'global') and (M <> 'edge') then M := 'global';

  OutPath := Trim(Dst);
  if OutPath = '' then
  begin
    Dir := ExtractFileDir(InPath);
    Base := ChangeFileExt(ExtractFileName(InPath), '');
    OutPath := UniqueFilePath(IncludeTrailingPathDelimiter(Dir) + Base + '_transparent', '.png');
  end
  else
  begin
    OutPath := ExpandFileName(OutPath);
    if DirectoryExists(OutPath) or (OutPath[Length(OutPath)] in ['\', '/']) then
      OutPath := UniqueFilePath(IncludeTrailingPathDelimiter(OutPath) +
        ChangeFileExt(ExtractFileName(InPath), '') + '_transparent', '.png')
    else
    begin
      Ext := LowerCase(ExtractFileExt(OutPath));
      if Ext = '' then OutPath := OutPath + '.png'
      else if Ext <> '.png' then
        Exit('{"ok":false,"error":"png_output_required","errorCode":400,"message":"chroma-key output must be a .png with alpha channel"}');
    end;
  end;

  if not LoadImageFile(InPath, Img, Err) then
    Exit('{"ok":false,"error":"load_failed","errorCode":422,"source":"' + JE(InPath) +
      '","message":"' + JE(Err) + '"}');
  OutImg := ChromaKeyImage(Img, Rat, Tol, Soft, M, Decontaminate, Stats);
  if not SaveImageFile(OutPath, OutImg, 100, Err) then
    Exit('{"ok":false,"error":"save_failed","errorCode":500,"output":"' + JE(OutPath) +
      '","message":"' + JE(Err) + '"}');
  Sz := FileBytesOf(OutPath);
  Result := '{"ok":true,"action":"chroma_key","source":"' + JE(InPath) +
    '","output":"' + JE(OutPath) + '"' +
    ',"width":' + IntToStr(Stats.Width) + ',"height":' + IntToStr(Stats.Height) +
    ',"bytes":' + IntToStr(Sz) + ',"format":"PNG","hasAlpha":true' +
    ',"color":"' + JE(Stats.Color) + '"' +
    ',"tolerance":' + IntToStr(Stats.Tolerance) +
    ',"softness":' + IntToStr(Stats.Softness) +
    ',"mode":"' + JE(Stats.Mode) + '"' +
    ',"decontaminate":' + JB(Stats.Decontaminate) +
    ',"removedPixels":' + IntToStr(Stats.RemovedPixels) +
    ',"semiTransparentPixels":' + IntToStr(Stats.SemiTransparentPixels) +
    ',"keptPixels":' + IntToStr(Stats.KeptPixels) + '}';
end;

function ChromaKeySelfcheckJSON: string;
var
  Img, OutImg: TRgbaImage;
  Stats: TChromaKeyStats;
  I: Integer;
  Ok: Boolean;
begin
  { 8x8 pure black canvas with a 4x4 white square in the center plus a soft-gray
    boundary pixel; global key must make corners transparent and keep the center opaque. }
  Img := MakeRgbaImage(8, 8);
  for I := 0 to 63 do
  begin
    Img.Data[I * 4] := 0; Img.Data[I * 4 + 1] := 0; Img.Data[I * 4 + 2] := 0; Img.Data[I * 4 + 3] := 255;
  end;
  for I := 0 to 3 do
  begin
    Img.Data[((3) * 8 + 2 + I) * 4] := 255; Img.Data[((3) * 8 + 2 + I) * 4 + 1] := 255; Img.Data[((3) * 8 + 2 + I) * 4 + 2] := 255;
    Img.Data[((4) * 8 + 2 + I) * 4] := 255; Img.Data[((4) * 8 + 2 + I) * 4 + 1] := 255; Img.Data[((4) * 8 + 2 + I) * 4 + 2] := 255;
  end;
  for I := 0 to 3 do
  begin
    Img.Data[((I + 2) * 8 + 5) * 4] := 40; Img.Data[((I + 2) * 8 + 5) * 4 + 1] := 40; Img.Data[((I + 2) * 8 + 5) * 4 + 2] := 40;
  end;
  OutImg := ChromaKeyImage(Img, '#000000', 16, 48, 'global', True, Stats);
  Ok := (OutImg.Data[(0) * 4 + 3] = 0) and
        (OutImg.Data[(7 * 8 + 7) * 4 + 3] = 0) and
        (OutImg.Data[(3 * 8 + 3) * 4 + 3] = 255) and
        (OutImg.Data[(3 * 8 + 3) * 4] = 255) and
        (OutImg.Data[(5 * 8 + 5) * 4 + 3] > 0) and
        (OutImg.Data[(5 * 8 + 5) * 4 + 3] < 255) and
        (Stats.RemovedPixels > 0) and (Stats.SemiTransparentPixels > 0);
  Result := '{"ok":' + JB(Ok) + ',"check":"chroma_key_pipeline","status":"' +
    JIIf(Ok, 'PASS', 'FAIL') + '","removedPixels":' + IntToStr(Stats.RemovedPixels) +
    ',"semiTransparentPixels":' + IntToStr(Stats.SemiTransparentPixels) + '}';
end;

{ ---------- HTTP ---------- }

function NormalizeApiUrl(const Url: string): string;
var
  U: string;
begin
  U := Trim(Url);
  if U = '' then U := SDApiDefaultUrl;
  if (Pos('http://', LowerCase(U)) <> 1) and (Pos('https://', LowerCase(U)) <> 1) then
    U := 'http://' + U;
  while (Length(U) > 1) and (U[Length(U)] = '/') do
    Delete(U, Length(U), 1);
  Result := U;
end;

function SDHttp(const Method, Url, Token, Body: string; TimeoutMs: Integer;
  out Status: Integer; out Resp, Err: string): Boolean;
var
  Client: TFPHTTPClient;
  MS: TMemoryStream;
  SendBody: string;
begin
  Result := False;
  Status := 0;
  Resp := '';
  Err := '';
  Client := TFPHTTPClient.Create(nil);
  MS := TMemoryStream.Create;
  try
    try
      Client.ConnectTimeout := 2000;
      if TimeoutMs > 0 then Client.IOTimeout := TimeoutMs
      else Client.IOTimeout := 8000;
      Client.AddHeader('Accept', 'application/json');
      Client.AddHeader('User-Agent', SDHttpUserAgent);
      if Token <> '' then
      begin
        Client.AddHeader('Authorization', 'Bearer ' + Token);
        Client.AddHeader('X-API-Key', Token);
      end;
      if UpperCase(Method) = 'POST' then
      begin
        if Body = '' then SendBody := '{}' else SendBody := Body;
        Client.AddHeader('Content-Type', 'application/json');
        if Length(SendBody) > 0 then MS.WriteBuffer(SendBody[1], Length(SendBody));
        MS.Position := 0;
        Client.RequestBody := MS;
        Resp := Client.Post(Url);
      end
      else
        Resp := Client.Get(Url);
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

function SDDownload(const Url, Token: string; TimeoutMs: Integer;
  out Status: Integer; out Data, Err: string): Boolean;
var
  Client: TFPHTTPClient;
  MS: TMemoryStream;
  N: Int64;
begin
  Result := False;
  Status := 0;
  Data := '';
  Err := '';
  Client := TFPHTTPClient.Create(nil);
  MS := TMemoryStream.Create;
  try
    try
      Client.ConnectTimeout := 3000;
      if TimeoutMs > 0 then Client.IOTimeout := TimeoutMs else Client.IOTimeout := 60000;
      Client.AddHeader('User-Agent', SDHttpUserAgent);
      if Token <> '' then
      begin
        Client.AddHeader('Authorization', 'Bearer ' + Token);
        Client.AddHeader('X-API-Key', Token);
      end;
      Client.Get(Url, MS);
      Status := Client.ResponseStatusCode;
      N := MS.Size;
      SetLength(Data, N);
      if N > 0 then
      begin
        MS.Position := 0;
        MS.ReadBuffer(Data[1], N);
      end;
      Result := (Status >= 200) and (Status < 300) and (N > 0);
      if not Result then Err := 'http_status_' + IntToStr(Status);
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

function JGetStr(Obj: TJSONObject; const Key, Def: string): string;
var
  D: TJSONData;
begin
  Result := Def;
  if Obj = nil then Exit;
  D := Obj.Find(Key);
  if (D <> nil) and (D.JSONType = jtString) then Result := D.AsString;
end;

function JGetInt(Obj: TJSONObject; const Key: string; Def: Int64): Int64;
var
  D: TJSONData;
begin
  Result := Def;
  if Obj = nil then Exit;
  D := Obj.Find(Key);
  if D = nil then Exit;
  if D.JSONType = jtNumber then Result := D.AsInt64
  else if D.JSONType = jtString then
    Result := StrToInt64Def(Trim(D.AsString), Def);
end;

function JGetBool(Obj: TJSONObject; const Key: string; Def: Boolean): Boolean;
var
  D: TJSONData;
begin
  Result := Def;
  if Obj = nil then Exit;
  D := Obj.Find(Key);
  if (D <> nil) and (D.JSONType = jtBoolean) then Result := D.AsBoolean;
end;

function JGetFloat(Obj: TJSONObject; const Key: string; Def: Double): Double;
var
  D: TJSONData;
begin
  Result := Def;
  if Obj = nil then Exit;
  D := Obj.Find(Key);
  if (D <> nil) and (D.JSONType = jtNumber) then Result := D.AsFloat;
end;

function ParseJsonObj(const Text: string; out Obj: TJSONObject;
  out Err: string): Boolean;
var
  Data: TJSONData;
begin
  Result := False;
  Obj := nil;
  Err := '';
  try
    Data := GetJSON(Text);
    if (Data = nil) or (Data.JSONType <> jtObject) then
    begin
      if Data <> nil then Data.Free;
      Err := 'json_not_object';
      Exit;
    end;
    Obj := TJSONObject(Data);
    Result := True;
  except
    on E: Exception do
    begin
      Err := 'json_parse_error: ' + E.Message;
      Obj := nil;
    end;
  end;
end;

function SDProbeHealth(const ApiUrl, Token: string; TimeoutMs: Integer;
  out HealthJSON, Err: string): Boolean;
var
  Url: string;
  Status: Integer;
  Resp, HttpErr: string;
  Obj: TJSONObject;
  ParseErr: string;
  OkFlag: Boolean;
begin
  Result := False;
  HealthJSON := '';
  Err := '';
  Url := NormalizeApiUrl(ApiUrl) + '/health';
  if not SDHttp('GET', Url, Token, '', TimeoutMs, Status, Resp, HttpErr) then
  begin
    Err := HttpErr;
    Exit;
  end;
  if (Status < 200) or (Status >= 300) then
  begin
    Err := 'http_status_' + IntToStr(Status);
    Exit;
  end;
  if not ParseJsonObj(Resp, Obj, ParseErr) then
  begin
    Err := ParseErr;
    Exit;
  end;
  try
    OkFlag := JGetBool(Obj, 'ok', False);
    HealthJSON := Resp;
    Result := OkFlag;
    if not OkFlag then Err := 'health_ok_false';
  finally
    Obj.Free;
  end;
end;

procedure UrlHostPort(const Url: string; out Host: string; out Port: Integer);
var
  T, Tail: string;
  P: Integer;
begin
  Host := '127.0.0.1';
  Port := 8795;
  T := NormalizeApiUrl(Url);
  P := Pos('://', T);
  if P > 0 then T := Copy(T, P + 3, MaxInt);
  P := Pos('/', T);
  if P > 0 then T := Copy(T, 1, P - 1);
  P := Pos(':', T);
  if P > 0 then
  begin
    Tail := Copy(T, P + 1, MaxInt);
    T := Copy(T, 1, P - 1);
    if TryStrToInt(Tail, P) and (P > 0) and (P <= 65535) then Port := P;
  end;
  if Trim(T) <> '' then Host := T;
end;

function SDReadBootError(const ExePath: string): string;
var
  P, S: string;
  F: TFileStream;
  N: Int64;
begin
  Result := '';
  P := IncludeTrailingPathDelimiter(ExtractFileDir(ExePath)) + 'zSDStudio_boot_error.txt';
  if not FileExists(P) then Exit;
  try
    F := TFileStream.Create(P, fmOpenRead or fmShareDenyNone);
    try
      N := F.Size;
      if N > 600 then N := 600;
      SetLength(S, N);
      if N > 0 then F.ReadBuffer(S[1], N);
    finally
      F.Free;
    end;
    Result := Trim(StringReplace(S, #13#10, ' | ', [rfReplaceAll]));
  except
    Result := '';
  end;
end;

{$IFDEF MSWINDOWS}
function SpawnDetached(const Exe: string; const Args: array of string;
  const WorkDir: string): Boolean;
var
  Cmd, Arg: string;
  I: Integer;
  SI: Windows.TStartupInfoW;
  PI: Windows.TProcessInformation;
  WCmd, WDir: UnicodeString;
begin
  Cmd := '"' + Exe + '"';
  for I := Low(Args) to High(Args) do
  begin
    Arg := Args[I];
    if (Arg = '') or (Pos(' ', Arg) > 0) then Arg := '"' + Arg + '"';
    Cmd := Cmd + ' ' + Arg;
  end;
  WCmd := UTF8Decode(Cmd);
  WDir := UTF8Decode(WorkDir);
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  SI.dwFlags := Windows.STARTF_USESHOWWINDOW;
  SI.wShowWindow := Windows.SW_HIDE;
  { bInheritHandles=False is essential: otherwise the auto-launched server
    inherits a caller's stdout pipe (e.g. PowerShell capture / CI) and the
    caller's pipeline appears to hang until zSDStudio exits. }
  Result := Windows.CreateProcessW(nil, PWideChar(WCmd), nil, nil, False,
    Windows.CREATE_NEW_PROCESS_GROUP or Windows.CREATE_NO_WINDOW, nil,
    PWideChar(WDir), SI, PI);
  if Result then
  begin
    Windows.CloseHandle(PI.hProcess);
    Windows.CloseHandle(PI.hThread);
  end;
end;
{$ELSE}
function SpawnDetached(const Exe: string; const Args: array of string;
  const WorkDir: string): Boolean;
var
  P: TProcess;
  I: Integer;
begin
  Result := False;
  P := TProcess.Create(nil);
  try
    P.Executable := Exe;
    P.CurrentDirectory := WorkDir;
    for I := Low(Args) to High(Args) do P.Parameters.Add(Args[I]);
    P.Options := [poNoConsole];
    try
      P.Execute;
      Result := True;
    except
      Result := False;
    end;
  finally
    P.Free;
  end;
end;
{$ENDIF}

function SDEnsureService(const ApiUrl, Token, ExePath, Backend: string;
  AutoStart: Boolean; out AutoStarted: Boolean; out HealthJSON, Err: string): Boolean;
var
  ProbeErr, Host, BootErr, ModelsDir: string;
  Port, I, Elapsed, ArgN: Integer;
  Exe: string;
  BackendUse: string;
  Args: array of string;

  procedure AddArg(const S: string);
  begin
    SetLength(Args, ArgN + 1);
    Args[ArgN] := S;
    Inc(ArgN);
  end;

begin
  AutoStarted := False;
  HealthJSON := '';
  Err := '';
  if SDProbeHealth(ApiUrl, Token, 900, HealthJSON, ProbeErr) then
    Exit(True);
  if not AutoStart then
  begin
    Err := 'sd_service_unavailable: ' + ProbeErr;
    Exit(False);
  end;
  Exe := Trim(ExePath);
  if (Exe = '') or (not FileExists(Exe)) then
  begin
    Err := 'sd_service_unavailable: ' + ProbeErr + '; zSDStudio.exe not found (set ZICONSTUDIO_SDSTUDIO_EXE)';
    Exit(False);
  end;
  if EnvVal('ZSDCPP_API_DISABLED') = '1' then
  begin
    Err := 'sd_service_unavailable: ZSDCPP_API_DISABLED=1';
    Exit(False);
  end;
  UrlHostPort(ApiUrl, Host, Port);
  BackendUse := Trim(Backend);
  if BackendUse = '' then BackendUse := 'auto';
  ArgN := 0;
  AddArg('--api-only');
  AddArg('--api-host=' + Host);
  AddArg('--api-port=' + IntToStr(Port));
  AddArg('--backend=' + BackendUse);
  ModelsDir := ResolveSDModelsDir;
  if ModelsDir <> '' then AddArg('--models=' + ModelsDir);
  if not SpawnDetached(Exe, Args, ExtractFileDir(Exe)) then
  begin
    Err := 'sd_autostart_failed: CreateProcess failed for ' + Exe;
    Exit(False);
  end;
  AutoStarted := True;
  { zSDStudio binds its API quickly; worker pool can load models in background. }
  Elapsed := 0;
  for I := 1 to 60 do
  begin
    Sleep(500);
    Inc(Elapsed, 500);
    if SDProbeHealth(ApiUrl, Token, 700, HealthJSON, ProbeErr) then
      Exit(True);
    if Elapsed >= 30000 then Break;
  end;
  BootErr := SDReadBootError(Exe);
  Err := 'sd_service_unavailable: auto-started zSDStudio but ' + NormalizeApiUrl(ApiUrl) +
    ' did not become ready (' + ProbeErr + ')';
  if BootErr <> '' then Err := Err + '; boot_error: ' + BootErr;
  Result := False;
end;

function SDStatusJSON(const ExePath, ApiUrl, Token, Backend: string;
  TimeoutMs: Integer): string;
var
  Url, Health, Err, BackendUse: string;
  Reachable: Boolean;
  HealthPart, ModelsPart, StylesPart: string;
  I: Integer;
begin
  Url := NormalizeApiUrl(ApiUrl);
  BackendUse := Trim(Backend);
  if BackendUse = '' then BackendUse := 'auto';
  if TimeoutMs <= 0 then TimeoutMs := 1200;
  Reachable := SDProbeHealth(Url, Token, TimeoutMs, Health, Err);
  if Reachable and (Trim(Health) <> '') then HealthPart := Trim(Health) else HealthPart := 'null';
  ModelsPart := '';
  for I := Low(SDModelPresets) to High(SDModelPresets) do
  begin
    if ModelsPart <> '' then ModelsPart := ModelsPart + ',';
    ModelsPart := ModelsPart + '"' + JE(SDModelPresets[I]) + '"';
  end;
  StylesPart := '';
  for I := Low(SDStylePresets) to High(SDStylePresets) do
  begin
    if StylesPart <> '' then StylesPart := StylesPart + ',';
    StylesPart := StylesPart + '"' + JE(SDStylePresets[I]) + '"';
  end;
  Result := '{"ok":true,"action":"sd_status","service":"zSD Studio (zSDCPP-LF / stable-diffusion.cpp)"' +
    ',"reachable":' + JB(Reachable) + ',"health":' + HealthPart +
    ',"error":"' + JE(Err) + '"' +
    ',"exe":"' + JE(Trim(ExePath)) + '"' +
    ',"exeExists":' + JB((Trim(ExePath) <> '') and FileExists(Trim(ExePath))) +
    ',"apiUrl":"' + JE(Url) + '"' +
    ',"apiTokenConfigured":' + JB(Trim(Token) <> '') +
    ',"backend":"' + JE(BackendUse) + '"' +
    ',"autoStartSupported":' + JB((Trim(ExePath) <> '') and FileExists(Trim(ExePath))) +
    ',"launchExample":"zSDStudio.exe --api-only --backend=auto"' +
    ',"modelsDir":"' + JE(ResolveSDModelsDir) + '"' +
    ',"models":[' + ModelsPart + ']' +
    ',"styles":[' + StylesPart + ']' +
    ',"keyColorDefault":"#000000","toleranceDefault":16,"softnessDefault":48' +
    ',"promptTemplate":"flat app icon of <subject>, pure solid black background (#000000), single centered icon, bright high-contrast subject, clean silhouette, no text, no shadow, generous margin"}' ;
end;

{ ---------- icon generation ---------- }

function BuildJobJSON(const Opt: TIconGenOptions; const Prompt, Negative: string): string;
begin
  Result := '{"prompt":"' + JE(Prompt) + '"' +
    ',"negative_prompt":"' + JE(Negative) + '"' +
    ',"model":"' + JE(Opt.Model) + '"' +
    ',"width":' + IntToStr(Opt.Width) +
    ',"height":' + IntToStr(Opt.Height) +
    ',"steps":' + IntToStr(Opt.Steps) +
    ',"cfg_scale":' + JNum(Opt.Cfg) +
    ',"seed":' + IntToStr(Opt.Seed) +
    ',"count":' + IntToStr(Opt.Count);
  if Trim(Opt.Sampler) <> '' then Result := Result + ',"sampler":"' + JE(Trim(Opt.Sampler)) + '"';
  if Trim(Opt.Scheduler) <> '' then Result := Result + ',"scheduler":"' + JE(Trim(Opt.Scheduler)) + '"';
  if Opt.TimeoutSec > 0 then
    Result := Result + ',"job_timeout_seconds":' + IntToStr(Opt.TimeoutSec);
  Result := Result + '}';
end;

function ErrorJSON(const Code, Message: string; ErrorCode: Integer;
  const ExtraFields: string = ''): string;
begin
  Result := '{"ok":false,"error":"' + JE(Code) + '","errorCode":' + IntToStr(ErrorCode);
  if Trim(Message) <> '' then Result := Result + ',"message":"' + JE(Message) + '"';
  if Trim(ExtraFields) <> '' then Result := Result + ',' + ExtraFields;
  Result := Result + '}';
end;

function SDGenerateIconJSON(const Opt: TIconGenOptions): string;
var
  O: TIconGenOptions;
  Prompt, Negative, ApiUrl, Err, Health, Resp, ParseErr, HttpErr: string;
  HttpStatus, I, Polls: Integer;
  AutoStarted, ServiceReady: Boolean;
  JobObj, SnapObj: TJSONObject;
  JobId, Status, JobError, JobModel, JobBackend, JobDevice, StateText: string;
  DownloadUrl, ImagePath: string;
  ImagesCount, SeedUsed, JobN: Int64;
  ElapsedMs: Double;
  OutDir, OutPath, RawPath, BaseName, Stamp, KeyRational: string;
  RawData: string;
  RawImg, KeyedImg, FinalImg: TRgbaImage;
  Stats: TChromaKeyStats;
  HadStats: Boolean;
  OutW, OutH: Integer;
  OutBytes: Int64;
  TickStart: TDateTime;
  Terminated: Boolean;
  CancelStatus: Integer;
  CancelResp, CancelErr: string;
  Extra: string;
  KR, KG, KB: Byte;
  LocalOK: Boolean;
begin
  O := Opt;
  InitIconGenDefaults(O);
  if O.Prompt = '' then
    Exit(ErrorJSON('prompt_required', 'prompt (icon subject) is required', 400));
  if not ParseKeyColor(O.KeyColor, KR, KG, KB, KeyRational) then
    Exit(ErrorJSON('invalid_color', 'key color must be #RRGGBB or black/white', 400));
  ApiUrl := NormalizeApiUrl(O.ApiUrl);
  Prompt := BuildSDIconPrompt(O.Prompt, O.Style);
  Negative := BuildSDNegativePrompt(O.NegativePrompt);

  ServiceReady := SDEnsureService(ApiUrl, O.ApiToken, O.SdExe, O.Backend,
    O.AutoStart, AutoStarted, Health, Err);
  if not ServiceReady then
    Exit('{"ok":false,"error":"sd_service_unavailable","errorCode":503' +
      ',"message":"' + JE(Err) + '"' +
      ',"apiUrl":"' + JE(ApiUrl) + '"' +
      ',"exe":"' + JE(O.SdExe) + '"' +
      ',"autoStart":' + JB(O.AutoStart) +
      ',"hint":"Start zSD Studio API: zSDStudio.exe --api-only --backend=auto (or set ZICONSTUDIO_SD_API_URL / ZICONSTUDIO_SDSTUDIO_EXE)"}');

  if not SDHttp('POST', ApiUrl + '/v1/jobs', O.ApiToken, BuildJobJSON(O, Prompt, Negative),
    20000, HttpStatus, Resp, HttpErr) then
    Exit('{"ok":false,"error":"sd_request_failed","errorCode":502,"message":"' + JE(HttpErr) +
      '","apiUrl":"' + JE(ApiUrl) + '","prompt":"' + JE(Prompt) + '"}');
  if (HttpStatus < 200) or (HttpStatus >= 300) then
  begin
    Extra := '"apiUrl":"' + JE(ApiUrl) + '","httpStatus":' + IntToStr(HttpStatus) +
      ',"response":"' + JE(Copy(Resp, 1, 600)) + '"';
    Exit(ErrorJSON('sd_job_rejected', 'zSD Studio rejected the job (HTTP ' + IntToStr(HttpStatus) + ')', 502, Extra));
  end;
  if not ParseJsonObj(Resp, JobObj, ParseErr) then
    Exit(ErrorJSON('sd_invalid_response', ParseErr, 502, '"response":"' + JE(Copy(Resp, 1, 300)) + '"'));
  try
    JobId := JGetStr(JobObj, 'id', '');
    if JobId = '' then
      JobId := IntToStr(JGetInt(JobObj, 'job_id', 0));
    Status := JGetStr(JobObj, 'status', '');
    if JobId = '' then
      Exit(ErrorJSON('sd_invalid_response', 'zSD Studio response has no job id', 502,
        '"response":"' + JE(Copy(Resp, 1, 300)) + '"'));
  finally
    JobObj.Free;
  end;

  TickStart := Now;
  Polls := 0;
  Terminated := False;
  SnapObj := nil;
  while True do
  begin
    Inc(Polls);
    if not SDHttp('GET', ApiUrl + '/v1/jobs/' + JobId, O.ApiToken, '', 10000,
      HttpStatus, Resp, HttpErr) then
      ; { transient poll error: retry until overall timeout }
    if (HttpStatus >= 200) and (HttpStatus < 300) then
    begin
      if ParseJsonObj(Resp, JobObj, ParseErr) then
      begin
        Status := LowerCase(JGetStr(JobObj, 'status', ''));
        if (Status = 'completed') or (Status = 'failed') or (Status = 'cancelled') or (Status = 'canceled') or (Status = 'error') then
        begin
          SnapObj := JobObj;
          Terminated := True;
          Break;
        end;
        JobObj.Free;
      end;
    end;
    if (Now - TickStart) * 86400.0 >= O.TimeoutSec then Break;
    Sleep(600);
  end;

  if not Terminated then
  begin
    { Best-effort cancel so the worker slot is not wasted. }
    SDHttp('POST', ApiUrl + '/v1/jobs/' + JobId + '/cancel', O.ApiToken, '{}', 4000,
      CancelStatus, CancelResp, CancelErr);
    Exit('{"ok":false,"error":"sd_timeout","errorCode":504' +
      ',"message":"diffusion job did not finish within ' + IntToStr(O.TimeoutSec) + ' seconds"' +
      ',"jobId":"' + JE(JobId) + '","apiUrl":"' + JE(ApiUrl) + '"' +
      ',"prompt":"' + JE(Prompt) + '","autoStarted":' + JB(AutoStarted) + '}');
  end;

  try
    if SnapObj = nil then
      Exit('{"ok":false,"error":"sd_invalid_response","errorCode":502,"jobId":"' + JE(JobId) + '"}');
    Status := LowerCase(JGetStr(SnapObj, 'status', ''));
    JobError := JGetStr(SnapObj, 'error', '');
    StateText := JGetStr(SnapObj, 'state_text', '');
    JobModel := JGetStr(SnapObj, 'model', O.Model);
    JobBackend := JGetStr(SnapObj, 'backend', '');
    JobDevice := JGetStr(SnapObj, 'device', '');
    SeedUsed := JGetInt(SnapObj, 'seed', O.Seed);
    JobN := JGetInt(SnapObj, 'job_id', 0);
    ElapsedMs := JGetFloat(SnapObj, 'elapsed_ms', 0);
    if (Status <> 'completed') then
    begin
      if JobError = '' then JobError := StateText;
      if JobError = '' then JobError := 'zSD Studio job ended with status ' + Status;
      Exit(ErrorJSON('sd_job_failed', JobError, 502,
        '"jobId":"' + JE(JobId) + '","jobStatus":"' + JE(Status) + '","prompt":"' + JE(Prompt) +
        '","model":"' + JE(JobModel) + '","apiUrl":"' + JE(ApiUrl) +
        '","autoStarted":' + JB(AutoStarted)));
    end;
    ImagesCount := 0;
    ImagePath := '';
    DownloadUrl := '';
    if (SnapObj.Find('images') <> nil) and (SnapObj.Find('images').JSONType = jtArray) then
    begin
      ImagesCount := TJSONArray(SnapObj.Find('images')).Count;
      if ImagesCount > 0 then
      begin
        if TJSONArray(SnapObj.Find('images')).Items[0].JSONType = jtObject then
        begin
          ImagePath := JGetStr(TJSONObject(TJSONArray(SnapObj.Find('images')).Items[0]), 'path', '');
          DownloadUrl := JGetStr(TJSONObject(TJSONArray(SnapObj.Find('images')).Items[0]), 'download_url', '');
        end;
        if DownloadUrl = '' then DownloadUrl := '/v1/jobs/' + JobId + '/images/0';
        DownloadUrl := StringReplace(DownloadUrl, '\', '/', [rfReplaceAll]);
        if Copy(DownloadUrl, 1, 1) = '/' then
          DownloadUrl := ApiUrl + DownloadUrl
        else if (Pos('http://', LowerCase(DownloadUrl)) <> 1) and
                (Pos('https://', LowerCase(DownloadUrl)) <> 1) then
          DownloadUrl := ApiUrl + '/' + DownloadUrl;
      end;
    end;
    if ImagesCount <= 0 then
      Exit(ErrorJSON('sd_no_images', 'zSD Studio completed without images', 502,
        '"jobId":"' + JE(JobId) + '","prompt":"' + JE(Prompt) + '"'));

    { Output / raw path planning }
    if Trim(O.OutFile) <> '' then
    begin
      OutPath := ExpandFileName(Trim(O.OutFile));
      if DirectoryExists(OutPath) then
      begin
        OutDir := OutPath;
        OutPath := '';
      end;
    end
    else OutPath := '';
    if Trim(O.OutDir) <> '' then OutDir := ExpandFileName(Trim(O.OutDir))
    else if OutDir = '' then OutDir := IncludeTrailingPathDelimiter(ExeDir) + 'output';
    ForceDirectories(OutDir);
    Stamp := FormatDateTime('yyyymmdd_hhnnss', Now);
    if Trim(O.BaseName) <> '' then BaseName := Slugify(O.BaseName)
    else BaseName := 'icon_' + Slugify(O.Prompt) + '_' + Stamp;
    if OutPath = '' then
      OutPath := UniqueFilePath(IncludeTrailingPathDelimiter(OutDir) + BaseName, '.png')
    else
    begin
      if LowerCase(ExtractFileExt(OutPath)) = '' then OutPath := OutPath + '.png';
      if LowerCase(ExtractFileExt(OutPath)) <> '.png' then
        Exit(ErrorJSON('png_output_required', 'AI icon output must be a .png file', 400));
    end;

    if O.AutoTransparent then
    begin
      if O.KeepRaw then
        RawPath := UniqueFilePath(IncludeTrailingPathDelimiter(OutDir) + BaseName + '_raw', '.png')
      else
        RawPath := UniqueFilePath(IncludeTrailingPathDelimiter(OutDir) + BaseName + '_rawtmp', '.png');
    end
    else
      RawPath := OutPath;

    LocalOK := SDDownload(DownloadUrl, O.ApiToken, 60000, HttpStatus, RawData, Err);
    if not LocalOK then
    begin
      { fallback: local path when the service runs on the same machine }
      if (ImagePath <> '') and FileExists(ImagePath) and CopyLocalFile(ImagePath, RawPath) then
        LocalOK := True
      else
        Exit(ErrorJSON('sd_download_failed', 'cannot download generated image: ' + Err, 502,
          '"jobId":"' + JE(JobId) + '","downloadUrl":"' + JE(DownloadUrl) + '"'));
    end
    else if not SaveBytesToFile(RawPath, RawData) then
      Exit(ErrorJSON('sd_save_failed', 'cannot write downloaded image to ' + RawPath, 500,
        '"jobId":"' + JE(JobId) + '"'));

    HadStats := False;
    OutW := 0; OutH := 0;
    if O.AutoTransparent then
    begin
      if not LoadImageFile(RawPath, RawImg, Err) then
        Exit(ErrorJSON('sd_decode_failed', 'cannot decode generated image: ' + Err, 500,
          '"jobId":"' + JE(JobId) + '","rawPath":"' + JE(RawPath) + '"'));
      KeyedImg := ChromaKeyImage(RawImg, O.KeyColor, O.Tolerance, O.Softness, O.KeyMode, O.Decontaminate, Stats);
      HadStats := True;
      if O.IconSize > 0 then
        FinalImg := FitSquareImage(KeyedImg, O.IconSize, 'fit')
      else
        FinalImg := KeyedImg;
      if not SaveImageFile(OutPath, FinalImg, 100, Err) then
        Exit(ErrorJSON('sd_save_failed', 'cannot save transparent icon: ' + Err, 500,
          '"jobId":"' + JE(JobId) + '","output":"' + JE(OutPath) + '"'));
      OutW := FinalImg.Width; OutH := FinalImg.Height;
      if not O.KeepRaw then
        try SysUtils.DeleteFile(RawPath); except end;
    end
    else
    begin
      if TryReadImageSize(OutPath, OutW, OutH) then ;
    end;
    OutBytes := FileBytesOf(OutPath);

    Extra := '"prompt":"' + JE(Prompt) + '","negativePrompt":"' + JE(Negative) + '"' +
      ',"subject":"' + JE(O.Prompt) + '","style":"' + JE(O.Style) + '"' +
      ',"job":{"id":"' + JE(JobId) + '","job_id":' + IntToStr(JobN) + ',"status":"completed"' +
      ',"model":"' + JE(JobModel) + '","seed":' + IntToStr(SeedUsed) +
      ',"elapsedMs":' + JNum(ElapsedMs) + ',"backend":"' + JE(JobBackend) +
      '","device":"' + JE(JobDevice) + '","polls":' + IntToStr(Polls) +
      ',"imageCount":' + IntToStr(ImagesCount) + '}' +
      ',"service":{"url":"' + JE(ApiUrl) + '","autoStarted":' + JB(AutoStarted) +
      ',"exe":"' + JE(O.SdExe) + '"}';
    if HadStats then
      Extra := Extra + ',"transparent":true,"key":{"color":"' + JE(Stats.Color) +
        '","tolerance":' + IntToStr(Stats.Tolerance) + ',"softness":' + IntToStr(Stats.Softness) +
        ',"mode":"' + JE(Stats.Mode) + '","decontaminate":' + JB(Stats.Decontaminate) +
        ',"removedPixels":' + IntToStr(Stats.RemovedPixels) +
        ',"semiTransparentPixels":' + IntToStr(Stats.SemiTransparentPixels) +
        ',"keptPixels":' + IntToStr(Stats.KeptPixels) + '}'
    else
      Extra := Extra + ',"transparent":false,"key":null';
    if O.KeepRaw and O.AutoTransparent then
      Extra := Extra + ',"rawPath":"' + JE(RawPath) + '"';
    Extra := Extra + ',"output":{"path":"' + JE(OutPath) + '","width":' + IntToStr(OutW) +
      ',"height":' + IntToStr(OutH) + ',"bytes":' + IntToStr(OutBytes) +
      ',"format":"PNG","iconSize":' + IntToStr(O.IconSize) + '}';
    Result := '{"ok":true,"action":"generate_icon","tool":"sd_generate_icon",' + Extra + '}';
  finally
    if SnapObj <> nil then SnapObj.Free;
  end;
end;

end.
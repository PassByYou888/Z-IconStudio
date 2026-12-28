{ Z-IconStudio imaging core: RGBA buffer, common image codecs and ICO compiler.
  Pure FCL (FPImage) implementation shared by the LCL workbench, CLI and MCP.
  Supported read: ICO, PNG, JPG/JPEG, BMP, GIF, TGA, TIF/TIFF (SVG metadata only in scan).
  Supported write: ICO, PNG, JPG/JPEG, BMP, TGA, TIF/TIFF. }
unit Z.IconStudio.Imaging;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses SysUtils, Classes, Z.IconStudio.Types;

type
  TRgbaImage = record
    Width: Integer;
    Height: Integer;
    Data: TBytes; { RGBA, 4 bytes per pixel, top-down }
  end;

  TImageMeta = record
    Format: string;
    Kind: string;
    Width: Integer;
    Height: Integer;
    Bytes: Int64;
    HasAlpha: Boolean;
    Layers: Integer;
    LayerText: string;
  end;

  TIntegerArrayOf = array of Integer;

const
  ReadExtensions: array[0..15] of string = (
    '.ico', '.png', '.jpg', '.jpeg', '.bmp', '.gif', '.tga', '.tif', '.tiff',
    '.mp4', '.m4v', '.mkv', '.mov', '.avi', '.webm', '.wmv');
  WriteFormats: array[0..5] of string = ('ICO', 'PNG', 'JPG', 'BMP', 'TGA', 'TIFF');

{ basic buffer helpers }
function MakeRgbaImage(AWidth, AHeight: Integer): TRgbaImage;
function CloneRgbaImage(const Src: TRgbaImage): TRgbaImage;
function HasAlphaChannel(const Img: TRgbaImage): Boolean;

{ file loading / saving / metadata }
function LoadImageFile(const Path: string; out Img: TRgbaImage; out Err: string): Boolean;
function SaveImageFile(const Path: string; const Img: TRgbaImage; Quality: Integer; out Err: string): Boolean;
function RgbaToPngBytes(const Img: TRgbaImage): TBytes;
function ReadImageMeta(const Path: string; out Meta: TImageMeta): Boolean;
function TryReadImageSize(const Path: string; out W, H: Integer): Boolean;
function DetectImageFormat(const Path: string): string;
procedure ScanMediaFiles(const Folder: string; List: TStrings; MaxFiles: Integer = 2000);
function IsSupportedMedia(const Path: string): Boolean;
function IsImageMedia(const Path: string): Boolean;
function IsVideoMedia(const Path: string): Boolean;
function IsSupportedImageWrite(const Path: string): Boolean;

{ transforms }
function ResizeImage(const Src: TRgbaImage; NewW, NewH: Integer; Mode: string): TRgbaImage;
function CropImage(const Src: TRgbaImage; X, Y, W, H: Integer): TRgbaImage;
function RotateImage90(const Src: TRgbaImage; Clockwise: Boolean): TRgbaImage;
function FlipImage(const Src: TRgbaImage; Horizontal: Boolean): TRgbaImage;
function AdjustImage(const Src: TRgbaImage; Brightness, Contrast: Integer; Grayscale: Boolean): TRgbaImage;
function FitSquareImage(const Src: TRgbaImage; Size: Integer; FitMode: string): TRgbaImage;

{ ICO }
function ParseSizeInts(const SizesText: string): TIntegerArrayOf;
function CompileIcoFromImage(const Src: TRgbaImage; const Dst, Sizes, FitMode: string; out Err: string): Boolean;

{ JSON service commands (UTF-8 JSON, shared by CLI and MCP) }
function ImageInfoJSON(const Path: string): string;
function ConvertImageJSON(const Src, Dst, FormatName: string; Quality, MaxW, MaxH: Integer): string;
function ResizeImageJSON(const Src, Dst: string; W, H: Integer; Mode: string): string;
function CropImageJSON(const Src, Dst: string; X, Y, W, H: Integer): string;
function CompileIcoJSON(const Src, Dst: string; Sizes, FitMode: string): string;
function ExtractIcoJSON(const IcoPath: string; OutDir: string): string;
function BatchConvertJSON(const Folder, FormatName: string; OutDir: string; Quality, Size: Integer): string;
function IconSetJSON(const Src: string; OutDir, BaseName: string): string;
function ImagingSelfcheckJSON: string;

implementation

uses
  FPImage, FPReadPNG, FPReadJPEG, FPReadBMP, FPReadGIF, FPReadTGA, FPReadTIFF,
  FPWritePNG, FPWriteJPEG, FPWriteBMP, FPWriteTGA, FPWriteTIFF, Math;

{ ---------- buffer helpers ---------- }

function MakeRgbaImage(AWidth, AHeight: Integer): TRgbaImage;
begin
  if AWidth < 1 then AWidth := 1;
  if AHeight < 1 then AHeight := 1;
  Result.Width := AWidth;
  Result.Height := AHeight;
  SetLength(Result.Data, AWidth * AHeight * 4);
  if Length(Result.Data) > 0 then
    FillChar(Result.Data[0], Length(Result.Data), 0);
end;

function CloneRgbaImage(const Src: TRgbaImage): TRgbaImage;
begin
  Result.Width := Src.Width;
  Result.Height := Src.Height;
  Result.Data := Copy(Src.Data);
end;

function HasAlphaChannel(const Img: TRgbaImage): Boolean;
var
  I: Integer;
begin
  Result := False;
  I := 3;
  while I < Length(Img.Data) do
  begin
    if Img.Data[I] < 255 then Exit(True);
    Inc(I, 4);
  end;
end;

function ClampInt(V, Lo, Hi: Integer): Integer;
begin
  if V < Lo then Result := Lo
  else if V > Hi then Result := Hi
  else Result := V;
end;

function ClampByte(V: Integer): Byte;
begin
  if V < 0 then Result := 0
  else if V > 255 then Result := 255
  else Result := Byte(V);
end;

{ ---------- FPImage bridge ---------- }

function FpImageToRgba(FP: TFPCustomImage): TRgbaImage;
var
  X, Y, P: Integer;
  C: TFPColor;
  W, H: Integer;
begin
  W := FP.Width;
  H := FP.Height;
  Result := MakeRgbaImage(W, H);
  P := 0;
  for Y := 0 to H - 1 do
    for X := 0 to W - 1 do
    begin
      C := FP.Colors[X, Y];
      Result.Data[P] := C.Red shr 8;
      Result.Data[P + 1] := C.Green shr 8;
      Result.Data[P + 2] := C.Blue shr 8;
      Result.Data[P + 3] := C.Alpha shr 8;
      Inc(P, 4);
    end;
end;

function RgbaToFpImage(const Img: TRgbaImage): TFPMemoryImage;
var
  X, Y, P: Integer;
  C: TFPColor;
begin
  Result := TFPMemoryImage.Create(Img.Width, Img.Height);
  P := 0;
  for Y := 0 to Img.Height - 1 do
    for X := 0 to Img.Width - 1 do
    begin
      C.Red := Word(Img.Data[P]) * 257;
      C.Green := Word(Img.Data[P + 1]) * 257;
      C.Blue := Word(Img.Data[P + 2]) * 257;
      C.Alpha := Word(Img.Data[P + 3]) * 257;
      Result.Colors[X, Y] := C;
      Inc(P, 4);
    end;
end;

function StreamDecodePng(const Data: TBytes; Count: Integer): TRgbaImage;
var
  MS: TMemoryStream;
  FP: TFPMemoryImage;
  Reader: TFPReaderPNG;
begin
  Result := MakeRgbaImage(1, 1);
  if Count <= 0 then Exit;
  MS := TMemoryStream.Create;
  FP := TFPMemoryImage.Create(1, 1);
  Reader := TFPReaderPNG.Create;
  try
    MS.WriteBuffer(Data[0], Count);
    MS.Position := 0;
    FP.LoadFromStream(MS, Reader);
    Result := FpImageToRgba(FP);
  finally
    Reader.Free;
    FP.Free;
    MS.Free;
  end;
end;

function EncodePngBytes(const Img: TRgbaImage): TBytes;
var
  MS: TMemoryStream;
  FP: TFPMemoryImage;
  Writer: TFPWriterPNG;
begin
  Result := nil;
  MS := TMemoryStream.Create;
  FP := RgbaToFpImage(Img);
  Writer := TFPWriterPNG.Create;
  try
    Writer.UseAlpha := True;
    Writer.Indexed := False;
    FP.SaveToStream(MS, Writer);
    SetLength(Result, MS.Size);
    if MS.Size > 0 then
      Move(MS.Memory^, Result[0], MS.Size);
  finally
    Writer.Free;
    FP.Free;
    MS.Free;
  end;
end;

function RgbaToPngBytes(const Img: TRgbaImage): TBytes;
begin
  Result := EncodePngBytes(Img);
end;

{ ---------- format detection ---------- }

function BytesAt(const Data: TBytes; Off: Integer; Count: Integer): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Count - 1 do
    if (Off + I >= 0) and (Off + I < Length(Data)) then
      Result := Result + Chr(Data[Off + I]);
end;

function ReadFileBytes(const Path: string; MaxLen: Integer; out Data: TBytes): Boolean;
var
  FS: TFileStream;
  N: Int64;
begin
  Result := False;
  Data := nil;
  if not FileExists(Path) then Exit;
  try
    FS := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
    try
      N := FS.Size;
      if N > MaxLen then N := MaxLen;
      SetLength(Data, Integer(N));
      if N > 0 then FS.ReadBuffer(Data[0], LongInt(N));
      Result := True;
    finally
      FS.Free;
    end;
  except
    Result := False;
  end;
end;

function DetectImageFormat(const Path: string): string;
var
  Data: TBytes;
  Hd: string;
begin
  Result := UpperCase(StringReplace(ExtractFileExt(Path), '.', '', []));
  if (Result = 'JPE') or (Result = 'JFIF') then Result := 'JPG';
  if not ReadFileBytes(Path, 32, Data) then Exit;
  Hd := BytesAt(Data, 0, 8);
  if (Length(Data) >= 8) and (Data[0] = $89) and (Data[1] = $50) and
     (Data[2] = $4E) and (Data[3] = $47) then Result := 'PNG'
  else if (Length(Data) >= 3) and (Data[0] = $FF) and (Data[1] = $D8) and (Data[2] = $FF) then Result := 'JPG'
  else if Copy(Hd, 1, 3) = 'GIF' then Result := 'GIF'
  else if Copy(Hd, 1, 2) = 'BM' then Result := 'BMP'
  else if (Length(Data) >= 4) and (Data[0] = 0) and (Data[1] = 0) and
    (Data[2] = 1) and (Data[3] = 0) then Result := 'ICO'
  else if (Copy(Hd, 1, 4) = 'II*' + #0) or (Copy(Hd, 1, 4) = 'MM' + #0 + '*') then Result := 'TIFF'
  else if Copy(Hd, 1, 4) = '8BPS' then Result := 'PSD';
  if Result = 'SVG' then Result := 'SVG';
end;

function IsVideoMedia(const Path: string): Boolean;
var
  E: string;
begin
  E := LowerCase(ExtractFileExt(Path));
  Result := (E = '.mp4') or (E = '.m4v') or (E = '.mkv') or (E = '.mov') or
    (E = '.avi') or (E = '.webm') or (E = '.wmv');
end;

function IsImageMedia(const Path: string): Boolean;
var
  E: string;
  I: Integer;
begin
  E := LowerCase(ExtractFileExt(Path));
  for I := 0 to 8 do
    if E = ReadExtensions[I] then Exit(True);
  Result := E = '.svg';
end;

function IsSupportedMedia(const Path: string): Boolean;
begin
  Result := IsImageMedia(Path) or IsVideoMedia(Path);
end;

function IsSupportedImageWrite(const Path: string): Boolean;
var
  E: string;
begin
  E := LowerCase(ExtractFileExt(Path));
  Result := (E = '.ico') or (E = '.png') or (E = '.jpg') or (E = '.jpeg') or
    (E = '.bmp') or (E = '.tga') or (E = '.tif') or (E = '.tiff');
end;

{ ---------- ICO decode ---------- }

function ReadU16LE(const D: TBytes; Off: Integer): Word;
begin
  Result := Word(D[Off]) or (Word(D[Off + 1]) shl 8);
end;

function ReadU32LE(const D: TBytes; Off: Integer): Cardinal;
begin
  Result := Cardinal(D[Off]) or (Cardinal(D[Off + 1]) shl 8) or
    (Cardinal(D[Off + 2]) shl 16) or (Cardinal(D[Off + 3]) shl 24);
end;

function DecodeDibLayer(const Data: TBytes; Base, Size: Integer; EntryW, EntryH: Integer; out Img: TRgbaImage): Boolean;
var
  W, H, Bpp, HeaderSize, OffBits, PaletteCount, RowSize, MaskRow, X, Y, P, SrcOff, MaskOff: Integer;
  PX, PY, Idx: Integer;
  C: Cardinal;
  Nib: Byte;
  HasAlpha, Transparent: Boolean;
  BiH: Integer;
begin
  Result := False;
  Img := MakeRgbaImage(1, 1);
  if Size < 40 then Exit;
  HeaderSize := Integer(ReadU32LE(Data, Base));
  W := Integer(ReadU32LE(Data, Base + 4));
  BiH := Integer(ReadU32LE(Data, Base + 8));
  Bpp := ReadU16LE(Data, Base + 14);
  if (W <= 0) or (W > 4096) then Exit;
  H := EntryH;
  if H <= 0 then
  begin
    if BiH < 0 then H := (-BiH) div 2 else H := BiH div 2;
  end;
  if (H <= 0) or (H > 4096) then Exit;
  W := EntryW;
  PaletteCount := 0;
  if Bpp <= 8 then
  begin
    PaletteCount := Integer(ReadU32LE(Data, Base + 32));
    if PaletteCount = 0 then PaletteCount := 1 shl Bpp;
  end;
  OffBits := Base + HeaderSize + PaletteCount * 4;
  if OffBits >= Length(Data) then Exit;
  RowSize := ((W * Bpp + 31) div 32) * 4;
  MaskRow := ((W + 31) div 32) * 4;
  MaskOff := OffBits + RowSize * H;
  Img := MakeRgbaImage(W, H);
  HasAlpha := False;
  for Y := 0 to H - 1 do
  begin
    if BiH >= 0 then PY := H - 1 - Y else PY := Y;
    SrcOff := OffBits + PY * RowSize;
    for X := 0 to W - 1 do
    begin
      PX := X;
      P := (Y * W + X) * 4;
      if Bpp = 32 then
      begin
        if SrcOff + PX * 4 + 3 >= Length(Data) then Exit;
        Img.Data[P] := Data[SrcOff + PX * 4 + 2];
        Img.Data[P + 1] := Data[SrcOff + PX * 4 + 1];
        Img.Data[P + 2] := Data[SrcOff + PX * 4];
        Img.Data[P + 3] := Data[SrcOff + PX * 4 + 3];
        if Img.Data[P + 3] > 0 then HasAlpha := True;
      end
      else if Bpp = 24 then
      begin
        if SrcOff + PX * 3 + 2 >= Length(Data) then Exit;
        Img.Data[P] := Data[SrcOff + PX * 3 + 2];
        Img.Data[P + 1] := Data[SrcOff + PX * 3 + 1];
        Img.Data[P + 2] := Data[SrcOff + PX * 3];
        Img.Data[P + 3] := 255;
      end
      else if Bpp = 8 then
      begin
        if SrcOff + PX >= Length(Data) then Exit;
        Idx := Data[SrcOff + PX];
        if Base + HeaderSize + Idx * 4 + 3 < Length(Data) then
        begin
          Img.Data[P] := Data[Base + HeaderSize + Idx * 4 + 2];
          Img.Data[P + 1] := Data[Base + HeaderSize + Idx * 4 + 1];
          Img.Data[P + 2] := Data[Base + HeaderSize + Idx * 4];
          Img.Data[P + 3] := 255;
        end;
      end
      else if (Bpp = 4) or (Bpp = 1) then
      begin
        if Bpp = 4 then
        begin
          if SrcOff + PX div 2 >= Length(Data) then Exit;
          if (PX and 1) = 0 then Idx := Data[SrcOff + PX div 2] shr 4
          else Idx := Data[SrcOff + PX div 2] and $0F;
        end
        else
        begin
          if SrcOff + PX div 8 >= Length(Data) then Exit;
          Nib := Data[SrcOff + PX div 8];
          if (Nib shr (7 - (PX mod 8))) and 1 = 1 then Idx := 1 else Idx := 0;
        end;
        if Base + HeaderSize + Idx * 4 + 3 < Length(Data) then
        begin
          Img.Data[P] := Data[Base + HeaderSize + Idx * 4 + 2];
          Img.Data[P + 1] := Data[Base + HeaderSize + Idx * 4 + 1];
          Img.Data[P + 2] := Data[Base + HeaderSize + Idx * 4];
          Img.Data[P + 3] := 255;
        end;
      end
      else
        Exit;
    end;
  end;
  if (Bpp < 32) or (not HasAlpha) then
  begin
    for Y := 0 to H - 1 do
    begin
      if BiH >= 0 then PY := H - 1 - Y else PY := Y;
      for X := 0 to W - 1 do
      begin
        P := (Y * W + X) * 4;
        Transparent := False;
        if MaskOff + PY * MaskRow + X div 8 < Length(Data) then
          Transparent := ((Data[MaskOff + PY * MaskRow + X div 8] shr (7 - (X mod 8))) and 1) = 1;
        if Transparent then Img.Data[P + 3] := 0
        else if Bpp < 32 then Img.Data[P + 3] := 255;
      end;
    end;
  end;
  Result := True;
end;

{ ---------- loading images ---------- }

function LoadIcoLargest(const Path: string; out Img: TRgbaImage; out Err: string): Boolean;
var
  Data: TBytes;
  Count, I, Off, Size, EntryW, EntryH, BestArea, Area: Integer;
  BestOff, BestSize, BestW, BestH: Integer;
  IsPng: Boolean;
  BestIsPng: Boolean;
  Tmp: TRgbaImage;
begin
  Result := False;
  Err := '';
  Img := MakeRgbaImage(1, 1);
  if not ReadFileBytes(Path, 64 * 1024 * 1024, Data) then
  begin
    Err := 'file_not_readable';
    Exit;
  end;
  if (Length(Data) < 6) or (ReadU16LE(Data, 0) <> 0) or (ReadU16LE(Data, 2) <> 1) then
  begin
    Err := 'not_ico';
    Exit;
  end;
  Count := ReadU16LE(Data, 4);
  BestOff := -1;
  BestArea := -1;
  BestW := 0;
  BestH := 0;
  BestSize := 0;
  BestIsPng := False;
  for I := 0 to Count - 1 do
  begin
    if 6 + I * 16 + 16 > Length(Data) then Break;
    Off := 6 + I * 16;
    EntryW := Data[Off];
    if EntryW = 0 then EntryW := 256;
    EntryH := Data[Off + 1];
    if EntryH = 0 then EntryH := 256;
    Size := Integer(ReadU32LE(Data, Off + 8));
    Off := Integer(ReadU32LE(Data, Off + 12));
    if (Size <= 0) or (Off < 0) or (Off + Size > Length(Data)) then Continue;
    Area := EntryW * EntryH;
    if Area > BestArea then
    begin
      BestArea := Area;
      BestOff := Off;
      BestSize := Size;
      BestW := EntryW;
      BestH := EntryH;
      BestIsPng := (Size >= 8) and (Data[Off] = $89) and (Data[Off + 1] = $50) and
        (Data[Off + 2] = $4E) and (Data[Off + 3] = $47);
    end;
  end;
  if BestOff < 0 then
  begin
    Err := 'no_ico_layers';
    Exit;
  end;
  if BestIsPng then
  begin
    try
      Img := StreamDecodePng(Copy(Data, BestOff, BestSize), BestSize);
      Result := True;
    except
      Err := 'ico_png_decode_failed';
      Result := False;
    end;
  end
  else
  begin
    if DecodeDibLayer(Data, BestOff, BestSize, BestW, BestH, Tmp) then
    begin
      Img := Tmp;
      Result := True;
    end
    else
      Err := 'ico_dib_decode_failed';
  end;
end;

function LoadImageFile(const Path: string; out Img: TRgbaImage; out Err: string): Boolean;
var
  FP: TFPMemoryImage;
  Fmt: string;
begin
  Result := False;
  Img := MakeRgbaImage(1, 1);
  Err := '';
  if not FileExists(Path) then
  begin
    Err := 'file_not_found';
    Exit;
  end;
  Fmt := DetectImageFormat(Path);
  if Fmt = 'SVG' then
  begin
    Err := 'svg_not_rasterized';
    Exit;
  end;
  if Fmt = 'ICO' then
  begin
    Result := LoadIcoLargest(Path, Img, Err);
    Exit;
  end;
  FP := TFPMemoryImage.Create(1, 1);
  try
    try
      FP.LoadFromFile(Path);
      Img := FpImageToRgba(FP);
      Result := True;
    except
      on E: Exception do
      begin
        Err := E.Message;
        Result := False;
      end;
    end;
  finally
    FP.Free;
  end;
end;

function SaveImageFile(const Path: string; const Img: TRgbaImage; Quality: Integer; out Err: string): Boolean;
var
  FP: TFPMemoryImage;
  Ext: string;
  PNG: TFPWriterPNG;
  JPG: TFPWriterJPEG;
  BMP: TFPWriterBMP;
  TGA: TFPWriterTarga;
  TIFF: TFPWriterTIFF;
  Dir: string;
begin
  Result := False;
  Err := '';
  Ext := LowerCase(ExtractFileExt(Path));
  if Ext = '.ico' then
  begin
    Err := 'use_compile_ico_for_ico_output';
    Exit;
  end;
  Dir := ExtractFileDir(ExpandFileName(Path));
  if Dir <> '' then ForceDirectories(Dir);
  FP := RgbaToFpImage(Img);
  try
    try
      if Ext = '.png' then
      begin
        PNG := TFPWriterPNG.Create;
        try
          PNG.UseAlpha := True;
          PNG.Indexed := False;
          FP.SaveToFile(Path, PNG);
        finally
          PNG.Free;
        end;
      end
      else if (Ext = '.jpg') or (Ext = '.jpeg') then
      begin
        JPG := TFPWriterJPEG.Create;
        try
          JPG.CompressionQuality := ClampInt(Quality, 1, 100);
          FP.SaveToFile(Path, JPG);
        finally
          JPG.Free;
        end;
      end
      else if Ext = '.bmp' then
      begin
        BMP := TFPWriterBMP.Create;
        try
          FP.SaveToFile(Path, BMP);
        finally
          BMP.Free;
        end;
      end
      else if Ext = '.tga' then
      begin
        TGA := TFPWriterTarga.Create;
        try
          FP.SaveToFile(Path, TGA);
        finally
          TGA.Free;
        end;
      end
      else if (Ext = '.tif') or (Ext = '.tiff') then
      begin
        TIFF := TFPWriterTIFF.Create;
        try
          FP.SaveToFile(Path, TIFF);
        finally
          TIFF.Free;
        end;
      end
      else
      begin
        Err := 'unsupported_output_format';
        Exit;
      end;
      Result := FileExists(Path);
      if not Result then Err := 'write_failed';
    except
      on E: Exception do
      begin
        Err := E.Message;
        Result := False;
      end;
    end;
  finally
    FP.Free;
  end;
end;

{ ---------- metadata ---------- }

procedure DecodeIcoLayersMeta(const Path: string; out LayerCount, W, H: Integer; out Text: string); forward;

function IfThenStr(B: Boolean; const A, Z: string): string;
begin
  if B then Result := A else Result := Z;
end;

function TryReadImageSize(const Path: string; out W, H: Integer): Boolean;
var
  Data: TBytes;
  Fmt: string;
  MS: TMemoryStream;
  B0, B1, Marker: Byte;
  SegLen: Integer;
  Img: TRgbaImage;
  Err: string;
begin
  Result := False;
  W := 0;
  H := 0;
  if not ReadFileBytes(Path, 4 * 1024 * 1024, Data) then Exit;
  if Length(Data) < 10 then Exit;
  Fmt := DetectImageFormat(Path);
  if Fmt = 'PNG' then
  begin
    if Length(Data) >= 24 then
    begin
      W := (Integer(Data[16]) shl 24) or (Integer(Data[17]) shl 16) or (Integer(Data[18]) shl 8) or Integer(Data[19]);
      H := (Integer(Data[20]) shl 24) or (Integer(Data[21]) shl 16) or (Integer(Data[22]) shl 8) or Integer(Data[23]);
      Exit((W > 0) and (H > 0));
    end;
    Exit(False);
  end;
  if Fmt = 'GIF' then
  begin
    W := ReadU16LE(Data, 6);
    H := ReadU16LE(Data, 8);
    Exit((W > 0) and (H > 0));
  end;
  if Fmt = 'BMP' then
  begin
    if Length(Data) >= 26 then
    begin
      W := Integer(ReadU32LE(Data, 18));
      H := Abs(Integer(ReadU32LE(Data, 22)));
      Exit((W > 0) and (H > 0));
    end;
    Exit(False);
  end;
  if Fmt = 'ICO' then
  begin
    if Length(Data) >= 8 then
    begin
      W := Data[6]; if W = 0 then W := 256;
      H := Data[7]; if H = 0 then H := 256;
      Exit(True);
    end;
    Exit(False);
  end;
  if Fmt = 'JPG' then
  begin
    MS := TMemoryStream.Create;
    try
      MS.WriteBuffer(Data[0], Length(Data));
      MS.Position := 2;
      while MS.Position + 4 <= MS.Size do
      begin
        MS.ReadBuffer(B0, 1);
        if B0 <> $FF then Continue;
        MS.ReadBuffer(B1, 1);
        while B1 = $FF do MS.ReadBuffer(B1, 1);
        Marker := B1;
        if (Marker = $D8) or (Marker = $D9) or (Marker = $01) or ((Marker >= $D0) and (Marker <= $D7)) then Continue;
        if MS.Position + 2 > MS.Size then Break;
        MS.ReadBuffer(SegLen, 2);
        SegLen := (SegLen shr 8) + ((SegLen and $FF) shl 8);
        if (Marker >= $C0) and (Marker <= $CF) and (Marker <> $C4) and (Marker <> $C8) and (Marker <> $CC) then
        begin
          if MS.Position + 5 <= MS.Size then
          begin
            MS.Position := MS.Position + 1;
            MS.ReadBuffer(SegLen, 2);
            MS.ReadBuffer(H, 2);
            H := (H shr 8) + ((H and $FF) shl 8);
            MS.ReadBuffer(W, 2);
            W := (W shr 8) + ((W and $FF) shl 8);
            Exit((W > 0) and (H > 0));
          end;
          Break;
        end;
        if SegLen < 2 then Break;
        MS.Position := MS.Position + SegLen - 2;
      end;
    finally
      MS.Free;
    end;
  end;
  if LoadImageFile(Path, Img, Err) then
  begin
    W := Img.Width;
    H := Img.Height;
    Exit(True);
  end;
end;

function ReadImageMeta(const Path: string; out Meta: TImageMeta): Boolean;
var
  Img: TRgbaImage;
  Err: string;
  FS: TFileStream;
begin
  Result := False;
  Meta.Format := '';
  Meta.Kind := '';
  Meta.Width := 0;
  Meta.Height := 0;
  Meta.Bytes := 0;
  Meta.HasAlpha := False;
  Meta.Layers := 0;
  Meta.LayerText := '';
  if not FileExists(Path) then Exit;
  try
    FS := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
    try
      Meta.Bytes := FS.Size;
    finally
      FS.Free;
    end;
  except
    Meta.Bytes := 0;
  end;
  Meta.Format := DetectImageFormat(Path);
  if Meta.Format = 'SVG' then
  begin
    Meta.Kind := 'vector';
    TryReadImageSize(Path, Meta.Width, Meta.Height);
    Result := True;
    Exit;
  end;
  if Meta.Format = 'ICO' then
  begin
    Meta.Kind := 'icon';
    DecodeIcoLayersMeta(Path, Meta.Layers, Meta.Width, Meta.Height, Meta.LayerText);
    Meta.HasAlpha := True;
    Result := Meta.Layers > 0;
    Exit;
  end;
  if LoadImageFile(Path, Img, Err) then
  begin
    Meta.Kind := 'image';
    Meta.Width := Img.Width;
    Meta.Height := Img.Height;
    Meta.HasAlpha := HasAlphaChannel(Img);
    Meta.Layers := 1;
    Meta.LayerText := Format('%d × %d', [Img.Width, Img.Height]);
    Result := True;
  end
  else
  begin
    TryReadImageSize(Path, Meta.Width, Meta.Height);
    Meta.Kind := 'image';
    Meta.Layers := 1;
    Result := Meta.Width > 0;
  end;
end;

procedure DecodeIcoLayersMeta(const Path: string; out LayerCount, W, H: Integer; out Text: string);
var
  Data: TBytes;
  I, Count, Off, Size, EntryW, EntryH, Bpp: Integer;
  BestArea: Integer;
  S: string;
  IsPng: Boolean;
begin
  LayerCount := 0; W := 0; H := 0; Text := '';
  if not ReadFileBytes(Path, 16 * 1024 * 1024, Data) then Exit;
  if (Length(Data) < 6) or (ReadU16LE(Data, 0) <> 0) or (ReadU16LE(Data, 2) <> 1) then Exit;
  Count := ReadU16LE(Data, 4);
  BestArea := -1;
  for I := 0 to Count - 1 do
  begin
    if 6 + I * 16 + 16 > Length(Data) then Break;
    Off := 6 + I * 16;
    EntryW := Data[Off]; if EntryW = 0 then EntryW := 256;
    EntryH := Data[Off + 1]; if EntryH = 0 then EntryH := 256;
    Bpp := ReadU16LE(Data, Off + 6);
    Size := Integer(ReadU32LE(Data, Off + 8));
    Off := Integer(ReadU32LE(Data, Off + 12));
    if (Size <= 0) or (Off < 0) or (Off + Size > Length(Data)) then Continue;
    IsPng := (Size >= 8) and (Data[Off] = $89) and (Data[Off + 1] = $50) and
      (Data[Off + 2] = $4E) and (Data[Off + 3] = $47);
    Inc(LayerCount);
    if EntryW * EntryH > BestArea then
    begin
      BestArea := EntryW * EntryH;
      W := EntryW; H := EntryH;
    end;
    if IsPng then S := Format('%d×%d(PNG)', [EntryW, EntryH])
    else S := Format('%d×%d(%dbpp)', [EntryW, EntryH, Bpp]);
    if Text <> '' then Text := Text + ', ';
    Text := Text + S;
  end;
end;

procedure ScanMediaFiles(const Folder: string; List: TStrings; MaxFiles: Integer);
var
  SR: TSearchRec;
  Full, Name: string;
  I: Integer;
  procedure Walk(const Dir: string; Depth: Integer);
  var
    R: TSearchRec;
    Sub: string;
  begin
    if Depth > 8 then Exit;
    if List.Count >= MaxFiles then Exit;
    if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile, R) <> 0 then Exit;
    try
      repeat
        if (R.Name = '.') or (R.Name = '..') then Continue;
        Sub := IncludeTrailingPathDelimiter(Dir) + R.Name;
        if (R.Attr and faDirectory) <> 0 then
        begin
          if (R.Name = '.git') or (R.Name = 'node_modules') or (R.Name = '__pycache__') or (R.Name = '.svn') then Continue;
          Walk(Sub, Depth + 1);
        end
        else if IsSupportedMedia(R.Name) then
        begin
          List.Add(Sub);
          if List.Count >= MaxFiles then Break;
        end;
      until FindNext(R) <> 0;
    finally
      FindClose(R);
    end;
  end;
begin
  if not DirectoryExists(Folder) then Exit;
  Walk(ExpandFileName(Folder), 0);
end;

{ ---------- transforms ---------- }

function PixelAt(const Img: TRgbaImage; X, Y: Integer): Integer;
begin
  if X < 0 then X := 0 else if X >= Img.Width then X := Img.Width - 1;
  if Y < 0 then Y := 0 else if Y >= Img.Height then Y := Img.Height - 1;
  Result := (Y * Img.Width + X) * 4;
end;

function ResizeImage(const Src: TRgbaImage; NewW, NewH: Integer; Mode: string): TRgbaImage;
var
  X, Y, SX, SY, X0, Y0, X1, Y1, P, Q00, Q10, Q01, Q11: Integer;
  Fx, Fy: Double;
  W0, W1, A, R, G, B, AA: Double;
  P00, P10, P01, P11: Integer;

  procedure Accumulate(Pix: Integer; Weight: Double);
  var
    PA: Double;
  begin
    PA := Src.Data[Pix + 3] / 255.0;
    W0 := W0 + Weight * PA;
    W1 := W1 + Weight;
    R := R + Weight * PA * Src.Data[Pix];
    G := G + Weight * PA * Src.Data[Pix + 1];
    B := B + Weight * PA * Src.Data[Pix + 2];
    A := A + Weight * PA;
  end;

begin
  NewW := ClampInt(NewW, 1, 8192);
  NewH := ClampInt(NewH, 1, 8192);
  Result := MakeRgbaImage(NewW, NewH);
  if (Src.Width < 1) or (Src.Height < 1) then Exit;
  if (NewW = Src.Width) and (NewH = Src.Height) then
  begin
    Result := CloneRgbaImage(Src);
    Exit;
  end;
  if LowerCase(Mode) = 'nearest' then
  begin
    for Y := 0 to NewH - 1 do
      for X := 0 to NewW - 1 do
      begin
        SX := (X * Src.Width) div NewW;
        SY := (Y * Src.Height) div NewH;
        P := (Y * NewW + X) * 4;
        Q00 := (SY * Src.Width + SX) * 4;
        Result.Data[P] := Src.Data[Q00];
        Result.Data[P + 1] := Src.Data[Q00 + 1];
        Result.Data[P + 2] := Src.Data[Q00 + 2];
        Result.Data[P + 3] := Src.Data[Q00 + 3];
      end;
    Exit;
  end;
  { bilinear with premultiplied alpha }
  for Y := 0 to NewH - 1 do
  begin
    Fy := ((Y + 0.5) * Src.Height / NewH) - 0.5;
    Y0 := Floor(Fy);
    Fy := Fy - Y0;
    if Y0 < 0 then begin Y0 := 0; Fy := 0; end;
    Y1 := Y0 + 1;
    if Y1 >= Src.Height then Y1 := Src.Height - 1;
    if Y0 >= Src.Height then Y0 := Src.Height - 1;
    for X := 0 to NewW - 1 do
    begin
      Fx := ((X + 0.5) * Src.Width / NewW) - 0.5;
      X0 := Floor(Fx);
      Fx := Fx - X0;
      if X0 < 0 then begin X0 := 0; Fx := 0; end;
      X1 := X0 + 1;
      if X1 >= Src.Width then X1 := Src.Width - 1;
      if X0 >= Src.Width then X0 := Src.Width - 1;
      P00 := (Y0 * Src.Width + X0) * 4;
      P10 := (Y0 * Src.Width + X1) * 4;
      P01 := (Y1 * Src.Width + X0) * 4;
      P11 := (Y1 * Src.Width + X1) * 4;
      W0 := 0; W1 := 0; R := 0; G := 0; B := 0; A := 0;
      Accumulate(P00, (1 - Fx) * (1 - Fy));
      Accumulate(P10, Fx * (1 - Fy));
      Accumulate(P01, (1 - Fx) * Fy);
      Accumulate(P11, Fx * Fy);
      P := (Y * NewW + X) * 4;
      if W1 > 0 then AA := A / W1 else AA := 0;
      if AA > 0 then
      begin
        Result.Data[P] := ClampByte(Round(R / W1));
        Result.Data[P + 1] := ClampByte(Round(G / W1));
        Result.Data[P + 2] := ClampByte(Round(B / W1));
        Result.Data[P + 3] := ClampByte(Round(AA * 255));
      end
      else
        Result.Data[P + 3] := 0;
    end;
  end;
end;

function CropImage(const Src: TRgbaImage; X, Y, W, H: Integer): TRgbaImage;
var
  CX, CY, CW, CH, DX, DY, SP, DP: Integer;
begin
  CW := ClampInt(W, 1, Src.Width);
  CH := ClampInt(H, 1, Src.Height);
  CX := ClampInt(X, 0, Src.Width - CW);
  CY := ClampInt(Y, 0, Src.Height - CH);
  Result := MakeRgbaImage(CW, CH);
  for DY := 0 to CH - 1 do
  begin
    SP := ((CY + DY) * Src.Width + CX) * 4;
    DP := (DY * CW) * 4;
    Move(Src.Data[SP], Result.Data[DP], CW * 4);
  end;
end;

function RotateImage90(const Src: TRgbaImage; Clockwise: Boolean): TRgbaImage;
var
  X, Y, DX, DY, SP, DP: Integer;
begin
  Result := MakeRgbaImage(Src.Height, Src.Width);
  for Y := 0 to Src.Height - 1 do
    for X := 0 to Src.Width - 1 do
    begin
      SP := (Y * Src.Width + X) * 4;
      if Clockwise then
      begin
        DX := Src.Height - 1 - Y;
        DY := X;
      end
      else
      begin
        DX := Y;
        DY := Src.Width - 1 - X;
      end;
      DP := (DY * Result.Width + DX) * 4;
      Move(Src.Data[SP], Result.Data[DP], 4);
    end;
end;

function FlipImage(const Src: TRgbaImage; Horizontal: Boolean): TRgbaImage;
var
  X, Y, DX, DY, SP, DP: Integer;
begin
  Result := MakeRgbaImage(Src.Width, Src.Height);
  for Y := 0 to Src.Height - 1 do
    for X := 0 to Src.Width - 1 do
    begin
      if Horizontal then DX := Src.Width - 1 - X else DX := X;
      if Horizontal then DY := Y else DY := Src.Height - 1 - Y;
      SP := (Y * Src.Width + X) * 4;
      DP := (DY * Result.Width + DX) * 4;
      Move(Src.Data[SP], Result.Data[DP], 4);
    end;
end;

function AdjustImage(const Src: TRgbaImage; Brightness, Contrast: Integer; Grayscale: Boolean): TRgbaImage;
var
  I, N: Integer;
  R, G, B, V, Factor: Double;
  C, Br: Double;
  L: Double;
begin
  Result := CloneRgbaImage(Src);
  N := Length(Result.Data) div 4;
  Br := Brightness / 100.0 * 255.0;
  C := ClampInt(Contrast, -100, 100);
  if C >= 0 then Factor := 259.0 * (C + 255.0) / (255.0 * (259.0 - C))
  else Factor := (259.0 * (C + 255.0)) / (255.0 * (259.0 + C));
  for I := 0 to N - 1 do
  begin
    R := Result.Data[I * 4];
    G := Result.Data[I * 4 + 1];
    B := Result.Data[I * 4 + 2];
    if Grayscale then
    begin
      L := 0.299 * R + 0.587 * G + 0.114 * B;
      R := L; G := L; B := L;
    end;
    V := (R - 128.0) * Factor + 128.0 + Br;
    R := V;
    V := (G - 128.0) * Factor + 128.0 + Br;
    G := V;
    V := (B - 128.0) * Factor + 128.0 + Br;
    B := V;
    Result.Data[I * 4] := ClampByte(Round(R));
    Result.Data[I * 4 + 1] := ClampByte(Round(G));
    Result.Data[I * 4 + 2] := ClampByte(Round(B));
  end;
end;

function FitSquareImage(const Src: TRgbaImage; Size: Integer; FitMode: string): TRgbaImage;
var
  Canvas: TRgbaImage;
  Scaled: TRgbaImage;
  Mode: string;
  NW, NH, OX, OY, CW, CH, X, Y, SP, DP: Integer;
  Ratio: Double;
begin
  Size := ClampInt(Size, 1, 1024);
  Mode := LowerCase(Trim(FitMode));
  if (Mode = 'stretch') or (Mode = 'fill') then
    Exit(ResizeImage(Src, Size, Size, 'bilinear'));
  if (Mode = 'crop') or (Mode = 'cover') then
  begin
    CW := Src.Width;
    CH := Src.Height;
    if CW > CH then
    begin
      CW := CH;
      OX := (Src.Width - CW) div 2;
      OY := 0;
    end
    else
    begin
      CH := CW;
      OX := 0;
      OY := (Src.Height - CH) div 2;
    end;
    Scaled := CropImage(Src, OX, OY, CW, CH);
    Exit(ResizeImage(Scaled, Size, Size, 'bilinear'));
  end;
  { fit with transparent padding }
  if (Src.Width = Size) and (Src.Height = Size) then
    Exit(CloneRgbaImage(Src));
  if Src.Width >= Src.Height then
  begin
    NW := Size;
    NH := Max(1, Round(Src.Height * Size / Src.Width));
  end
  else
  begin
    NH := Size;
    NW := Max(1, Round(Src.Width * Size / Src.Height));
  end;
  Scaled := ResizeImage(Src, NW, NH, 'bilinear');
  if (NW = Size) and (NH = Size) then Exit(Scaled);
  Canvas := MakeRgbaImage(Size, Size);
  OX := (Size - NW) div 2;
  OY := (Size - NH) div 2;
  for Y := 0 to NH - 1 do
  begin
    SP := Y * NW * 4;
    DP := ((OY + Y) * Size + OX) * 4;
    Move(Scaled.Data[SP], Canvas.Data[DP], NW * 4);
  end;
  Result := Canvas;
end;

{ ---------- ICO encode ---------- }

procedure PutU16LE(var B: TBytes; Off: Integer; V: Word);
begin
  B[Off] := Byte(V and $FF);
  B[Off + 1] := Byte((V shr 8) and $FF);
end;

procedure PutU32LE(var B: TBytes; Off: Integer; V: Cardinal);
begin
  B[Off] := Byte(V and $FF);
  B[Off + 1] := Byte((V shr 8) and $FF);
  B[Off + 2] := Byte((V shr 16) and $FF);
  B[Off + 3] := Byte((V shr 24) and $FF);
end;

function EncodeDibLayer(const Img: TRgbaImage): TBytes;
var
  W, H, RowSize, MaskRow, Size, Y, X, P, Off, MaskOff: Integer;
  A: Byte;
begin
  W := Img.Width;
  H := Img.Height;
  RowSize := W * 4;
  MaskRow := ((W + 31) div 32) * 4;
  Size := 40 + RowSize * H + MaskRow * H;
  SetLength(Result, Size);
  FillChar(Result[0], Size, 0);
  PutU32LE(Result, 0, 40);
  PutU32LE(Result, 4, Cardinal(W));
  PutU32LE(Result, 8, Cardinal(H * 2));
  PutU16LE(Result, 12, 1);
  PutU16LE(Result, 14, 32);
  PutU32LE(Result, 16, 0);
  PutU32LE(Result, 20, Cardinal(RowSize * H + MaskRow * H));
  Off := 40;
  MaskOff := 40 + RowSize * H;
  for Y := 0 to H - 1 do
  begin
    P := ((H - 1 - Y) * W) * 4;
    for X := 0 to W - 1 do
    begin
      A := Img.Data[P + X * 4 + 3];
      Result[Off + X * 4] := Img.Data[P + X * 4 + 2];
      Result[Off + X * 4 + 1] := Img.Data[P + X * 4 + 1];
      Result[Off + X * 4 + 2] := Img.Data[P + X * 4];
      Result[Off + X * 4 + 3] := A;
      if A < 128 then
        Result[MaskOff + X div 8] := Result[MaskOff + X div 8] or (1 shl (7 - (X mod 8)));
    end;
    Inc(Off, RowSize);
    Inc(MaskOff, MaskRow);
  end;
end;

function BuildIcoBytes(const Images: array of TRgbaImage; const SizesList: TIntegerArrayOf): TBytes;
var
  Count, I, EntryOff, DataOff, Total, LayerOff: Integer;
  Blobs: array of TBytes;
  UsePng: array of Boolean;
  W, H: Integer;
begin
  Count := Length(Images);
  SetLength(Blobs, Count);
  SetLength(UsePng, Count);
  Total := 6 + Count * 16;
  for I := 0 to Count - 1 do
  begin
    W := Images[I].Width;
    H := Images[I].Height;
    if (W >= 256) or (H >= 256) then
    begin
      UsePng[I] := True;
      Blobs[I] := EncodePngBytes(Images[I]);
    end
    else
    begin
      UsePng[I] := False;
      Blobs[I] := EncodeDibLayer(Images[I]);
    end;
    Inc(Total, Length(Blobs[I]));
  end;
  SetLength(Result, Total);
  FillChar(Result[0], Total, 0);
  PutU16LE(Result, 0, 0);
  PutU16LE(Result, 2, 1);
  PutU16LE(Result, 4, Word(Count));
  DataOff := 6 + Count * 16;
  for I := 0 to Count - 1 do
  begin
    EntryOff := 6 + I * 16;
    W := Images[I].Width;
    H := Images[I].Height;
    if W >= 256 then Result[EntryOff] := 0 else Result[EntryOff] := Byte(W);
    if H >= 256 then Result[EntryOff + 1] := 0 else Result[EntryOff + 1] := Byte(H);
    Result[EntryOff + 2] := 0;
    Result[EntryOff + 3] := 0;
    PutU16LE(Result, EntryOff + 4, 1);
    PutU16LE(Result, EntryOff + 6, 32);
    PutU32LE(Result, EntryOff + 8, Cardinal(Length(Blobs[I])));
    PutU32LE(Result, EntryOff + 12, Cardinal(DataOff));
    LayerOff := DataOff;
    Move(Blobs[I][0], Result[LayerOff], Length(Blobs[I]));
    Inc(DataOff, Length(Blobs[I]));
  end;
end;

function ParseSizeInts(const SizesText: string): TIntegerArrayOf;
var
  Parts: TStringList;
  I, V: Integer;
begin
  Result := nil;
  Parts := TStringList.Create;
  try
    Parts.StrictDelimiter := True;
    Parts.Delimiter := ',';
    Parts.DelimitedText := StringReplace(SizesText, ';', ',', [rfReplaceAll]);
    for I := 0 to Parts.Count - 1 do
    begin
      V := StrToIntDef(Trim(Parts[I]), 0);
      if (V >= 8) and (V <= 512) then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := V;
      end;
    end;
  finally
    Parts.Free;
  end;
end;

function WriteIcoFile(const Dst: string; const Src: TRgbaImage; const SizesList: TIntegerArrayOf;
  const FitMode: string): TIntegerArrayOf;
var
  Images: array of TRgbaImage;
  I, V: Integer;
  Bytes: TBytes;
  FS: TFileStream;
  Dir: string;
begin
  SetLength(Images, Length(SizesList));
  SetLength(Result, Length(SizesList));
  for I := 0 to High(SizesList) do
  begin
    V := SizesList[I];
    Images[I] := FitSquareImage(Src, V, FitMode);
    Result[I] := V;
  end;
  Bytes := BuildIcoBytes(Images, SizesList);
  Dir := ExtractFileDir(ExpandFileName(Dst));
  if Dir <> '' then ForceDirectories(Dir);
  FS := TFileStream.Create(Dst, fmCreate);
  try
    if Length(Bytes) > 0 then FS.WriteBuffer(Bytes[0], Length(Bytes));
  finally
    FS.Free;
  end;
end;

{ ---------- JSON helpers ---------- }

function FileSizeOf(const Path: string): Int64;
var
  FS: TFileStream;
begin
  Result := 0;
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

function MetaToJSON(const Path: string; const Meta: TImageMeta): string;
begin
  Result := '{"path":"' + JsonEscape(ExpandFileName(Path)) + '"' +
    ',"name":"' + JsonEscape(ChangeFileExt(ExtractFileName(Path), '')) + '"' +
    ',"format":"' + JsonEscape(Meta.Format) + '"' +
    ',"kind":"' + JsonEscape(Meta.Kind) + '"' +
    ',"bytes":' + IntToStr(Meta.Bytes) +
    ',"width":' + IntToStr(Meta.Width) +
    ',"height":' + IntToStr(Meta.Height) +
    ',"hasAlpha":' + BoolJson(Meta.HasAlpha) +
    ',"layers":' + IntToStr(Meta.Layers) +
    ',"layerText":"' + JsonEscape(Meta.LayerText) + '"' +
    ',"writable":' + BoolJson(IsSupportedImageWrite(Path)) + '}';
end;

function ImageInfoJSON(const Path: string): string;
var
  Meta: TImageMeta;
begin
  if Trim(Path) = '' then
    Exit('{"ok":false,"error":"path_required","errorCode":400}');
  if not FileExists(Path) then
    Exit('{"ok":false,"error":"file_not_found","errorCode":404,"path":"' + JsonEscape(Path) + '"}');
  if not ReadImageMeta(Path, Meta) then
    Exit('{"ok":false,"error":"image_unreadable","errorCode":422,"path":"' + JsonEscape(Path) + '"}');
  Result := '{"ok":true,"info":' + MetaToJSON(Path, Meta) + '}';
end;

function ResolveFormatExt(const FormatName, Dst: string): string;
var
  F: string;
begin
  F := UpperCase(Trim(FormatName));
  if F = '' then F := UpperCase(StringReplace(ExtractFileExt(Dst), '.', '', []));
  if F = 'JPEG' then F := 'JPG';
  if F = 'TIF' then F := 'TIFF';
  if F = 'ICO' then Result := '.ico'
  else if F = 'PNG' then Result := '.png'
  else if F = 'JPG' then Result := '.jpg'
  else if F = 'BMP' then Result := '.bmp'
  else if F = 'TGA' then Result := '.tga'
  else if F = 'TIFF' then Result := '.tiff'
  else Result := '';
end;

function FitMax(const Img: TRgbaImage; MaxW, MaxH: Integer): TRgbaImage;
var
  NW, NH: Integer;
  Ratio: Double;
begin
  Result := Img;
  if (MaxW <= 0) and (MaxH <= 0) then Exit;
  NW := Img.Width;
  NH := Img.Height;
  if (MaxW > 0) and (NW > MaxW) then
  begin
    Ratio := MaxW / NW;
    NW := MaxW;
    NH := Max(1, Round(NH * Ratio));
  end;
  if (MaxH > 0) and (NH > MaxH) then
  begin
    Ratio := MaxH / NH;
    NH := MaxH;
    NW := Max(1, Round(NW * Ratio));
  end;
  if (NW <> Img.Width) or (NH <> Img.Height) then
    Result := ResizeImage(Img, NW, NH, 'bilinear');
end;

function ConvertImageJSON(const Src, Dst, FormatName: string; Quality, MaxW, MaxH: Integer): string;
var
  Img, OutImg: TRgbaImage;
  Err, Ext, Target: string;
  Meta: TImageMeta;
begin
  if (Trim(Src) = '') or (Trim(Dst) = '') then
    Exit('{"ok":false,"error":"src_and_dst_required","errorCode":400}');
  if not FileExists(Src) then
    Exit('{"ok":false,"error":"file_not_found","errorCode":404,"src":"' + JsonEscape(Src) + '"}');
  if not LoadImageFile(Src, Img, Err) then
    Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":422,"src":"' + JsonEscape(Src) + '"}');
  Target := Trim(Dst);
  if FormatName <> '' then
  begin
    Ext := ResolveFormatExt(FormatName, Target);
    if Ext = '' then
      Exit('{"ok":false,"error":"unsupported_format","errorCode":400,"format":"' + JsonEscape(FormatName) + '"}');
    Target := ChangeFileExt(Target, Ext);
  end;
  Ext := LowerCase(ExtractFileExt(Target));
  if Ext = '.ico' then
  begin
    WriteIcoFile(Target, Img, ParseSizeInts('16,24,32,48,64,128,256'), 'fit');
  end
  else
  begin
    if Quality <= 0 then Quality := 90;
    OutImg := FitMax(Img, MaxW, MaxH);
    if not SaveImageFile(Target, OutImg, Quality, Err) then
      Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":500,"dst":"' + JsonEscape(Target) + '"}');
  end;
  if not ReadImageMeta(Target, Meta) then
    Exit('{"ok":false,"error":"output_unreadable","errorCode":500,"dst":"' + JsonEscape(Target) + '"}');
  Result := '{"ok":true,"action":"convert","source":"' + JsonEscape(ExpandFileName(Src)) +
    '","output":' + MetaToJSON(Target, Meta) + '}';
end;

function ResizeImageJSON(const Src, Dst: string; W, H: Integer; Mode: string): string;
var
  Img, OutImg: TRgbaImage;
  Err: string;
  Target: string;
  Meta: TImageMeta;
  Ext: string;
begin
  if (Trim(Src) = '') or (Trim(Dst) = '') then
    Exit('{"ok":false,"error":"src_and_dst_required","errorCode":400}');
  if (W < 1) or (H < 1) then
    Exit('{"ok":false,"error":"positive_size_required","errorCode":400}');
  if not FileExists(Src) then
    Exit('{"ok":false,"error":"file_not_found","errorCode":404}');
  if not LoadImageFile(Src, Img, Err) then
    Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":422}');
  OutImg := ResizeImage(Img, W, H, Mode);
  Target := Trim(Dst);
  Ext := LowerCase(ExtractFileExt(Target));
  if Ext = '.ico' then
    WriteIcoFile(Target, OutImg, ParseSizeInts('16,24,32,48,64,128,256'), 'fit')
  else if not SaveImageFile(Target, OutImg, 95, Err) then
    Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":500}');
  if not ReadImageMeta(Target, Meta) then
    Exit('{"ok":false,"error":"output_unreadable","errorCode":500}');
  Result := '{"ok":true,"action":"resize","width":' + IntToStr(W) + ',"height":' + IntToStr(H) +
    ',"mode":"' + JsonEscape(Mode) + '","output":' + MetaToJSON(Target, Meta) + '}';
end;

function CropImageJSON(const Src, Dst: string; X, Y, W, H: Integer): string;
var
  Img, OutImg: TRgbaImage;
  Err: string;
  Target: string;
  Meta: TImageMeta;
begin
  if (Trim(Src) = '') or (Trim(Dst) = '') then
    Exit('{"ok":false,"error":"src_and_dst_required","errorCode":400}');
  if (W < 1) or (H < 1) then
    Exit('{"ok":false,"error":"positive_size_required","errorCode":400}');
  if not FileExists(Src) then
    Exit('{"ok":false,"error":"file_not_found","errorCode":404}');
  if not LoadImageFile(Src, Img, Err) then
    Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":422}');
  OutImg := CropImage(Img, X, Y, W, H);
  Target := Trim(Dst);
  if LowerCase(ExtractFileExt(Target)) = '.ico' then
    WriteIcoFile(Target, OutImg, ParseSizeInts('16,24,32,48,64,128,256'), 'fit')
  else if not SaveImageFile(Target, OutImg, 95, Err) then
    Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":500}');
  if not ReadImageMeta(Target, Meta) then
    Exit('{"ok":false,"error":"output_unreadable","errorCode":500}');
  Result := '{"ok":true,"action":"crop","crop":[' + Format('%d,%d,%d,%d', [X, Y, W, H]) +
    '],"output":' + MetaToJSON(Target, Meta) + '}';
end;


function CompileIcoFromImage(const Src: TRgbaImage; const Dst, Sizes, FitMode: string; out Err: string): Boolean;
var
  List: TIntegerArrayOf;
  I: Integer;
  M: string;
begin
  Err := '';
  Result := False;
  List := ParseSizeInts(Sizes);
  if Length(List) = 0 then
  begin
    Err := 'no_valid_sizes';
    Exit;
  end;
  for I := 0 to High(List) do
    if (List[I] < 1) or (List[I] > 512) then
    begin
      Err := 'size_out_of_range';
      Exit;
    end;
  M := FitMode;
  if M = '' then M := 'fit';
  try
    WriteIcoFile(Dst, Src, List, M);
    Result := True;
  except
    on E: Exception do
      Err := E.Message;
  end;
end;

function CompileIcoJSON(const Src, Dst: string; Sizes, FitMode: string): string;
var
  Img: TRgbaImage;
  Err, Target, SizesUsed: string;
  Ints: TIntegerArrayOf;
  I: Integer;
  Meta: TImageMeta;
begin
  if (Trim(Src) = '') or (Trim(Dst) = '') then
    Exit('{"ok":false,"error":"src_and_dst_required","errorCode":400}');
  if not FileExists(Src) then
    Exit('{"ok":false,"error":"file_not_found","errorCode":404}');
  if not LoadImageFile(Src, Img, Err) then
    Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":422}');
  if Trim(Sizes) = '' then Sizes := '16,24,32,48,64,128,256';
  Ints := ParseSizeInts(Sizes);
  if Length(Ints) = 0 then
    Exit('{"ok":false,"error":"no_valid_sizes","errorCode":400}');
  Target := Trim(Dst);
  if LowerCase(ExtractFileExt(Target)) <> '.ico' then Target := Target + '.ico';
  WriteIcoFile(Target, Img, Ints, FitMode);
  if not ReadImageMeta(Target, Meta) then
    Exit('{"ok":false,"error":"output_unreadable","errorCode":500}');
  SizesUsed := '';
  for I := 0 to High(Ints) do
  begin
    if SizesUsed <> '' then SizesUsed := SizesUsed + ',';
    SizesUsed := SizesUsed + IntToStr(Ints[I]);
  end;
  Result := '{"ok":true,"action":"compile_ico","sizes":[' + SizesUsed + '],"fit":"' +
    JsonEscape(FitMode) + '","output":' + MetaToJSON(Target, Meta) + '}';
end;

function ExtractIcoJSON(const IcoPath: string; OutDir: string): string;
var
  Data: TBytes;
  Count, I, Off, Size, EntryW, EntryH: Integer;
  Layer: TRgbaImage;
  Err, Target, FilesJson, LayersJson, Base: string;
  IsPng: Boolean;
  Extracted: Integer;
begin
  if Trim(IcoPath) = '' then
    Exit('{"ok":false,"error":"path_required","errorCode":400}');
  if not FileExists(IcoPath) then
    Exit('{"ok":false,"error":"file_not_found","errorCode":404}');
  if Trim(OutDir) = '' then OutDir := ExtractFileDir(ExpandFileName(IcoPath));
  if not ReadFileBytes(IcoPath, 64 * 1024 * 1024, Data) then
    Exit('{"ok":false,"error":"file_not_readable","errorCode":422}');
  if (Length(Data) < 6) or (ReadU16LE(Data, 0) <> 0) or (ReadU16LE(Data, 2) <> 1) then
    Exit('{"ok":false,"error":"not_ico","errorCode":422}');
  Count := ReadU16LE(Data, 4);
  if (Count <= 0) or (Length(Data) < 6 + Count * 16) then
    Exit('{"ok":false,"error":"bad_ico_directory","errorCode":422}');
  ForceDirectories(OutDir);
  Base := ChangeFileExt(ExtractFileName(IcoPath), '');
  FilesJson := '';
  LayersJson := '';
  Extracted := 0;
  for I := 0 to Count - 1 do
  begin
    Off := 6 + I * 16;
    EntryW := Data[Off]; if EntryW = 0 then EntryW := 256;
    EntryH := Data[Off + 1]; if EntryH = 0 then EntryH := 256;
    Size := Integer(ReadU32LE(Data, Off + 8));
    Off := Integer(ReadU32LE(Data, Off + 12));
    if (Size <= 0) or (Off < 0) or (Off + Size > Length(Data)) then Continue;
    IsPng := (Size >= 8) and (Data[Off] = $89) and (Data[Off + 1] = $50) and
      (Data[Off + 2] = $4E) and (Data[Off + 3] = $47);
    if IsPng then
    begin
      try
        Layer := StreamDecodePng(Copy(Data, Off, Size), Size);
      except
        Continue;
      end;
    end
    else if not DecodeDibLayer(Data, Off, Size, EntryW, EntryH, Layer) then
      Continue;
    Target := IncludeTrailingPathDelimiter(OutDir) + Base + '_' +
      IntToStr(Layer.Width) + 'x' + IntToStr(Layer.Height) + '.png';
    if not SaveImageFile(Target, Layer, 95, Err) then Continue;
    Inc(Extracted);
    if FilesJson <> '' then FilesJson := FilesJson + ',';
    FilesJson := FilesJson + '"' + JsonEscape(ExpandFileName(Target)) + '"';
    if LayersJson <> '' then LayersJson := LayersJson + ',';
    LayersJson := LayersJson + '{"width":' + IntToStr(Layer.Width) + ',"height":' +
      IntToStr(Layer.Height) + ',"file":"' + JsonEscape(ExpandFileName(Target)) + '"}';
  end;
  Result := '{"ok":true,"action":"extract_ico","ico":"' + JsonEscape(ExpandFileName(IcoPath)) +
    '","outDir":"' + JsonEscape(ExpandFileName(OutDir)) + '","count":' +
    IntToStr(Extracted) + ',"files":[' + FilesJson + '],"layers":[' + LayersJson + ']}';
end;

function BatchConvertJSON(const Folder, FormatName: string; OutDir: string; Quality, Size: Integer): string;
var
  Files: TStringList;
  I, OkCount, FailCount, N: Integer;
  Ext, Target, Base, Err: string;
  Img, OutImg: TRgbaImage;
  ItemsJson, ErrorsJson: string;
  DstDir: string;
begin
  if Trim(Folder) = '' then
    Exit('{"ok":false,"error":"folder_required","errorCode":400}');
  if not DirectoryExists(Folder) then
    Exit('{"ok":false,"error":"folder_not_found","errorCode":404,"folder":"' + JsonEscape(Folder) + '"}');
  if Trim(OutDir) = '' then OutDir := IncludeTrailingPathDelimiter(Folder) + 'converted';
  Ext := ResolveFormatExt(FormatName, '');
  if Ext = '' then
    Exit('{"ok":false,"error":"unsupported_format","errorCode":400,"format":"' + JsonEscape(FormatName) + '"}');
  Files := TStringList.Create;
  try
    ScanMediaFiles(Folder, Files, 2000);
    ForceDirectories(OutDir);
    OkCount := 0; FailCount := 0; ItemsJson := ''; ErrorsJson := '';
    for I := 0 to Files.Count - 1 do
    begin
      if IsVideoMedia(Files[I]) then Continue;
      if LoadImageFile(Files[I], Img, Err) then
      begin
        if Size > 0 then
          OutImg := FitSquareImage(Img, Size, 'fit')
        else
          OutImg := Img;
        Base := ChangeFileExt(ExtractFileName(Files[I]), '');
        Target := IncludeTrailingPathDelimiter(OutDir) + Base + Ext;
        if Ext = '.ico' then
        begin
          WriteIcoFile(Target, OutImg, ParseSizeInts('16,24,32,48,64,128,256'), 'fit');
          DstDir := Target;
        end
        else if SaveImageFile(Target, OutImg, Max(1, Quality), Err) then
          DstDir := Target
        else
        begin
          Inc(FailCount);
          if ErrorsJson <> '' then ErrorsJson := ErrorsJson + ',';
          ErrorsJson := ErrorsJson + '{"src":"' + JsonEscape(Files[I]) + '","error":"' + JsonEscape(Err) + '"}';
          Continue;
        end;
        Inc(OkCount);
        if ItemsJson <> '' then ItemsJson := ItemsJson + ',';
        ItemsJson := ItemsJson + '{"src":"' + JsonEscape(ExpandFileName(Files[I])) + '","dst":"' +
          JsonEscape(ExpandFileName(DstDir)) + '"}';
      end
      else
      begin
        Inc(FailCount);
        if ErrorsJson <> '' then ErrorsJson := ErrorsJson + ',';
        ErrorsJson := ErrorsJson + '{"src":"' + JsonEscape(Files[I]) + '","error":"' + JsonEscape(Err) + '"}';
      end;
    end;
    N := Files.Count;
    Result := '{"ok":true,"action":"batch_convert","folder":"' + JsonEscape(ExpandFileName(Folder)) +
      '","outDir":"' + JsonEscape(ExpandFileName(OutDir)) + '","scanned":' + IntToStr(N) +
      ',"converted":' + IntToStr(OkCount) + ',"failed":' + IntToStr(FailCount) +
      ',"items":[' + ItemsJson + '],"errors":[' + ErrorsJson + ']}';
  finally
    Files.Free;
  end;
end;

function IconSetJSON(const Src: string; OutDir, BaseName: string): string;
var
  Img, OutImg: TRgbaImage;
  Err, Name, Target, FilesJson, IcoPath: string;
  Sizes: TIntegerArrayOf;
  I: Integer;
begin
  if Trim(Src) = '' then
    Exit('{"ok":false,"error":"src_required","errorCode":400}');
  if not FileExists(Src) then
    Exit('{"ok":false,"error":"file_not_found","errorCode":404}');
  if not LoadImageFile(Src, Img, Err) then
    Exit('{"ok":false,"error":"' + JsonEscape(Err) + '","errorCode":422}');
  if Trim(OutDir) = '' then OutDir := ExtractFileDir(ExpandFileName(Src));
  if Trim(BaseName) = '' then BaseName := ChangeFileExt(ExtractFileName(Src), '');
  ForceDirectories(OutDir);
  Name := BaseName;
  FilesJson := '';
  Sizes := ParseSizeInts('16,24,32,48,64,128,256');
  IcoPath := IncludeTrailingPathDelimiter(OutDir) + Name + '.ico';
  WriteIcoFile(IcoPath, Img, Sizes, 'fit');
  FilesJson := '"' + JsonEscape(ExpandFileName(IcoPath)) + '"';
  for I := 0 to High(Sizes) do
  begin
    OutImg := FitSquareImage(Img, Sizes[I], 'fit');
    Target := IncludeTrailingPathDelimiter(OutDir) + Name + '_' + IntToStr(Sizes[I]) + '.png';
    if SaveImageFile(Target, OutImg, 95, Err) then
    begin
      FilesJson := FilesJson + ',"' + JsonEscape(ExpandFileName(Target)) + '"';
    end;
  end;
  OutImg := FitSquareImage(Img, 512, 'fit');
  Target := IncludeTrailingPathDelimiter(OutDir) + Name + '_512.png';
  if SaveImageFile(Target, OutImg, 95, Err) then
    FilesJson := FilesJson + ',"' + JsonEscape(ExpandFileName(Target)) + '"';
  Result := '{"ok":true,"action":"icon_set","source":"' + JsonEscape(ExpandFileName(Src)) +
    '","outDir":"' + JsonEscape(ExpandFileName(OutDir)) + '","ico":"' + JsonEscape(ExpandFileName(IcoPath)) +
    '","files":[' + FilesJson + ']}';
end;

function ImagingSelfcheckJSON: string;
var
  TmpDir, PngA, PngB, IcoA, JpgA: string;
  Img, Loaded: TRgbaImage;
  OK, OkSave, OkInfo, OkIco, OkExtract, OkJpg: Boolean;
  I: Integer;
  Meta: TImageMeta;
  Ints: TIntegerArrayOf;
  List: TList;
  Err: string;
begin
  TmpDir := IncludeTrailingPathDelimiter(GetTempDir) + 'ziconstudio-selfcheck-' + IntToStr(GetProcessID);
  ForceDirectories(TmpDir);
  PngA := IncludeTrailingPathDelimiter(TmpDir) + 'probe.png';
  PngB := IncludeTrailingPathDelimiter(TmpDir) + 'probe_out.png';
  IcoA := IncludeTrailingPathDelimiter(TmpDir) + 'probe.ico';
  JpgA := IncludeTrailingPathDelimiter(TmpDir) + 'probe.jpg';
  OkSave := False; OkInfo := False; OkIco := False; OkExtract := False; OkJpg := False;
  try
    Img := MakeRgbaImage(64, 48);
    for I := 0 to 64 * 48 - 1 do
    begin
      Img.Data[I * 4] := Byte((I mod 64) * 4);
      Img.Data[I * 4 + 1] := Byte((I div 64) * 5);
      Img.Data[I * 4 + 2] := 180;
      Img.Data[I * 4 + 3] := 255;
    end;
    OkSave := SaveImageFile(PngA, Img, 95, Err) and LoadImageFile(PngA, Loaded, Err) and
      (Loaded.Width = 64) and (Loaded.Height = 48);
    OkInfo := ReadImageMeta(PngA, Meta) and (Meta.Width = 64) and (Meta.Height = 48) and (Meta.Format = 'PNG');
    Ints := ParseSizeInts('16,32,48,256');
    WriteIcoFile(IcoA, Img, Ints, 'fit');
    List := TList.Create;
    try
      OkIco := ReadImageMeta(IcoA, Meta) and (Meta.Format = 'ICO') and (Meta.Layers = 4) and
        (Meta.Width = 256) and (Meta.Height = 256);
    finally
      List.Free;
    end;
    OkExtract := Pos('"ok":true', ExtractIcoJSON(IcoA, IncludeTrailingPathDelimiter(TmpDir) + 'ico_out')) > 0;
    OkJpg := SaveImageFile(JpgA, Img, 88, Err) and FileExists(JpgA) and (FileSizeOf(JpgA) > 100);
    OK := OkSave and OkInfo and OkIco and OkExtract and OkJpg;
    Result := '{"ok":' + BoolJson(OK) + ',"status":"' + IfThenStr(OK, 'PASS', 'FAIL') + '","checks":[' +
      '{"name":"png_save_load_64x48","ok":' + BoolJson(OkSave) + '},' +
      '{"name":"image_meta_png","ok":' + BoolJson(OkInfo) + '},' +
      '{"name":"ico_compile_4_layers","ok":' + BoolJson(OkIco) + '},' +
      '{"name":"ico_extract_layers","ok":' + BoolJson(OkExtract) + '},' +
      '{"name":"jpeg_export","ok":' + BoolJson(OkJpg) + '}]}';
  finally
    if FileExists(PngA) then DeleteFile(PngA);
    if FileExists(PngB) then DeleteFile(PngB);
    if FileExists(IcoA) then DeleteFile(IcoA);
    if FileExists(JpgA) then DeleteFile(JpgA);
    RemoveDir(TmpDir);
  end;
end;

end.
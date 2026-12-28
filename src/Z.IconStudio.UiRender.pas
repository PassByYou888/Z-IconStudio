unit Z.IconStudio.UiRender;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, Graphics, Z.IconStudio.Imaging;

{ Render an RGBA image into a 32-bit TBitmap scaled (nearest neighbour) and
  alpha-blended over Bg. Caller owns the returned bitmap. }
function RgbaToBitmap(const Img: TRgbaImage; DstW, DstH: Integer; Bg: TColor): TBitmap;

{ Render an RGBA image into an existing bitmap (resized as needed). }
procedure RgbaToBitmapInto(const Img: TRgbaImage; B: TBitmap; DstW, DstH: Integer; Bg: TColor);

implementation

uses LCLType, Math;

procedure RgbaToBitmapInto(const Img: TRgbaImage; B: TBitmap; DstW, DstH: Integer; Bg: TColor);
var
  X, Y, SX, SY, P, Br, BgR, BgG, BgB: Integer;
  A, R, G, Bl: Integer;
  Line: PByte;
begin
  if DstW < 1 then DstW := 1;
  if DstH < 1 then DstH := 1;
  if (B.Width <> DstW) or (B.Height <> DstH) or (B.PixelFormat <> pf32bit) then
  begin
    B.PixelFormat := pf32bit;
    B.SetSize(DstW, DstH);
  end;
  BgR := Red(Bg);
  BgG := Green(Bg);
  BgB := Blue(Bg);
  if (Img.Width < 1) or (Img.Height < 1) or (Length(Img.Data) < Img.Width * Img.Height * 4) then
  begin
    for Y := 0 to DstH - 1 do
    begin
      Line := B.ScanLine[Y];
      for X := 0 to DstW - 1 do
      begin
        PByte(Line)[X * 4] := BgB;
        PByte(Line)[X * 4 + 1] := BgG;
        PByte(Line)[X * 4 + 2] := BgR;
        PByte(Line)[X * 4 + 3] := 0;
      end;
    end;
    Exit;
  end;
  for Y := 0 to DstH - 1 do
  begin
    SY := (Y * Img.Height) div DstH;
    if SY >= Img.Height then SY := Img.Height - 1;
    Line := B.ScanLine[Y];
    for X := 0 to DstW - 1 do
    begin
      SX := (X * Img.Width) div DstW;
      if SX >= Img.Width then SX := Img.Width - 1;
      P := (SY * Img.Width + SX) * 4;
      R := Img.Data[P];
      G := Img.Data[P + 1];
      Bl := Img.Data[P + 2];
      A := Img.Data[P + 3];
      Br := (R * A + BgR * (255 - A)) div 255;
      R := (G * A + BgG * (255 - A)) div 255;
      Bl := (Bl * A + BgB * (255 - A)) div 255;
      PByte(Line)[X * 4] := Byte(Bl);
      PByte(Line)[X * 4 + 1] := Byte(R);
      PByte(Line)[X * 4 + 2] := Byte(Br);
      PByte(Line)[X * 4 + 3] := 0;
    end;
  end;
end;

function RgbaToBitmap(const Img: TRgbaImage; DstW, DstH: Integer; Bg: TColor): TBitmap;
begin
  Result := TBitmap.Create;
  Result.PixelFormat := pf32bit;
  Result.SetSize(Max(1, DstW), Max(1, DstH));
  RgbaToBitmapInto(Img, Result, DstW, DstH, Bg);
end;

end.


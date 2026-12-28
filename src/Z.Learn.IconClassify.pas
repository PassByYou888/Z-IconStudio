{
  ==============================================================================
  Z.Learn.IconClassify - portable icon / small-image classifier core
  ==============================================================================
  Dependency-free Pascal library (FPC 3.2.x + Delphi 10.4+ / Windows + Linux).

  Design goals:
    * One source, both compilers, no CoreLibrary / ALGLIB dependency.
    * Millisecond-scale coarse classification for program icons and small
      images (ICO/PNG/JPG/BMP/GIF/TGA/TIFF decoded by the host).
    * 19 interpretable features aligned with CVTool feature families
      (alpha coverage, saturation, HSV/luma histograms, gradients, symmetry).
    * Explainable rule tree for asset role + coarse style, plus a compact
      standardized nearest-prototype (kNN, learn-style) confidence check.
    * Fine-grained style / open-world semantics are intentionally left to the
      host's LLM gray-zone fallback; this unit flags NeedLLM.

  Input is a top-down RGBA8 buffer. The caller should aspect-fit the decoded
  image into a 64x64 transparent canvas (Z.IconStudio.Imaging.FitSquareImage)
  before calling ZicExtractFeatures.
  ==============================================================================
}
unit Z.Learn.IconClassify;

{$IFDEF FPC}
  {$MODE OBJFPC}
  {$H+}
{$ENDIF}
{$IFDEF FPC}
  {$CODEPAGE UTF8}
{$ENDIF}

interface

uses
  SysUtils, Math;

const
  ZicVersion = '1.0';
  ZicCanvasSize = 64;
  ZicFeatureCount = 19;

  { Role keys }
  ZicRoleUiGlyph = 'ui_glyph';
  ZicRoleColorTile = 'color_tile';
  ZicRoleBanner = 'banner';
  ZicRolePhoto = 'photo';
  ZicRolePending = 'pending';

  { Coarse style keys }
  ZicStyleLineArt = 'line_art';
  ZicStyleGlyphMulticolor = 'glyph_multicolor';
  ZicStyleFlatColor = 'flat_color';
  ZicStyleGradientOrRich = 'gradient_or_rich';
  ZicStylePhotoBanner = 'photo_banner';
  ZicStyleFlatBanner = 'flat_banner';
  ZicStyleLightPhoto = 'light_photo';
  ZicStyleDarkPhoto = 'dark_photo';
  ZicStyleUnknown = 'unknown';

type
  TZicIntArray = array of Integer;

  TZicFeatures = record
    AspectAbsLog: Double;
    TransparentRatio: Double;
    SemiRatio: Double;
    BBoxFill: Double;
    ContentFill: Double;
    CenterOffset: Double;
    SatMean: Double;
    SatStd: Double;
    ValMean: Double;
    MonoRatio: Double;
    HueEntropy: Double;
    GrayEntropy: Double;
    UniqueColorRatio: Double;
    EdgeDensity: Double;
    GradMean: Double;
    FlatRatio: Double;
    HighlightRatio: Double;
    ShadowRatio: Double;
    SymmetryDiff: Double;
    DominantR: Byte;
    DominantG: Byte;
    DominantB: Byte;
  end;

  TZicResult = record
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
    HasAlpha: Boolean;
    KNNRole: string;
    KNNDistance: Double;
  end;

{ Feature extraction from a top-down RGBA8 buffer. }
function ZicExtractFeatures(AWidth, AHeight: Integer; AData: PByte;
  AOrigWidth, AOrigHeight: Integer): TZicFeatures;

{ Classify pre-extracted features. OrigWidth/OrigHeight refine aspect ratio. }
function ZicClassifyFeatures(const F: TZicFeatures;
  AOrigWidth, AOrigHeight: Integer): TZicResult;

{ End-to-end helper for a 64x64 canvas buffer. }
function ZicClassifyRgba(AWidth, AHeight: Integer; AData: PByte;
  AOrigWidth, AOrigHeight: Integer): TZicResult;

{ Feature access by index in ZicFeatureCount order. }
function ZicFeatureValue(const F: TZicFeatures; Index: Integer): Double;
function ZicFeatureName(Index: Integer): string;

{ The compact nearest-prototype (1-NN) baseline, exposed for diagnostics. }
function ZicNearestPrototypeRole(const F: TZicFeatures; out Distance: Double): string;

implementation

function ZicFeatureName(Index: Integer): string;
begin
  case Index of
    0: Result := 'aspect_abs_log';
    1: Result := 'transparent_ratio';
    2: Result := 'semi_ratio';
    3: Result := 'bbox_fill';
    4: Result := 'content_fill';
    5: Result := 'center_offset';
    6: Result := 'sat_mean';
    7: Result := 'sat_std';
    8: Result := 'val_mean';
    9: Result := 'mono_ratio';
    10: Result := 'hue_entropy';
    11: Result := 'gray_entropy';
    12: Result := 'unique_color_ratio';
    13: Result := 'edge_density';
    14: Result := 'grad_mean';
    15: Result := 'flat_ratio';
    16: Result := 'highlight_ratio';
    17: Result := 'shadow_ratio';
    18: Result := 'symmetry_diff';
  else
    Result := '';
  end;
end;

function ZicFeatureValue(const F: TZicFeatures; Index: Integer): Double;
begin
  case Index of
    0: Result := F.AspectAbsLog;
    1: Result := F.TransparentRatio;
    2: Result := F.SemiRatio;
    3: Result := F.BBoxFill;
    4: Result := F.ContentFill;
    5: Result := F.CenterOffset;
    6: Result := F.SatMean;
    7: Result := F.SatStd;
    8: Result := F.ValMean;
    9: Result := F.MonoRatio;
    10: Result := F.HueEntropy;
    11: Result := F.GrayEntropy;
    12: Result := F.UniqueColorRatio;
    13: Result := F.EdgeDensity;
    14: Result := F.GradMean;
    15: Result := F.FlatRatio;
    16: Result := F.HighlightRatio;
    17: Result := F.ShadowRatio;
    18: Result := F.SymmetryDiff;
  else
    Result := 0.0;
  end;
end;

function ClampD(V, Lo, Hi: Double): Double;
begin
  if V < Lo then Result := Lo
  else if V > Hi then Result := Hi
  else Result := V;
end;

function SafeLum(R, G, B: Double): Double;
begin
  Result := 0.299 * R + 0.587 * G + 0.114 * B;
end;

function EntropyOfCounts(const Counts: array of Double): Double;
var
  I: Integer;
  Sum, P: Double;
begin
  Sum := 0.0;
  for I := Low(Counts) to High(Counts) do Sum := Sum + Counts[I];
  if Sum <= 0.0 then Exit(0.0);
  Result := 0.0;
  for I := Low(Counts) to High(Counts) do
    if Counts[I] > 0.0 then
    begin
      P := Counts[I] / Sum;
      Result := Result - P * Log2(P);
    end;
end;

function ZicExtractFeatures(AWidth, AHeight: Integer; AData: PByte;
  AOrigWidth, AOrigHeight: Integer): TZicFeatures;
var
  I, X, Y, P, N, VisN, XMin, YMin, XMax, YMax, BW, BH, QI, BestQ, J: Integer;
  R8, G8, B8, A8, Qr, Qg, Qb: Integer;
  R, G, B, MaxC, MinC, Delta, Sat, Val, Hue: Double;
  SumX, SumY, Cx, Cy: Double;
  SatSum, SatSq, ValSum, LumSum: Double;
  EdgeN, FlatN, HighlightN, ShadowN, MonoN, SemiN: Double;
  GradSum, SymH, SymV, SymN, SymSum: Double;
  Dx, Dy, Gm: Double;
  LumGrid: array of Double;
  HueHist: array[0..11] of Double;
  GrayHist: array[0..255] of Double;
  QBins: array of Integer;
  QrSum, QgSum, QbSum: array of Double;
  Visible: array of Boolean;
  PH, PV: Integer;
  UH: Boolean;
  DomR, DomG, DomB: Double;
begin
  FillChar(Result, SizeOf(Result), 0);
  if (AWidth <= 0) or (AHeight <= 0) or (AData = nil) then
  begin
    Result.ValMean := 0.0;
    Exit;
  end;
  if AOrigWidth <= 0 then AOrigWidth := AWidth;
  if AOrigHeight <= 0 then AOrigHeight := AHeight;

  Result.AspectAbsLog := Abs(Ln(Max(1e-6, AOrigWidth / Max(1, AOrigHeight))));

  SetLength(LumGrid, AWidth * AHeight);
  SetLength(Visible, AWidth * AHeight);
  SetLength(QBins, 4096);
  SetLength(QrSum, 4096);
  SetLength(QgSum, 4096);
  SetLength(QbSum, 4096);
  for I := 0 to 4095 do
  begin
    QBins[I] := 0;
    QrSum[I] := 0.0;
    QgSum[I] := 0.0;
    QbSum[I] := 0.0;
  end;
  for I := 0 to 11 do HueHist[I] := 0.0;
  for I := 0 to 255 do GrayHist[I] := 0.0;

  XMin := AWidth;
  YMin := AHeight;
  XMax := -1;
  YMax := -1;
  VisN := 0;
  SumX := 0.0;
  SumY := 0.0;
  SatSum := 0.0;
  ValSum := 0.0;
  LumSum := 0.0;
  EdgeN := 0.0;
  FlatN := 0.0;
  HighlightN := 0.0;
  ShadowN := 0.0;
  MonoN := 0.0;
  SemiN := 0.0;
  GradSum := 0.0;

  { Pass 1: decode pixel properties, build luminance grid and visibility mask. }
  for Y := 0 to AHeight - 1 do
    for X := 0 to AWidth - 1 do
    begin
      P := (Y * AWidth + X) * 4;
      R8 := AData[P];
      G8 := AData[P + 1];
      B8 := AData[P + 2];
      A8 := AData[P + 3];
      R := R8 / 255.0;
      G := G8 / 255.0;
      B := B8 / 255.0;
      LumGrid[Y * AWidth + X] := SafeLum(R, G, B);
      Visible[Y * AWidth + X] := A8 >= 16;
      if A8 >= 16 then
      begin
        Inc(VisN);
        SumX := SumX + X;
        SumY := SumY + Y;
        if X < XMin then XMin := X;
        if X > XMax then XMax := X;
        if Y < YMin then YMin := Y;
        if Y > YMax then YMax := Y;

        MaxC := R;
        if G > MaxC then MaxC := G;
        if B > MaxC then MaxC := B;
        MinC := R;
        if G < MinC then MinC := G;
        if B < MinC then MinC := B;
        Delta := MaxC - MinC;
        if MaxC > 1e-6 then Sat := Delta / MaxC else Sat := 0.0;
        Val := MaxC;

        SatSum := SatSum + Sat;
        ValSum := ValSum + Val;
        LumSum := LumSum + LumGrid[Y * AWidth + X];
        if Sat < 0.12 then MonoN := MonoN + 1.0;
        if Val > 0.85 then
          if Sat < 0.30 then HighlightN := HighlightN + 1.0;
        if Val < 0.20 then ShadowN := ShadowN + 1.0;

        if Delta > 1e-6 then
        begin
          if (MaxC = R) and (MaxC >= G) and (MaxC >= B) then
            Hue := (G - B) / Delta
          else if MaxC = G then
            Hue := (B - R) / Delta + 2.0
          else
            Hue := (R - G) / Delta + 4.0;
          Hue := Hue / 6.0;
          while Hue < 0.0 do Hue := Hue + 1.0;
          while Hue >= 1.0 do Hue := Hue - 1.0;
          if Sat > 0.12 then
          begin
            QI := Trunc(Hue * 12.0);
            if QI < 0 then QI := 0;
            if QI > 11 then QI := 11;
            HueHist[QI] := HueHist[QI] + 1.0;
          end;
        end;

        QI := Round(SafeLum(R, G, B) * 255.0);
        if QI < 0 then QI := 0;
        if QI > 255 then QI := 255;
        GrayHist[QI] := GrayHist[QI] + 1.0;

        Qr := Round(R * 15.0);
        Qg := Round(G * 15.0);
        Qb := Round(B * 15.0);
        if Qr < 0 then Qr := 0 else if Qr > 15 then Qr := 15;
        if Qg < 0 then Qg := 0 else if Qg > 15 then Qg := 15;
        if Qb < 0 then Qb := 0 else if Qb > 15 then Qb := 15;
        J := Qr * 256 + Qg * 16 + Qb;
        Inc(QBins[J]);
        QrSum[J] := QrSum[J] + R8;
        QgSum[J] := QgSum[J] + G8;
        QbSum[J] := QbSum[J] + B8;
      end;
    end;

  N := VisN;
  if N <= 0 then
  begin
    Result.TransparentRatio := 1.0;
    Result.SatStd := 0.0;
    Result.ValMean := 0.0;
    Exit;
  end;

  Result.TransparentRatio := (AWidth * AHeight - VisN) / (AWidth * AHeight);

  { Pass 2: semi-transparent ratio and gradient statistics on visible pixels. }
  for Y := 0 to AHeight - 1 do
    for X := 0 to AWidth - 1 do
    begin
      P := (Y * AWidth + X) * 4;
      A8 := AData[P + 3];
      if A8 >= 16 then
      begin
        if A8 < 242 then SemiN := SemiN + 1.0;
        if X > 0 then Dx := Abs(LumGrid[Y * AWidth + X] - LumGrid[Y * AWidth + X - 1])
        else Dx := 0.0;
        if Y > 0 then Dy := Abs(LumGrid[Y * AWidth + X] - LumGrid[(Y - 1) * AWidth + X])
        else Dy := 0.0;
        if Dx > Dy then Gm := Dx else Gm := Dy;
        GradSum := GradSum + Gm;
        if Gm > 0.08 then EdgeN := EdgeN + 1.0;
        if Gm < 0.015 then FlatN := FlatN + 1.0;
      end;
    end;

  { Pass 3: symmetry against horizontal mirror and vertical mirror over union mask. }
  SymH := 0.0;
  SymV := 0.0;
  SymN := 0.0;
  SymSum := 0.0;
  for Y := 0 to AHeight - 1 do
    for X := 0 to AWidth - 1 do
    begin
      P := (Y * AWidth + X) * 4;
      PH := (Y * AWidth + (AWidth - 1 - X)) * 4;
      PV := ((AHeight - 1 - Y) * AWidth + X) * 4;
      UH := Visible[Y * AWidth + X] or Visible[Y * AWidth + (AWidth - 1 - X)];
      if UH then
      begin
        SymH := SymH + Abs(AData[P] - AData[PH]) + Abs(AData[P + 1] - AData[PH + 1]) +
          Abs(AData[P + 2] - AData[PH + 2]) + Abs(AData[P + 3] - AData[PH + 3]);
        SymN := SymN + 1.0;
      end;
      if Visible[Y * AWidth + X] or Visible[(AHeight - 1 - Y) * AWidth + X] then
      begin
        SymV := SymV + Abs(AData[P] - AData[PV]) + Abs(AData[P + 1] - AData[PV + 1]) +
          Abs(AData[P + 2] - AData[PV + 2]) + Abs(AData[P + 3] - AData[PV + 3]);
        SymSum := SymSum + 1.0;
      end;
    end;
  if SymN > 0.0 then SymH := SymH / (SymN * 4.0 * 255.0) else SymH := 0.0;
  if SymSum > 0.0 then SymV := SymV / (SymSum * 4.0 * 255.0) else SymV := 0.0;

  { Color and alpha statistics. }
  Result.SemiRatio := SemiN / N;
  Result.SatMean := SatSum / N;
  SatSq := 0.0;
  for Y := 0 to AHeight - 1 do
    for X := 0 to AWidth - 1 do
    begin
      P := (Y * AWidth + X) * 4;
      if AData[P + 3] >= 16 then
      begin
        R := AData[P] / 255.0;
        G := AData[P + 1] / 255.0;
        B := AData[P + 2] / 255.0;
        MaxC := R;
        if G > MaxC then MaxC := G;
        if B > MaxC then MaxC := B;
        MinC := R;
        if G < MinC then MinC := G;
        if B < MinC then MinC := B;
        Delta := MaxC - MinC;
        if MaxC > 1e-6 then Sat := Delta / MaxC else Sat := 0.0;
        SatSq := SatSq + Sqr(Sat - Result.SatMean);
      end;
    end;
  Result.SatStd := Sqrt(SatSq / N);
  Result.ValMean := ValSum / N;
  Result.MonoRatio := MonoN / N;
  Result.HueEntropy := EntropyOfCounts(HueHist);
  Result.GrayEntropy := EntropyOfCounts(GrayHist);

  BW := XMax - XMin + 1;
  BH := YMax - YMin + 1;
  if BW < 1 then BW := 1;
  if BH < 1 then BH := 1;
  Result.BBoxFill := (BW * BH) / (AWidth * AHeight);
  Result.ContentFill := N / (BW * BH);
  Cx := SumX / N;
  Cy := SumY / N;
  Result.CenterOffset := Sqrt(Sqr(Cx - (AWidth - 1) / 2.0) + Sqr(Cy - (AHeight - 1) / 2.0)) /
    (AWidth / 2.0);

  BestQ := 0;
  for I := 0 to 4095 do
    if QBins[I] > QBins[BestQ] then BestQ := I;
  if QBins[BestQ] > 0 then
  begin
    DomR := QrSum[BestQ] / QBins[BestQ];
    DomG := QgSum[BestQ] / QBins[BestQ];
    DomB := QbSum[BestQ] / QBins[BestQ];
    Result.DominantR := Round(ClampD(DomR, 0.0, 255.0));
    Result.DominantG := Round(ClampD(DomG, 0.0, 255.0));
    Result.DominantB := Round(ClampD(DomB, 0.0, 255.0));
  end;

  { Count occupied quantized-color bins. }
  QI := 0;
  for I := 0 to 4095 do
    if QBins[I] > 0 then Inc(QI);
  Result.UniqueColorRatio := QI / N;

  Result.EdgeDensity := EdgeN / N;
  Result.GradMean := GradSum / N;
  Result.FlatRatio := FlatN / N;
  Result.HighlightRatio := HighlightN / N;
  Result.ShadowRatio := ShadowN / N;
  Result.SymmetryDiff := 0.5 * (SymH + SymV);

  { Dominant color is assembled by the host from the returned field? Keep
    the hex string deterministic using the passed buffer later in classify. }
end;

function ZicNearestPrototypeRole(const F: TZicFeatures; out Distance: Double): string;
type
  TProto = record
    Role: string;
    V: array[0..6] of Double;
  end;
const
  { Compact standardized prototypes fitted on the 130-file exploratory corpus:
    aspect_abs_log, transparent_ratio, sat_mean, sat_std, flat_ratio,
    center_offset, symmetry_diff. }
  Probes: array[0..2] of TProto = (
    (Role: 'ui_glyph';
      V: (0.05, 0.70, 0.12, 0.02, 0.68, 0.12, 0.06)),
    (Role: 'color_tile';
      V: (0.05, 0.04, 0.65, 0.22, 0.42, 0.04, 0.10)),
    (Role: 'banner';
      V: (0.58, 0.44, 0.49, 0.21, 0.28, 0.06, 0.20))
  );
  Scales: array[0..6] of Double = (0.25, 0.30, 0.25, 0.12, 0.25, 0.15, 0.15);
var
  I, J: Integer;
  V: array[0..6] of Double;
  D: Double;
  Best: string;
  BestD: Double;
begin
  V[0] := F.AspectAbsLog;
  V[1] := F.TransparentRatio;
  V[2] := F.SatMean;
  V[3] := F.SatStd;
  V[4] := F.FlatRatio;
  V[5] := F.CenterOffset;
  V[6] := F.SymmetryDiff;

  Best := '';
  BestD := 1.0e30;
  for I := 0 to High(Probes) do
  begin
    D := 0.0;
    for J := 0 to 6 do
      D := D + Sqr((V[J] - Probes[I].V[J]) / Scales[J]);
    if D < BestD then
    begin
      BestD := D;
      Best := Probes[I].Role;
    end;
  end;
  Distance := Sqrt(BestD);
  Result := Best;
end;

function ZicClassifyFeatures(const F: TZicFeatures;
  AOrigWidth, AOrigHeight: Integer): TZicResult;
var
  Aspect: Double;
  KnnRole: string;
  KnnDist, Conf: Double;
  KNNDisagree: Boolean;
begin
  Result.Role := ZicRolePending;
  Result.Style := ZicStyleUnknown;
  Result.Theme := 'neutral';
  Result.Subject := '';
  Result.Tags := '';
  Result.Source := 'rules-' + ZicVersion;
  Result.Reason := '';
  Result.DominantHex := Format('#%.2x%.2x%.2x',
    [F.DominantR, F.DominantG, F.DominantB]);
  Result.Confidence := 0.0;
  Result.NeedLLM := True;
  Result.HasAlpha := F.TransparentRatio > 0.001;
  Result.KNNRole := '';
  Result.KNNDistance := 0.0;

  if (AOrigWidth > 0) and (AOrigHeight > 0) then
    Aspect := Abs(Ln(Max(1e-6, AOrigWidth / Max(1, AOrigHeight))))
  else
    Aspect := F.AspectAbsLog;

  KnnRole := ZicNearestPrototypeRole(F, KnnDist);
  Result.KNNRole := KnnRole;
  Result.KNNDistance := KnnDist;
  KNNDisagree := False;
  Conf := 0.0;

  { Rule tree: a wide image is a banner/photo asset first. 0.24 covers 4:3
    and wider banners while keeping square icons out. }
  if Aspect > 0.24 then
  begin
    Result.Role := ZicRoleBanner;
    if F.SatStd > 0.18 then
      Result.Style := ZicStylePhotoBanner
    else
      Result.Style := ZicStyleFlatBanner;
    Conf := 0.92;
    Result.Reason := 'aspect>0.24';
  end
  else if F.TransparentRatio > 0.15 then
  begin
    if F.SatStd < 0.05 then
    begin
      Result.Role := ZicRoleUiGlyph;
      Result.Style := ZicStyleLineArt;
      Conf := 0.90;
      if F.SatStd < 0.015 then Conf := Conf + 0.05;
      if F.TransparentRatio > 0.25 then Conf := Conf + 0.02;
      if F.MonoRatio > 0.70 then Conf := Conf + 0.02;
      Result.Reason := 'transparent+mono-sat-std';
    end
    else
    begin
      Result.Role := ZicRoleUiGlyph;
      Result.Style := ZicStyleGlyphMulticolor;
      Conf := 0.78;
      Result.Reason := 'transparent+multicolor';
    end;
  end
  else
  begin
    { Opaque or nearly opaque square/near-square tile. }
    if F.SatMean > 0.20 then
    begin
      Result.Role := ZicRoleColorTile;
      if (F.FlatRatio > 0.42) and (F.EdgeDensity < 0.22) then
      begin
        Result.Style := ZicStyleFlatColor;
        Conf := 0.90;
        Result.Reason := 'opaque+color+flat';
      end
      else
      begin
        Result.Style := ZicStyleGradientOrRich;
        Conf := 0.78;
        Result.Reason := 'opaque+color+rich';
      end;
    end
    else
    begin
      Result.Role := ZicRolePhoto;
      if F.ValMean > 0.72 then
      begin
        Result.Style := ZicStyleLightPhoto;
        Conf := 0.74;
        Result.Reason := 'opaque+low-sat+light';
      end
      else
      begin
        Result.Style := ZicStyleDarkPhoto;
        Conf := 0.74;
        Result.Reason := 'opaque+low-sat+dark';
      end;
    end;
  end;

  { Prototype kNN disagreement lowers confidence slightly and routes to LLM. }
  if (KnnRole <> '') and (KnnRole <> Result.Role) then
  begin
    KNNDisagree := True;
    Conf := Conf - 0.08;
    Result.Reason := Result.Reason + ';knn=' + KnnRole;
  end;
  Conf := ClampD(Conf, 0.35, 0.98);
  Result.Confidence := Conf;
  Result.NeedLLM := (Conf < 0.86) or KNNDisagree;

  { Theme is a display-only axis; never routes to LLM by itself. }
  if (Result.Role = ZicRoleUiGlyph) and (Result.Style = ZicStyleLineArt) then
  begin
    if F.ValMean > 0.62 then Result.Theme := 'light'
    else Result.Theme := 'dark';
  end
  else if F.SatMean > 0.25 then
    Result.Theme := 'colorful'
  else if F.ValMean > 0.62 then
    Result.Theme := 'light'
  else
    Result.Theme := 'dark';
end;

function ZicClassifyRgba(AWidth, AHeight: Integer; AData: PByte;
  AOrigWidth, AOrigHeight: Integer): TZicResult;
var
  F: TZicFeatures;
begin
  F := ZicExtractFeatures(AWidth, AHeight, AData, AOrigWidth, AOrigHeight);
  Result := ZicClassifyFeatures(F, AOrigWidth, AOrigHeight);
end;

end.
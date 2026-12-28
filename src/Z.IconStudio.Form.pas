unit Z.IconStudio.Form;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, Types, LCLType, Graphics, Forms, Controls, StdCtrls, ExtCtrls,
  Grids, ComCtrls, Dialogs, Clipbrd, Math, Z.IconStudio.Types, Z.IconStudio.Imaging,
  Z.IconStudio.UiRender, Z.IconStudio.ImageEditor, Z.IconStudio.IcoCompiler,
  PaintFE.Editor.Host, Z.IconStudio.Integrations, Z.IconStudio.SDStudio,
  Z.IconStudio.Classify, Z.IconStudio.Service, Z.IconStudio.AiIconDialog,
  Z.IconStudio.FormatConvertForm;

type
  TMediaRec = record
    Path: string;
    Name: string;
    Category: string;
    Fmt: string;
    Kind: string;
    W: Integer;
    H: Integer;
    Bytes: Int64;
    Layers: Integer;
    LayerText: string;
    HasAlpha: Boolean;
    Classified: Boolean;
    ClassRole: string;
    ClassStyle: string;
    ClassSubject: string;
    ClassTags: string;
    ClassSource: string;
    ClassConf: Double;
    ClassNeedLLM: Boolean;
    ClassHasLLM: Boolean;
  end;

  TIconStudioForm = class(TForm)
    PanelHeader: TPanel;
    LabelTitle: TLabel;
    LabelSub: TLabel;
    PanelBadge: TPanel;
    LabelBadge: TLabel;
    PanelToolbar: TPanel;
    EditSearch: TEdit;
    ComboFormat: TComboBox;
    BtnOpenFolder: TButton;
    BtnRefresh: TButton;
    BtnFavOnly: TButton;
    BtnSort: TButton;
    BtnClear: TButton;
    BtnTheme: TButton;
    LabelToolbarHint: TLabel;
    PanelSidebar: TPanel;
    LabelSideTitle: TLabel;
    LabelSideSub: TLabel;
    ListBoxCats: TListBox;
    LabelOverviewTitle: TLabel;
    LabelStatTotal: TLabel;
    LabelStatVisible: TLabel;
    LabelStatFav: TLabel;
    LabelStatFormat: TLabel;
    LabelStatSort: TLabel;
    PanelSource: TPanel;
    LabelSourceTitle: TLabel;
    LabelSourceSub: TLabel;
    LabelSideTip: TLabel;
    PanelMain: TPanel;
    LabelGridTitle: TLabel;
    LabelGridSummary: TLabel;
    GridAssets: TDrawGrid;
    LabelEmpty: TLabel;
    PanelRight: TPanel;
    LabelInspectorTitle: TLabel;
    LabelSelName: TLabel;
    LabelSelCategory: TLabel;
    LabelSelFormat: TLabel;
    LabelSelLayers: TLabel;
    PaintBoxLarge: TPaintBox;
    LabelSelPath: TLabel;
    LabelSelDesc: TLabel;
    PanelActions: TPanel;
    BtnEditImage: TButton;
    BtnCompileIco: TButton;
    BtnExtractIco: TButton;
    BtnConvert: TButton;
    BtnFavorite: TButton;
    BtnCopyPath: TButton;
    BtnCycleSize: TButton;
    BtnPaintFE: TButton;
    BtnShotcut: TButton;
    BtnPlayMedia: TButton;
    BtnAiIcon: TButton;
    BtnChromaKey: TButton;
    BtnClassify: TButton;
    BtnAiClassify: TButton;
    LabelRightTip: TLabel;
    StatusBar1: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditSearchChange(Sender: TObject);
    procedure ComboFormatChange(Sender: TObject);
    procedure BtnOpenFolderClick(Sender: TObject);
    procedure BtnRefreshClick(Sender: TObject);
    procedure BtnFavOnlyClick(Sender: TObject);
    procedure BtnSortClick(Sender: TObject);
    procedure BtnClearClick(Sender: TObject);
    procedure BtnThemeClick(Sender: TObject);
    procedure ListBoxCatsClick(Sender: TObject);
    procedure GridAssetsDrawCell(Sender: TObject; ACol, ARow: Integer;
      ARect: TRect; State: TGridDrawState);
    procedure GridAssetsMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure GridAssetsDblClick(Sender: TObject);
    procedure PaintLargePaint(Sender: TObject);
    procedure BtnEditImageClick(Sender: TObject);
    procedure BtnCompileIcoClick(Sender: TObject);
    procedure BtnExtractIcoClick(Sender: TObject);
    procedure BtnConvertClick(Sender: TObject);
    procedure BtnFavoriteClick(Sender: TObject);
    procedure BtnCopyPathClick(Sender: TObject);
    procedure BtnCycleSizeClick(Sender: TObject);
    procedure BtnPaintFEClick(Sender: TObject);
    procedure BtnShotcutClick(Sender: TObject);
    procedure BtnPlayMediaClick(Sender: TObject);
    procedure BtnAiIconClick(Sender: TObject);
    procedure BtnChromaKeyClick(Sender: TObject);
    procedure BtnClassifyClick(Sender: TObject);
    procedure BtnAiClassifyClick(Sender: TObject);
    procedure TimerAutoTimer(Sender: TObject);
  private
    FItems: array of TMediaRec;
    FVisible: array of Integer;
    FVisibleCount: Integer;
    FThumbs: array of TBitmap;
    FSelectedItem: Integer;
    FPreviewItem: Integer;
    FPreviewOK: Boolean;
    FPreviewImg: TRgbaImage;
    FPreviewBmp: TBitmap;
    FThumbSizeIdx: Integer;
    FCats: TStringList;
    FFFavPaths: TStringList;
    FCatSel: string;
    FFmtFilter: string;
    FSearch: string;
    FFavOnly: Boolean;
    FSortMode: Integer;
    FDark: Boolean;
    FUpdating: Boolean;
    FShownOnce: Boolean;
    FScenario: Integer;
    FStartPath: string;
    FStartFile: string;
    FRootPath: string;
    FTimerAuto: TTimer;
    FTruncated: Boolean;
    procedure ApplyGridMetrics;
    procedure LayoutResponsive;
    procedure UpdateGridLayout;
    function ThBg: TColor;
    function ThPanel: TColor;
    function ThCard: TColor;
    function ThSelBg: TColor;
    function ThBorder: TColor;
    function ThText: TColor;
    function ThSub: TColor;
    function ThGridBg: TColor;
    function ThPreviewBg: TColor;
    function ThAccent: TColor;
    procedure LoadFolder(const Folder, SelectFile: string);
    procedure FreeThumbs;
    procedure RebuildVisible;
    procedure UpdateCatList;
    procedure UpdateToolbarState;
    procedure UpdateStats;
    procedure UpdateInspector;
    procedure UpdateStatusPanels;
    procedure SetMsg(const S: string);
    procedure SelectItem(Idx: Integer);
    procedure ApplyScenario(N: Integer);
    procedure ApplyTheme;
    procedure ApplyClassRecord(var It: TMediaRec; const CR: TIconClassRecord);
    procedure RefreshAll;
    function IsFav(const Path: string): Boolean;
    function GetThumb(AIdx: Integer): TBitmap;
    function FmtBytes(V: Int64): string;
    function SortLabel: string;
    function FormatLabel: string;
    function PreviewBox: Integer;
    procedure OpenEditorForSelected;
    procedure OpenCompilerForSelected;
  end;

implementation

{$R *.lfm}

function MixC(Base, OverS: TColor; Pct: Integer): TColor;
var
  R1, G1, B1, R2, G2, B2: Integer;
begin
  R1 := Red(Base); G1 := Green(Base); B1 := Blue(Base);
  R2 := Red(OverS); G2 := Green(OverS); B2 := Blue(OverS);
  R1 := (R1 * (100 - Pct) + R2 * Pct) div 100;
  G1 := (G1 * (100 - Pct) + G2 * Pct) div 100;
  B1 := (B1 * (100 - Pct) + B2 * Pct) div 100;
  Result := TColor(R1 or (G1 shl 8) or (B1 shl 16));
end;

function ClipTextToWidth(ACanvas: TCanvas; const S: string; AMaxW: Integer): string;
var
  T: string;
begin
  Result := S;
  if (ACanvas = nil) or (AMaxW <= 0) then Exit;
  if ACanvas.TextWidth(Result) <= AMaxW then Exit;
  T := Result;
  while (Length(T) > 1) and (ACanvas.TextWidth(T + '…') > AMaxW) do
    SetLength(T, Length(T) - 1);
  Result := T + '…';
end;

function WrapPathForWidth(ACanvas: TCanvas; const P: string; AMaxW: Integer): string;
var
  Rem: string;
  Cut, I: Integer;
begin
  if (ACanvas = nil) or (AMaxW <= 0) or (ACanvas.TextWidth(P) <= AMaxW) then
    Exit(P);
  Result := '';
  Rem := P;
  while Rem <> '' do
  begin
    if ACanvas.TextWidth(Rem) <= AMaxW then
    begin
      if Result <> '' then Result := Result + LineEnding;
      Result := Result + Rem;
      Break;
    end;
    Cut := 0;
    for I := 1 to Length(Rem) do
      if ACanvas.TextWidth(Copy(Rem, 1, I)) <= AMaxW then Cut := I else Break;
    if Cut < 1 then Cut := 1;
    for I := Cut downto Max(1, Cut - 16) do
      if (Rem[I] = '\') or (Rem[I] = '/') or (Rem[I] = '_') or (Rem[I] = '-') then
      begin
        Cut := I;
        Break;
      end;
    if Result <> '' then Result := Result + LineEnding;
    Result := Result + Copy(Rem, 1, Cut);
    Rem := Copy(Rem, Cut + 1, MaxInt);
  end;
end;

function TIconStudioForm.SortLabel: string;
begin
  case FSortMode of
    1: Result := '名称 A→Z';
    2: Result := '名称 Z→A';
    3: Result := '大小从大到小';
  else
    Result := '默认';
  end;
end;

function TIconStudioForm.FormatLabel: string;
begin
  if FFmtFilter = '' then Result := '全部' else Result := FFmtFilter;
end;

function TIconStudioForm.PreviewBox: Integer;
begin
  case FThumbSizeIdx of
    0: Result := 64;
    2: Result := 128;
  else
    Result := 96;
  end;
end;

function TIconStudioForm.FmtBytes(V: Int64): string;
begin
  if V >= 1024 * 1024 then
    Result := Format('%.1f MB', [V / 1048576.0])
  else if V >= 1024 then
    Result := Format('%.1f KB', [V / 1024.0])
  else
    Result := IntToStr(V) + ' B';
end;

function TIconStudioForm.IsFav(const Path: string): Boolean;
begin
  Result := FFFavPaths.IndexOf(Path) >= 0;
end;

function TIconStudioForm.GetThumb(AIdx: Integer): TBitmap;
var
  Img: TRgbaImage;
  Err: string;
  Box, DW, DH: Integer;
  Sc: Double;
begin
  Result := nil;
  if (AIdx < 0) or (AIdx >= Length(FItems)) then Exit;
  if FThumbs[AIdx] <> nil then Exit(FThumbs[AIdx]);
  if FItems[AIdx].Fmt = 'SVG' then Exit;
  if FItems[AIdx].Kind = 'video' then Exit;
  if not LoadImageFile(FItems[AIdx].Path, Img, Err) then Exit;
  Box := PreviewBox;
  Sc := Min(Box / Max(1, Img.Width), Box / Max(1, Img.Height));
  if Sc > 1 then Sc := 1;
  DW := Max(1, Round(Img.Width * Sc));
  DH := Max(1, Round(Img.Height * Sc));
  FThumbs[AIdx] := RgbaToBitmap(Img, DW, DH, ThPreviewBg);
  Result := FThumbs[AIdx];
end;

procedure TIconStudioForm.FreeThumbs;
var
  I: Integer;
begin
  for I := 0 to High(FThumbs) do
    if FThumbs[I] <> nil then FreeAndNil(FThumbs[I]);
  FThumbs := nil;
end;

{ ---------- theme ---------- }

function TIconStudioForm.ThBg: TColor;
begin
  if FDark then Result := $1F1A19 else Result := $FAF6F5;
end;

function TIconStudioForm.ThPanel: TColor;
begin
  if FDark then Result := $2C2523 else Result := $FFFFFF;
end;

function TIconStudioForm.ThCard: TColor;
begin
  if FDark then Result := $372E2B else Result := $FFFFFF;
end;

function TIconStudioForm.ThSelBg: TColor;
begin
  if FDark then Result := $5A3B24 else Result := $FFF2EA;
end;

function TIconStudioForm.ThBorder: TColor;
begin
  if FDark then Result := $4A3E3A else Result := $EAE1DD;
end;

function TIconStudioForm.ThText: TColor;
begin
  if FDark then Result := $F8F4F2 else Result := $37291F;
end;

function TIconStudioForm.ThSub: TColor;
begin
  if FDark then Result := $B2A19A else Result := $80726B;
end;

function TIconStudioForm.ThGridBg: TColor;
begin
  if FDark then Result := $1F1A19 else Result := $FAF6F5;
end;

function TIconStudioForm.ThPreviewBg: TColor;
begin
  if FDark then Result := $27201E else Result := $F8F4F3;
end;

function TIconStudioForm.ThAccent: TColor;
begin
  Result := $EB6325;
end;

procedure TIconStudioForm.ApplyClassRecord(var It: TMediaRec;
  const CR: TIconClassRecord);
begin
  It.Classified := (CR.Role <> '') and (CR.Source <> 'error');
  It.ClassRole := CR.Role;
  It.ClassStyle := CR.Style;
  It.ClassSubject := CR.Subject;
  It.ClassTags := CR.Tags;
  It.ClassSource := CR.Source;
  It.ClassConf := CR.Confidence;
  It.ClassNeedLLM := CR.NeedLLM;
  It.ClassHasLLM := CR.HasLLM;
end;

procedure TIconStudioForm.ApplyTheme;
var
  P: TColor;
  T: TColor;
begin
  P := ThPanel;
  T := ThText;
  Self.Color := ThBg;
  PanelToolbar.Color := P;
  PanelSidebar.Color := P;
  PanelMain.Color := ThBg;
  PanelRight.Color := P;
  PanelSource.Color := ThPreviewBg;
  PanelActions.Color := ThPreviewBg;
  LabelTitle.Font.Color := $F7FAFF;
  LabelSub.Font.Color := $C7D2E8;
  LabelGridTitle.Font.Color := T;
  LabelGridSummary.Font.Color := ThSub;
  LabelSideTitle.Font.Color := T;
  LabelSideSub.Font.Color := ThSub;
  LabelOverviewTitle.Font.Color := T;
  LabelStatTotal.Font.Color := ThSub;
  LabelStatVisible.Font.Color := ThSub;
  LabelStatFav.Font.Color := ThSub;
  LabelStatFormat.Font.Color := ThSub;
  LabelStatSort.Font.Color := ThSub;
  LabelSourceTitle.Font.Color := T;
  LabelSourceSub.Font.Color := ThSub;
  LabelSideTip.Font.Color := ThSub;
  LabelInspectorTitle.Font.Color := T;
  LabelSelName.Font.Color := T;
  LabelSelCategory.Font.Color := ThSub;
  LabelSelFormat.Font.Color := ThSub;
  LabelSelLayers.Font.Color := ThSub;
  LabelSelPath.Font.Color := ThSub;
  LabelSelDesc.Font.Color := ThSub;
  LabelRightTip.Font.Color := ThSub;
  LabelEmpty.Font.Color := ThSub;
  LabelToolbarHint.Font.Color := ThSub;
  EditSearch.Color := ThPreviewBg;
  EditSearch.Font.Color := T;
  ComboFormat.Color := ThPreviewBg;
  ComboFormat.Font.Color := T;
  ListBoxCats.Color := ThPreviewBg;
  ListBoxCats.Font.Color := T;
  GridAssets.Color := ThGridBg;
  if FDark then
    BtnTheme.Caption := '◑ 浅色'
  else
    BtnTheme.Caption := '◐ 深色';
  LabelSideTip.Caption := '操作说明' + LineEnding +
    '• 单击选择，双击编辑，F 收藏' + LineEnding +
    '• 参数：--path / --file / --theme=dark' + LineEnding +
    '• ✨ AI 生成图标：zSD 黑底转透明' + LineEnding +
    '• ◧ 黑底转透明 · 视频播放/剪辑' + LineEnding +
    '• ▦ 智能分类：算法秒分 · ✨ AI 精分灰区';
end;

{ ---------- data ---------- }

procedure TIconStudioForm.LoadFolder(const Folder, SelectFile: string);
var
  List: TStringList;
  I, P1: Integer;
  Full, Rel, Cat, Ext, Fmt, BaseN: string;
  Meta: TImageMeta;
  Size: Int64;
  FS: TFileStream;
  FoundIdx: Integer;
  CR: TIconClassRecord;
begin
  FreeThumbs;
  SetLength(FItems, 0);
  FVisibleCount := 0;
  FSelectedItem := -1;
  FPreviewItem := -1;
  FPreviewOK := False;
  FTruncated := False;
  FCats.Clear;
  FRootPath := ExcludeTrailingPathDelimiter(ExpandFileName(Folder));
  if (FRootPath = '') or (not DirectoryExists(FRootPath)) then
  begin
    ApplyTheme;
    RefreshAll;
    SetMsg('目录不存在：' + Folder);
    Exit;
  end;
  List := TStringList.Create;
  try
    ScanMediaFiles(FRootPath, List, 2001);
    if List.Count > 2000 then
    begin
      FTruncated := True;
      while List.Count > 2000 do List.Delete(List.Count - 1);
    end;
    SetLength(FItems, List.Count);
    SetLength(FThumbs, List.Count);
    for I := 0 to List.Count - 1 do
    begin
      Full := ExpandFileName(List[I]);
      Ext := LowerCase(ExtractFileExt(Full));
      if (not IsSupportedMedia(Full)) and (Ext <> '.svg') then
      begin
        FItems[I].Path := '';
        Continue;
      end;
      Fmt := DetectImageFormat(Full);
      if (Fmt = '') or (Fmt = 'UNKNOWN') then
      begin
        if Ext = '.svg' then Fmt := 'SVG'
        else if (Ext = '.jpg') or (Ext = '.jpeg') then Fmt := 'JPG'
        else if (Ext = '.tif') or (Ext = '.tiff') then Fmt := 'TIFF'
        else Fmt := UpperCase(Copy(Ext, 2, 8));
      end;
      if Fmt = 'JPEG' then Fmt := 'JPG';
      if Fmt = 'TIF' then Fmt := 'TIFF';

      Rel := ExtractRelativePath(IncludeTrailingPathDelimiter(FRootPath), Full);
      P1 := Pos(PathDelim, Rel);
      if P1 > 0 then
        Cat := Copy(Rel, 1, P1 - 1)
      else
        Cat := '根目录';
      if FCats.IndexOf(Cat) < 0 then FCats.Add(Cat);

      BaseN := ChangeFileExt(ExtractFileName(Full), '');
      Size := 0;
      try
        FS := TFileStream.Create(Full, fmOpenRead or fmShareDenyNone);
        try
          Size := FS.Size;
        finally
          FS.Free;
        end;
      except
        Size := 0;
      end;

      FItems[I].Path := Full;
      FItems[I].Name := BaseN;
      FItems[I].Category := Cat;
      FItems[I].Fmt := Fmt;
      FItems[I].Bytes := Size;
      FItems[I].W := 0;
      FItems[I].H := 0;
      FItems[I].Layers := 0;
      FItems[I].LayerText := '';
      FItems[I].HasAlpha := False;
      FItems[I].Classified := False;
      FItems[I].ClassRole := '';
      FItems[I].ClassStyle := '';
      FItems[I].ClassSubject := '';
      FItems[I].ClassTags := '';
      FItems[I].ClassSource := '';
      FItems[I].ClassConf := 0.0;
      FItems[I].ClassNeedLLM := False;
      FItems[I].ClassHasLLM := False;
      if IsVideoMedia(Full) then
      begin
        Fmt := UpperCase(Copy(Ext, 2, 8));
        FItems[I].Fmt := Fmt;
        FItems[I].Kind := 'video';
      end
      else if Fmt = 'SVG' then
      begin
        FItems[I].Kind := 'vector';
      end
      else
      begin
        if ReadImageMeta(Full, Meta) then
        begin
          FItems[I].W := Meta.Width;
          FItems[I].H := Meta.Height;
          FItems[I].Kind := Meta.Kind;
          FItems[I].Layers := Meta.Layers;
          FItems[I].LayerText := Meta.LayerText;
          FItems[I].HasAlpha := Meta.HasAlpha;
        end
        else
        begin
          TryReadImageSize(Full, FItems[I].W, FItems[I].H);
          if Fmt = 'ICO' then FItems[I].Kind := 'icon' else FItems[I].Kind := 'image';
        end;
        if (FItems[I].Kind = 'image') or (FItems[I].Kind = 'icon') then
          if LoadCachedClass(Full, CR) then
            ApplyClassRecord(FItems[I], CR);
      end;
    end;
  finally
    List.Free;
  end;

  FoundIdx := -1;
  if SelectFile <> '' then
  begin
    BaseN := ExpandFileName(SelectFile);
    for I := 0 to High(FItems) do
      if SameText(FItems[I].Path, BaseN) then
      begin
        FoundIdx := I;
        Break;
      end;
  end;

  FCatSel := '';
  FFmtFilter := '';
  FSearch := '';
  FFavOnly := False;
  FSortMode := 0;
  FSelectedItem := FoundIdx;
  RefreshAll;
  if FoundIdx >= 0 then SelectItem(FoundIdx);
  SetMsg(Format('已载入目录：%s（%d 个资源）', [FRootPath, Length(FItems)]));
end;

procedure TIconStudioForm.RebuildVisible;
var
  I, J, Tmp, N: Integer;
  Rec: TMediaRec;
  Hay, Q: string;
  Include: Boolean;
  NeedSwap: Boolean;
begin
  SetLength(FVisible, Length(FItems));
  N := 0;
  Q := LowerCase(Trim(FSearch));
  for I := 0 to High(FItems) do
  begin
    if FItems[I].Path = '' then Continue;
    if FCatSel = '*' then
    begin
      if not IsFav(FItems[I].Path) then Continue;
    end
    else if (FCatSel <> '') and (FItems[I].Category <> FCatSel) then
      Continue;
    if (FFmtFilter <> '') and (FItems[I].Fmt <> FFmtFilter) then Continue;
    if FFavOnly and (not IsFav(FItems[I].Path)) then Continue;
    if Q <> '' then
    begin
      Hay := LowerCase(FItems[I].Name + ' ' + FItems[I].Category + ' ' +
        FItems[I].Fmt + ' ' + FItems[I].Path);
      if Pos(Q, Hay) <= 0 then Continue;
    end;
    FVisible[N] := I;
    Inc(N);
  end;
  FVisibleCount := N;

  if FSortMode <> 0 then
  begin
    for I := 0 to FVisibleCount - 2 do
      for J := 0 to FVisibleCount - 2 - I do
      begin
        Rec := FItems[FVisible[J]];
        NeedSwap := False;
        case FSortMode of
          1: NeedSwap := CompareText(FItems[FVisible[J]].Name, FItems[FVisible[J + 1]].Name) > 0;
          2: NeedSwap := CompareText(FItems[FVisible[J]].Name, FItems[FVisible[J + 1]].Name) < 0;
          3: NeedSwap := FItems[FVisible[J]].Bytes < FItems[FVisible[J + 1]].Bytes;
        end;
        if NeedSwap then
        begin
          Tmp := FVisible[J];
          FVisible[J] := FVisible[J + 1];
          FVisible[J + 1] := Tmp;
        end;
      end;
  end;

  Include := False;
  if FSelectedItem >= 0 then
    for I := 0 to FVisibleCount - 1 do
      if FVisible[I] = FSelectedItem then begin Include := True; Break; end;
  if (not Include) then
  begin
    if FVisibleCount > 0 then FSelectedItem := FVisible[0]
    else FSelectedItem := -1;
  end;
end;

procedure TIconStudioForm.UpdateCatList;
var
  I, Total, FavN: Integer;
  Counts: TStringList;
  C: string;
  Cnt: Integer;
begin
  Counts := TStringList.Create;
  try
    Total := 0; FavN := 0;
    for I := 0 to High(FItems) do
    begin
      if FItems[I].Path = '' then Continue;
      Inc(Total);
      if IsFav(FItems[I].Path) then Inc(FavN);
      C := FItems[I].Category;
      if Counts.IndexOfName(C) < 0 then Counts.Add(C + '=0');
      Cnt := StrToIntDef(Counts.Values[C], 0) + 1;
      Counts.Values[C] := IntToStr(Cnt);
    end;
    FUpdating := True;
    ListBoxCats.Items.BeginUpdate;
    try
      ListBoxCats.Items.Clear;
      ListBoxCats.Items.Add(Format('全部 (%d)', [Total]));
      ListBoxCats.Items.Add(Format('★ 收藏 (%d)', [FavN]));
      for I := 0 to FCats.Count - 1 do
        ListBoxCats.Items.Add(Format('%s (%d)', [FCats[I], StrToIntDef(Counts.Values[FCats[I]], 0)]));
      if FCatSel = '' then ListBoxCats.ItemIndex := 0
      else if FCatSel = '*' then ListBoxCats.ItemIndex := 1
      else
      begin
        I := FCats.IndexOf(FCatSel);
        if I >= 0 then ListBoxCats.ItemIndex := I + 2 else ListBoxCats.ItemIndex := 0;
      end;
    finally
      ListBoxCats.Items.EndUpdate;
      FUpdating := False;
    end;
  finally
    Counts.Free;
  end;
end;

procedure TIconStudioForm.UpdateToolbarState;
begin
  FUpdating := True;
  try
    if EditSearch.Text <> FSearch then EditSearch.Text := FSearch;
    if FFmtFilter = '' then
      ComboFormat.ItemIndex := 0
    else
    begin
      ComboFormat.ItemIndex := ComboFormat.Items.IndexOf(FFmtFilter);
      if ComboFormat.ItemIndex < 0 then ComboFormat.ItemIndex := 0;
    end;
  finally
    FUpdating := False;
  end;
  if FFavOnly then BtnFavOnly.Caption := '★ 仅看收藏 ✓'
  else BtnFavOnly.Caption := '★ 仅看收藏';
  BtnSort.Caption := '⇅ 排序：' + SortLabel;
  BtnClear.Enabled := (FCatSel <> '') or (FFmtFilter <> '') or (FSearch <> '') or FFavOnly or (FSortMode <> 0);
  BtnClassify.Enabled := Length(FItems) > 0;
end;

procedure TIconStudioForm.UpdateStats;
var
  I, Total, FavN: Integer;
begin
  Total := 0; FavN := 0;
  for I := 0 to High(FItems) do
    if FItems[I].Path <> '' then
    begin
      Inc(Total);
      if IsFav(FItems[I].Path) then Inc(FavN);
    end;
  LabelStatTotal.Caption := Format('资源总数：%d 个', [Total]);
  LabelStatVisible.Caption := Format('当前显示：%d 个', [FVisibleCount]);
  LabelStatFav.Caption := Format('已收藏：%d 个', [FavN]);
  LabelStatFormat.Caption := '格式筛选：' + FormatLabel;
  LabelStatSort.Caption := '排序方式：' + SortLabel;
  if FRootPath <> '' then
  begin
    LabelSourceSub.Caption := WrapPathForWidth(LabelSourceSub.Canvas, FRootPath, LabelSourceSub.Width);
    if FTruncated then
      LabelSourceSub.Caption := LabelSourceSub.Caption + LineEnding + '（超过 2000 个，已截断显示）';
  end
  else
    LabelSourceSub.Caption := WrapPathForWidth(LabelSourceSub.Canvas,
      '未指定目录，点击“打开目录”或使用 --path=<目录>', LabelSourceSub.Width);
end;

function WrapPathText(const P: string): string;
var
  Cut: Integer;
begin
  Result := P;
  if Length(P) <= 46 then Exit;
  Cut := 46;
  while (Cut > 12) and (P[Cut] <> '\') do Dec(Cut);
  if Cut <= 12 then Cut := 46;
  Result := Copy(P, 1, Cut) + LineEnding + Copy(P, Cut + 1, Length(P));
end;

procedure TIconStudioForm.UpdateInspector;
var
  It: TMediaRec;
  Err: string;
  Txt, ClassTxt: string;
  CR: TIconClassRecord;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then
  begin
    LabelSelName.Caption := '未选中资源';
    LabelSelCategory.Caption := '分组：— · 格式：—';
    LabelSelFormat.Caption := '尺寸：— · 大小：—';
    LabelSelLayers.Caption := '图层：—';
    LabelSelPath.Caption := '路径：—';
    LabelSelDesc.Caption := '说明：没有匹配当前筛选条件的资源。';
    BtnEditImage.Enabled := False;
    BtnCompileIco.Enabled := False;
    BtnExtractIco.Enabled := False;
    BtnConvert.Enabled := False;
    BtnFavorite.Enabled := False;
    BtnCopyPath.Enabled := False;
    BtnCycleSize.Enabled := False;
    BtnPaintFE.Enabled := False;
    BtnShotcut.Enabled := False;
    BtnPlayMedia.Enabled := False;
    BtnChromaKey.Enabled := False;
    BtnClassify.Enabled := False;
    BtnAiClassify.Enabled := False;
    BtnFavorite.Caption := '☆ 收藏资源';
    FPreviewOK := False;
    FPreviewItem := -1;
    PaintBoxLarge.Invalidate;
    Exit;
  end;
  It := FItems[FSelectedItem];
  { Lazy-classify the selected raster image if it was not in the cache yet. }
  if ((It.Kind = 'image') or (It.Kind = 'icon')) and (not It.Classified) then
  begin
    CR := ClassifyImageFile(It.Path, True);
    ApplyClassRecord(It, CR);
    FItems[FSelectedItem] := It;
    if It.Classified then FlushClassifyCache;
  end;
  LabelSelName.Caption := ClipTextToWidth(LabelSelName.Canvas, It.Name + '.' + LowerCase(It.Fmt), LabelSelName.Width);
  LabelSelCategory.Caption := ClipTextToWidth(LabelSelCategory.Canvas,
    '分组：' + It.Category + ' · 格式：' + It.Fmt + ' · 类型：' + It.Kind, LabelSelCategory.Width);
  if It.Kind = 'video' then
  begin
    LabelSelFormat.Caption := '视频文件 · 大小：' + FmtBytes(It.Bytes);
    LabelSelLayers.Caption := '播放：Z-MediaStudio · 剪辑：Z-Shotcut-LF';
  end
  else if It.Fmt = 'SVG' then
    LabelSelFormat.Caption := '尺寸：矢量（元数据） · 大小：' + FmtBytes(It.Bytes)
  else
    LabelSelFormat.Caption := Format('尺寸：%d × %d px · 大小：%s', [It.W, It.H, FmtBytes(It.Bytes)]);
  if It.Kind = 'video' then
    LabelSelLayers.Caption := '播放：Z-MediaStudio · 剪辑：Z-Shotcut-LF'
  else if It.Fmt = 'ICO' then
  begin
    Txt := Format('图层：%d 层', [It.Layers]);
    if It.LayerText <> '' then Txt := Txt + ' · 支持逐层提取 PNG';
    LabelSelLayers.Caption := Txt;
  end
  else if It.Fmt = 'SVG' then
    LabelSelLayers.Caption := '通道：矢量元数据'
  else
  begin
    if It.HasAlpha then Txt := '含透明通道' else Txt := '无透明通道';
    LabelSelLayers.Caption := '通道：' + Txt;
  end;
  LabelSelPath.Caption := '路径：' + WrapPathForWidth(LabelSelPath.Canvas, It.Path, LabelSelPath.Width - 36);
  if It.Kind = 'video' then
    LabelSelDesc.Caption := '说明：视频资源，可交给 Z-MediaStudio 播放或 Z-Shotcut-LF 深度剪辑，导出新文件且保留原片。'
  else if It.Fmt = 'ICO' then
    LabelSelDesc.Caption := '说明：Windows 图标容器，可提取全部图层或作为图像编辑；PaintFE 可精修并另存新图。'
  else if It.Fmt = 'SVG' then
    LabelSelDesc.Caption := '说明：矢量图标（仅登记元数据，编辑与编译请先转为 PNG/ICO）。'
  else
    LabelSelDesc.Caption := '说明：位图图像，可缩放、裁剪、旋转、调色、编译 ICO，或交给 PaintFE 深度精修并返回。';
  if It.Classified then
  begin
    CR := Default(TIconClassRecord);
    CR.Path := It.Path;
    CR.Role := It.ClassRole;
    CR.Style := It.ClassStyle;
    CR.Subject := It.ClassSubject;
    CR.Tags := It.ClassTags;
    CR.Source := It.ClassSource;
    CR.Confidence := It.ClassConf;
    CR.NeedLLM := It.ClassNeedLLM;
    CR.HasLLM := It.ClassHasLLM;
    ClassTxt := '分类：' + ClassRecordSummary(CR);
    LabelSelDesc.Caption := ClassTxt;
  end;
  BtnEditImage.Enabled := (It.Kind <> 'vector') and (It.Kind <> 'video');
  BtnCompileIco.Enabled := (It.Kind <> 'vector') and (It.Kind <> 'video');
  BtnExtractIco.Enabled := It.Fmt = 'ICO';
  BtnConvert.Enabled := (It.Kind <> 'vector') and (It.Kind <> 'video');
  BtnPaintFE.Enabled := CanPaintFEEdit(It.Path);
  BtnShotcut.Enabled := CanShotcutEdit(It.Path);
  BtnPlayMedia.Enabled := CanMediaStudioPlay(It.Path);
  BtnChromaKey.Enabled := (It.Kind <> 'vector') and (It.Kind <> 'video');
  BtnClassify.Enabled := (It.Kind <> 'vector') and (It.Kind <> 'video');
  BtnAiClassify.Enabled := It.Classified and (It.Kind <> 'vector') and (It.Kind <> 'video');
  BtnAiIcon.Enabled := True;
  BtnFavorite.Enabled := True;
  BtnCopyPath.Enabled := True;
  BtnCycleSize.Enabled := True;
  if IsFav(It.Path) then BtnFavorite.Caption := '★ 已收藏'
  else BtnFavorite.Caption := '☆ 收藏资源';
  BtnCycleSize.Caption := Format('⇄ 缩略图：%d px', [PreviewBox]);

  if It.Kind = 'video' then
    begin
      FPreviewOK := False;
      FPreviewItem := FSelectedItem;
      PaintBoxLarge.Invalidate;
      Exit;
    end;
  if (FPreviewItem <> FSelectedItem) or (not FPreviewOK) then
  begin
    FPreviewItem := FSelectedItem;
    FPreviewOK := False;
    if LoadImageFile(It.Path, FPreviewImg, Err) then FPreviewOK := True;
  end;
  PaintBoxLarge.Invalidate;
end;

procedure TIconStudioForm.UpdateStatusPanels;
begin
  StatusBar1.Panels[1].Text := Format('可见 %d / %d · 收藏 %d', [FVisibleCount, Length(FItems), FFFavPaths.Count]);
  StatusBar1.Panels[2].Text := Format('格式：%s · 排序：%s', [FormatLabel, SortLabel]);
  StatusBar1.Repaint;
end;

procedure TIconStudioForm.SetMsg(const S: string);
begin
  StatusBar1.Panels[0].Text := S;
  StatusBar1.Repaint;
end;

procedure TIconStudioForm.SelectItem(Idx: Integer);
begin
  if (Idx < 0) or (Idx >= Length(FItems)) then Exit;
  FSelectedItem := Idx;
  UpdateInspector;
  UpdateStatusPanels;
  GridAssets.Invalidate;
end;

procedure TIconStudioForm.RefreshAll;
var
  Rows: Integer;
begin
  RebuildVisible;
  UpdateCatList;
  UpdateToolbarState;
  UpdateStats;
  UpdateInspector;
  Rows := (FVisibleCount + GridAssets.ColCount - 1) div GridAssets.ColCount;
  if Rows < 1 then Rows := 1;
  GridAssets.RowCount := Rows;
  if FVisibleCount = 0 then
  begin
    GridAssets.Visible := False;
    LabelEmpty.Visible := True;
    if FRootPath = '' then
      LabelEmpty.Caption := '尚未载入目录' + LineEnding + '点击“打开目录”，或使用 --path=<目录> 启动浏览图标、图像与视频'
    else if FSearch <> '' then
      LabelEmpty.Caption := '没有匹配“' + FSearch + '”的资源' + LineEnding + '调整关键词或点击“清空筛选”'
    else
      LabelEmpty.Caption := '当前筛选条件下没有资源' + LineEnding + '调整分组、格式或点击“清空筛选”';
  end
  else
  begin
    GridAssets.Visible := True;
    LabelEmpty.Visible := False;
  end;
  LabelGridTitle.Caption := Format('图标 / 图像 / 视频资源 · %d 个', [FVisibleCount]);
  if FVisibleCount = 0 then
    LabelGridSummary.Caption := '没有匹配的资源 · 调整搜索、格式或分组筛选'
  else if (FSearch <> '') or (FCatSel <> '') or (FFmtFilter <> '') or FFavOnly then
    LabelGridSummary.Caption := Format('筛选命中 %d 个 · 单击选择 · 双击编辑 · F 收藏 · C 复制路径', [FVisibleCount])
  else
    LabelGridSummary.Caption := '全部资源 · 单击选择 · 双击编辑 · F 收藏 · C 复制路径';
  GridAssets.Invalidate;
  UpdateStatusPanels;
end;

{ ---------- drawing ---------- }

procedure TIconStudioForm.GridAssetsDrawCell(Sender: TObject; ACol, ARow: Integer;
  ARect: TRect; State: TGridDrawState);
var
  Pos, Idx, Box, TX, TY, CY, DW, DH: Integer;
  C: TCanvas;
  Bmp: TBitmap;
  Card, R: TRect;
  Rec: TMediaRec;
  Cap1, Cap2, Cap3: string;
  Sc: Double;
begin
  C := GridAssets.Canvas;
  C.Brush.Color := ThGridBg;
  C.FillRect(ARect);
  Pos := ARow * GridAssets.ColCount + ACol;
  if (Pos < 0) or (Pos >= FVisibleCount) then Exit;
  Idx := FVisible[Pos];
  Rec := FItems[Idx];
  Card := ARect;
  InflateRect(Card, -5, -5);
  if Idx = FSelectedItem then
  begin
    C.Brush.Color := ThSelBg;
    C.Pen.Color := ThAccent;
    C.Pen.Width := 2;
  end
  else
  begin
    C.Brush.Color := ThCard;
    C.Pen.Color := ThBorder;
    C.Pen.Width := 1;
  end;
  C.RoundRect(Card.Left, Card.Top, Card.Right, Card.Bottom, 10, 10);
  C.Pen.Width := 1;

  Box := PreviewBox + 8;
  R.Left := Card.Left + (Card.Right - Card.Left - Box) div 2;
  R.Top := Card.Top + 8;
  R.Right := R.Left + Box;
  R.Bottom := R.Top + Box;
  C.Brush.Color := ThPreviewBg;
  C.Pen.Color := ThBorder;
  C.Rectangle(R);

  Bmp := GetThumb(Idx);
  if Bmp <> nil then
  begin
    { 防御性适配：任何大于预览框的缩略图都必须等比缩到框内，绝不溢出卡片 }
    if (Bmp.Width > Box) or (Bmp.Height > Box) then
    begin
      Sc := Min(Box / Max(1, Bmp.Width), Box / Max(1, Bmp.Height));
      DW := Max(1, Round(Bmp.Width * Sc));
      DH := Max(1, Round(Bmp.Height * Sc));
      if DW > Box then DW := Box;
      if DH > Box then DH := Box;
      TX := R.Left + (Box - DW) div 2;
      TY := R.Top + (Box - DH) div 2;
      C.StretchDraw(Rect(TX, TY, TX + DW, TY + DH), Bmp);
    end
    else
    begin
      TX := R.Left + (Box - Bmp.Width) div 2;
      TY := R.Top + (Box - Bmp.Height) div 2;
      C.Draw(TX, TY, Bmp);
    end;
  end
  else
  begin
    C.Brush.Style := bsClear;
    if Rec.Kind = 'video' then
      C.Font.Color := ThAccent
    else if Rec.Fmt = 'SVG' then
      C.Font.Color := ThAccent
    else
      C.Font.Color := ThSub;
    C.Font.Height := -20;
    C.Font.Style := [fsBold];
    TY := R.Top + (Box - 22) div 2;
    if Rec.Kind = 'video' then
      C.TextRect(R, R.Left, TY, '▶ 视频')
    else
      C.TextRect(R, R.Left, TY, Rec.Fmt);
    C.Font.Style := [];
    C.Font.Height := -13;
    C.Brush.Style := bsSolid;
  end;

  C.Brush.Style := bsClear;
  CY := R.Bottom + 6;
  C.Font.Style := [fsBold];
  C.Font.Height := -13;
  C.Font.Color := ThText;
  Cap1 := ClipTextToWidth(C, Rec.Name, Max(24, Card.Right - Card.Left - 20));
  C.TextRect(Rect(Card.Left + 6, CY, Card.Right - 6, CY + 20), Card.Left + 8, CY, Cap1);
  C.Font.Style := [];
  C.Font.Height := -11;
  C.Font.Color := ThSub;
  Inc(CY, 20);
  Cap2 := Rec.Fmt;
  if Rec.Kind = 'video' then Cap2 := '视频 · ' + Cap2
  else if Rec.Fmt = 'ICO' then Cap2 := Cap2 + Format(' · %d 层', [Rec.Layers])
  else if Rec.W > 0 then Cap2 := Cap2 + Format(' · %dx%d', [Rec.W, Rec.H]);
  Cap2 := ClipTextToWidth(C, Cap2, Max(24, Card.Right - Card.Left - 20));
  C.TextRect(Rect(Card.Left + 6, CY, Card.Right - 6, CY + 18), Card.Left + 8, CY, Cap2);
  if Rec.Classified then
  begin
    Inc(CY, 18);
    if Rec.ClassHasLLM then C.Font.Color := ThAccent
    else if Rec.ClassNeedLLM then C.Font.Color := $2B7BD4
    else C.Font.Color := ThSub;
    C.Font.Height := -11;
    Cap3 := RoleShortLabel(Rec.ClassRole);
    if Rec.ClassSubject <> '' then Cap3 := Cap3 + ' · ' + Rec.ClassSubject;
    Cap3 := Cap3 + Format(' · %d%%', [Round(Rec.ClassConf * 100)]);
    if Rec.ClassHasLLM then Cap3 := Cap3 + ' AI';
    Cap3 := ClipTextToWidth(C, Cap3, Max(24, Card.Right - Card.Left - 20));
    C.TextRect(Rect(Card.Left + 6, CY, Card.Right - 6, CY + 17), Card.Left + 8, CY, Cap3);
  end;
  C.Brush.Style := bsSolid;
end;

procedure TIconStudioForm.GridAssetsMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow, Pos: Integer;
begin
  if Button <> mbLeft then Exit;
  GridAssets.MouseToCell(X, Y, ACol, ARow);
  Pos := ARow * GridAssets.ColCount + ACol;
  if (Pos >= 0) and (Pos < FVisibleCount) then
  begin
    SelectItem(FVisible[Pos]);
    SetMsg('已选择：' + FItems[FSelectedItem].Path);
  end;
end;

procedure TIconStudioForm.GridAssetsDblClick(Sender: TObject);
var
  ACol, ARow, Pos: Integer;
  Pt: TPoint;
begin
  Pt := GridAssets.ScreenToClient(Mouse.CursorPos);
  GridAssets.MouseToCell(Pt.X, Pt.Y, ACol, ARow);
  Pos := ARow * GridAssets.ColCount + ACol;
  if (Pos >= 0) and (Pos < FVisibleCount) then
  begin
    SelectItem(FVisible[Pos]);
    OpenEditorForSelected;
  end;
end;

procedure TIconStudioForm.PaintLargePaint(Sender: TObject);
var
  Sc: Double;
  DW, DH, OX, OY: Integer;
  Bg: TColor;
  Bmp: TBitmap;
begin
  with PaintBoxLarge do
  begin
    if FDark then Bg := $27201E else Bg := $F8F4F3;
    Canvas.Brush.Color := Bg;
    Canvas.FillRect(ClientRect);
    Canvas.Pen.Color := ThBorder;
    Canvas.Brush.Style := bsClear;
    Canvas.Rectangle(0, 0, ClientWidth, ClientHeight);
    Canvas.Brush.Style := bsSolid;
    if not FPreviewOK then
    begin
      Canvas.Font.Color := ThSub;
      Canvas.Font.Height := -13;
      if (FSelectedItem >= 0) and (FSelectedItem < Length(FItems)) and
         (FItems[FSelectedItem].Kind = 'video') then
      begin
        Canvas.TextOut(14, 14, '▶ 视频资源（请在右侧选择');
        Canvas.TextOut(14, 34, '   MediaStudio 播放或 Shotcut 剪辑）');
      end
      else
        Canvas.TextOut(14, 14, '（无位图预览：SVG 矢量或未选中）');
      Exit;
    end;
    Sc := Min((ClientWidth - 24) / FPreviewImg.Width, (ClientHeight - 24) / FPreviewImg.Height);
    if Sc <= 0 then Sc := 0.01;
    if Sc > 6 then Sc := 6;
    DW := Max(1, Round(FPreviewImg.Width * Sc));
    DH := Max(1, Round(FPreviewImg.Height * Sc));
    OX := (ClientWidth - DW) div 2;
    OY := (ClientHeight - DH) div 2;
    Bmp := RgbaToBitmap(FPreviewImg, DW, DH, Bg);
    try
      Canvas.Draw(OX, OY, Bmp);
    finally
      Bmp.Free;
    end;
  end;
end;

{ ---------- events ---------- }

procedure TIconStudioForm.FormCreate(Sender: TObject);
var
  I: Integer;
  P, PS: string;
begin
  FFFavPaths := TStringList.Create;
  FCats := TStringList.Create;
  FPreviewBmp := TBitmap.Create;
  FSelectedItem := -1;
  FPreviewItem := -1;
  FPreviewOK := False;
  FThumbSizeIdx := 1;
  FSortMode := 0;
  FScenario := 0;
  FUpdating := False;
  FShownOnce := False;
  FStartPath := '';
  FStartFile := '';
  FTruncated := False;

  I := 1;
  while I <= ParamCount do
  begin
    P := ParamStr(I);
    PS := LowerCase(P);
    if Pos('--path=', PS) = 1 then
      FStartPath := Copy(P, 8, Length(P))
    else if (PS = '--path') and (I < ParamCount) then
    begin
      Inc(I);
      FStartPath := ParamStr(I);
    end
    else if Pos('--file=', PS) = 1 then
      FStartFile := Copy(P, 8, Length(P))
    else if (PS = '--file') and (I < ParamCount) then
    begin
      Inc(I);
      FStartFile := ParamStr(I);
    end
    else if Pos('--scenario=', PS) = 1 then
      FScenario := StrToIntDef(Copy(P, 12, Length(P)), 0)
    else if Pos('--theme=dark', PS) = 1 then
      FDark := True;
    Inc(I);
  end;
  if FScenario < 0 then FScenario := 0;
  if FScenario > 15 then FScenario := 15;

  StatusBar1.Panels[0].Width := 700;
  StatusBar1.Panels[1].Width := 380;
  StatusBar1.Panels[2].Width := 260;
  ComboFormat.Items.Clear;
  ComboFormat.Items.Add('全部格式');
  ComboFormat.Items.Add('ICO');
  ComboFormat.Items.Add('PNG');
  ComboFormat.Items.Add('JPG');
  ComboFormat.Items.Add('BMP');
  ComboFormat.Items.Add('GIF');
  ComboFormat.Items.Add('TGA');
  ComboFormat.Items.Add('TIFF');
  ComboFormat.Items.Add('SVG');
  ComboFormat.Items.Add('MP4');
  ComboFormat.Items.Add('MKV');
  ComboFormat.Items.Add('MOV');
  ComboFormat.Items.Add('AVI');
  ComboFormat.Items.Add('WEBM');
  ComboFormat.Items.Add('WMV');
  ComboFormat.ItemIndex := 0;

  GridAssets.DefaultDrawing := False;
  GridAssets.Options := [goFixedVertLine, goFixedHorzLine, goRangeSelect, goColSizing];
  ApplyGridMetrics;
  ApplyTheme;

  FTimerAuto := TTimer.Create(Self);
  FTimerAuto.Interval := 600;
  FTimerAuto.Enabled := False;
  FTimerAuto.OnTimer := @TimerAutoTimer;
end;

procedure TIconStudioForm.UpdateGridLayout;
var
  availW, cols, i, baseW, extra, rh, rows: Integer;
begin
  if (GridAssets = nil) or (GridAssets.Width <= 10) then Exit;
  rh := PreviewBox + 96;
  GridAssets.DefaultRowHeight := rh;
  availW := GridAssets.Width - 6;
  cols := Max(1, availW div (PreviewBox + 72));
  rows := Max(1, (FVisibleCount + cols - 1) div cols);
  if rows * rh > GridAssets.Height then availW := GridAssets.Width - 26;
  cols := Max(1, availW div (PreviewBox + 72));
  GridAssets.ColCount := cols;
  baseW := Max(PreviewBox + 48, availW div cols);
  extra := Max(0, availW - baseW * cols);
  for i := 0 to cols - 1 do
    GridAssets.ColWidths[i] := baseW + Ord(i < extra);
  GridAssets.DefaultColWidth := baseW;
  rows := Max(1, (FVisibleCount + cols - 1) div cols);
  GridAssets.RowCount := rows;
  GridAssets.Invalidate;
end;

procedure TIconStudioForm.ApplyGridMetrics;
begin
  UpdateGridLayout;
end;

procedure TIconStudioForm.LayoutResponsive;
var
  SideW, RightW, ListBottom, StatsTop, TipTop, HintLeft, HintW, BadgeLeft: Integer;
  BottomTipTop, ActionsTop, DescTop, PathTop, PreviewH, ActionH, BtnW, BtnX1, BtnX2: Integer;
  Sw, P2W, P3W: Integer;
begin
  if (PanelHeader = nil) or (PanelToolbar = nil) or (PanelSidebar = nil) or
     (PanelMain = nil) or (PanelRight = nil) or (StatusBar1 = nil) then Exit;

  { 页头：徽标靠右，标题与副标题按剩余宽度收缩 }
  BadgeLeft := Max(20, ClientWidth - 20 - PanelBadge.Width);
  PanelBadge.Left := BadgeLeft;
  LabelTitle.Width := Max(160, BadgeLeft - LabelTitle.Left - 14);
  LabelSub.Width := Max(160, BadgeLeft - LabelSub.Left - 14);

  { 工具栏：提示文字贴住主题按钮，空间不足时隐藏 }
  HintLeft := BtnTheme.Left + BtnTheme.Width + 14;
  HintW := ClientWidth - HintLeft - 12;
  LabelToolbarHint.Visible := HintW >= 140;
  if LabelToolbarHint.Visible then
  begin
    LabelToolbarHint.Left := HintLeft;
    LabelToolbarHint.Width := HintW;
    LabelToolbarHint.Caption := ClipTextToWidth(LabelToolbarHint.Canvas,
      '单击选择 · 双击编辑 · F 收藏 · C 复制路径', HintW);
  end;

  { 左侧栏：宽度随面板，底部信息贴底，分组列表吃掉剩余高度 }
  SideW := PanelSidebar.ClientWidth;
  LabelSideTitle.Width := Max(80, SideW - 28);
  LabelSideSub.Width := Max(80, SideW - 28);
  ListBoxCats.Left := 12;
  ListBoxCats.Width := Max(80, SideW - 24);
  LabelOverviewTitle.Width := Max(80, SideW - 28);
  LabelStatTotal.Width := Max(80, SideW - 28);
  LabelStatVisible.Width := Max(80, SideW - 28);
  LabelStatFav.Width := Max(80, SideW - 28);
  LabelStatFormat.Width := Max(80, SideW - 28);
  LabelStatSort.Width := Max(80, SideW - 28);
  PanelSource.Left := 14;
  PanelSource.Width := Max(100, SideW - 28);
  LabelSourceTitle.Width := Max(60, PanelSource.ClientWidth - 24);
  LabelSourceSub.Width := Max(60, PanelSource.ClientWidth - 24);
  LabelSourceSub.Height := Max(40, PanelSource.Height - 38);
  LabelSideTip.Left := 14;
  LabelSideTip.Width := Max(80, SideW - 28);

  LabelSideTip.Height := 122;
  TipTop := Max(64, PanelSidebar.ClientHeight - 10 - LabelSideTip.Height);
  LabelSideTip.Top := TipTop;
  PanelSource.Top := Max(64, TipTop - 10 - PanelSource.Height);
  StatsTop := Max(64, PanelSource.Top - 12 - 124);
  LabelStatTotal.Top := StatsTop;
  LabelStatVisible.Top := StatsTop + 26;
  LabelStatFav.Top := StatsTop + 52;
  LabelStatFormat.Top := StatsTop + 78;
  LabelStatSort.Top := StatsTop + 104;
  LabelOverviewTitle.Top := Max(48, StatsTop - 28);
  ListBottom := LabelOverviewTitle.Top - 10;
  ListBoxCats.Height := Max(96, ListBottom - ListBoxCats.Top);

  { 中央资源网格：铺满面板，列数随宽度重算 }
  LabelGridTitle.Left := 16;
  LabelGridTitle.Top := 10;
  LabelGridTitle.Width := Max(160, PanelMain.ClientWidth - 32);
  LabelGridSummary.Left := 16;
  LabelGridSummary.Top := 38;
  LabelGridSummary.Width := Max(160, PanelMain.ClientWidth - 32);
  GridAssets.Left := 14;
  GridAssets.Top := 64;
  GridAssets.Width := Max(120, PanelMain.ClientWidth - 28);
  GridAssets.Height := Max(100, PanelMain.ClientHeight - 64 - 14);
  LabelEmpty.Left := 24;
  LabelEmpty.Top := Max(90, (PanelMain.ClientHeight div 2) - 30);
  LabelEmpty.Width := Max(160, PanelMain.ClientWidth - 48);
  UpdateGridLayout;

  { 右侧检查器：按钮区贴底、预览区吃剩余高度，两列按钮等宽 }
  RightW := PanelRight.ClientWidth;
  LabelInspectorTitle.Width := Max(80, RightW - 28);
  LabelSelName.Width := Max(80, RightW - 28);
  LabelSelCategory.Width := Max(80, RightW - 28);
  LabelSelFormat.Width := Max(80, RightW - 28);
  LabelSelLayers.Width := Max(80, RightW - 28);
  PaintBoxLarge.Left := 14;
  PaintBoxLarge.Width := Max(100, RightW - 28);
  PaintBoxLarge.Top := 142;
  LabelSelPath.Left := 14;
  LabelSelPath.Width := Max(80, RightW - 28);
  LabelSelDesc.Left := 14;
  LabelSelDesc.Width := Max(80, RightW - 28);
  LabelRightTip.Left := 14;
  LabelRightTip.Width := Max(80, RightW - 28);

  ActionH := 268;
  BottomTipTop := PanelRight.ClientHeight - 24;
  LabelRightTip.Top := BottomTipTop;
  ActionsTop := BottomTipTop - 8 - ActionH;
  DescTop := ActionsTop - 8 - 44;
  PathTop := DescTop - 6 - 48;
  PreviewH := Max(96, PathTop - 6 - PaintBoxLarge.Top);
  PaintBoxLarge.Height := PreviewH;
  LabelSelPath.Top := PathTop;
  LabelSelPath.Height := 48;
  LabelSelDesc.Top := DescTop;
  LabelSelDesc.Height := 44;
  PanelActions.Left := 12;
  PanelActions.Top := ActionsTop;
  PanelActions.Width := Max(160, RightW - 24);
  PanelActions.Height := ActionH;
  BtnW := Max(64, (PanelActions.Width - 24) div 2);
  BtnX1 := 8;
  BtnX2 := BtnX1 + BtnW + 8;

  BtnEditImage.SetBounds(BtnX1, 8, BtnW, 34);
  BtnCompileIco.SetBounds(BtnX2, 8, BtnW, 34);
  BtnExtractIco.SetBounds(BtnX1, 44, BtnW, 34);
  BtnConvert.SetBounds(BtnX2, 44, BtnW, 34);
  BtnPaintFE.SetBounds(BtnX1, 80, BtnW, 34);
  BtnShotcut.SetBounds(BtnX2, 80, BtnW, 34);
  BtnPlayMedia.SetBounds(BtnX1, 116, BtnW, 34);
  BtnCycleSize.SetBounds(BtnX2, 116, BtnW, 34);
  BtnFavorite.SetBounds(BtnX1, 152, BtnW, 34);
  BtnCopyPath.SetBounds(BtnX2, 152, BtnW, 34);
  BtnAiIcon.SetBounds(BtnX1, 188, BtnW, 34);
  BtnChromaKey.SetBounds(BtnX2, 188, BtnW, 34);
  BtnClassify.SetBounds(BtnX1, 224, BtnW, 34);
  BtnAiClassify.SetBounds(BtnX2, 224, BtnW, 34);

  { 状态栏：按窗口宽度重新分配三段 }
  Sw := StatusBar1.ClientWidth;
  if Sw > 0 then
  begin
    if Sw >= 1300 then
    begin
      P2W := 360;
      P3W := 250;
    end
    else
    begin
      P2W := 320;
      P3W := 220;
    end;
    StatusBar1.Panels[0].Width := Max(220, Sw - P2W - P3W - 4);
    StatusBar1.Panels[1].Width := P2W;
    StatusBar1.Panels[2].Width := P3W;
  end;

  if FShownOnce then
  begin
    UpdateStats;
    UpdateInspector;
  end;
end;

procedure TIconStudioForm.FormResize(Sender: TObject);
begin
  LayoutResponsive;
end;

procedure TIconStudioForm.FormShow(Sender: TObject);
var
  ExeDir, Cand: string;
  Found: Boolean;
  I: Integer;
begin
  if FShownOnce then Exit;
  FShownOnce := True;
  ApplyTheme;
  LayoutResponsive;
  if FStartFile <> '' then
  begin
    if FileExists(FStartFile) then
      LoadFolder(ExtractFileDir(ExpandFileName(FStartFile)), ExpandFileName(FStartFile))
    else
      SetMsg('--file 指定的文件不存在：' + FStartFile);
  end
  else if FStartPath <> '' then
    LoadFolder(FStartPath, '')
  else
  begin
    ExeDir := ExtractFilePath(ParamStr(0));
    Found := False;
    for I := 0 to 2 do
    begin
      if I = 0 then Cand := ExeDir + 'examples\sample-icons'
      else if I = 1 then Cand := ExeDir + '..\examples\sample-icons'
      else Cand := ExeDir + '..\..\examples\sample-icons';
      if DirectoryExists(Cand) then begin Found := True; Break; end;
    end;
    if Found then LoadFolder(Cand, '');
  end;
  ApplyScenario(FScenario);
  LayoutResponsive;
  if (FScenario = 8) or (FScenario = 9) or (FScenario = 12) or (FScenario = 13) or (FScenario = 14) or (FScenario = 15) then
    FTimerAuto.Enabled := True;
end;

procedure TIconStudioForm.ApplyScenario(N: Integer);
var
  I: Integer;
begin
  if N = 0 then Exit;
  FCatSel := '';
  FFmtFilter := '';
  FSearch := '';
  FFavOnly := False;
  FSortMode := 0;
  case N of
    1: begin FDark := False; end;
    2: begin FDark := True; end;
    3: begin FDark := True; FFmtFilter := 'ICO'; end;
    4: begin FDark := False; FSearch := 'legacy'; end;
    5: begin FDark := False; FFmtFilter := 'PNG'; end;
    6: begin
      FDark := True;
      if FCats.IndexOf('app') >= 0 then FCatSel := 'app';
    end;
    7: begin FDark := False; FSearch := 'zzzz'; end;
    8: begin FDark := False; FFmtFilter := 'PNG'; end;
    9: begin FDark := False; FFmtFilter := 'PNG'; end;
    10: begin FDark := False; FFmtFilter := 'MP4'; end;
    11: begin FDark := True; FFmtFilter := 'MP4'; end;
    12: begin FDark := False; FFmtFilter := 'PNG'; end;
    13: begin FDark := True; FFmtFilter := 'PNG'; end;
    14: begin FDark := False; FFmtFilter := 'PNG'; end;
    15: begin FDark := True; FFmtFilter := 'PNG'; end;
  end;
  if ((N = 3) or (N = 10) or (N = 11)) and (Length(FItems) > 0) then
  begin
    for I := 0 to High(FItems) do
      if ((N = 3) and (FItems[I].Fmt = 'ICO')) or
         (((N = 10) or (N = 11)) and (FItems[I].Kind = 'video')) then
      begin
        FSelectedItem := I;
        Break;
      end;
  end;
  ApplyTheme;
  FreeThumbs;
  SetLength(FThumbs, Length(FItems));
  RefreshAll;
  case N of
    1: SetMsg('示例场景 1：浅色主界面 — 已加载目录，显示图标与图片资源网格');
    2: SetMsg('示例场景 2：深色主题 — 检视器展示尺寸、图层、透明通道与路径');
    3: SetMsg('示例场景 3：格式筛选 ICO — 多尺寸图标单独列出，可提取图层或重新编译');
    4: SetMsg('示例场景 4：搜索 legacy — 跨子目录定位历史格式 BMP / GIF / TGA / TIFF');
    5: SetMsg('示例场景 5：格式筛选 PNG — 常用位图资源');
    6: SetMsg('示例场景 6：按子目录分组 app — 深色主题');
    7: SetMsg('示例场景 7：空状态 — 无匹配资源时给出可恢复提示');
    8: SetMsg('示例场景 8：自动打开图像编辑器');
    9: SetMsg('示例场景 9：自动打开 ICO 编译器');
    10: SetMsg('示例场景 10：视频工作台 — 视频资源与 MediaStudio 播放 / Shotcut 剪辑入口');
    11: SetMsg('示例场景 11：视频工作台深色主题 — 外部工具联动入口');
    12: SetMsg('示例场景 12：AI 生成图标 — zSD Studio 生图 + 纯黑底自动转透明的浅色对话框');
    13: SetMsg('示例场景 13：AI 生成图标 — zSD Studio 生图 + 纯黑底自动转透明的深色对话框');
    14: SetMsg('示例场景 14：格式转换对话框 — 转出/转入 · 批量勾选 · 目标格式选择（浅色）');
    15: SetMsg('示例场景 15：格式转换对话框 — 转出/转入 · 批量勾选 · 目标格式选择（深色）');
  else
    SetMsg('就绪');
  end;
end;

procedure TIconStudioForm.TimerAutoTimer(Sender: TObject);
begin
  FTimerAuto.Enabled := False;
  if FScenario = 8 then OpenEditorForSelected
  else if FScenario = 9 then OpenCompilerForSelected
  else if (FScenario = 12) or (FScenario = 13) then BtnAiIconClick(nil)
  else if (FScenario = 14) or (FScenario = 15) then BtnConvertClick(nil);
end;

procedure TIconStudioForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if FSelectedItem < 0 then Exit;
  if (Key = VK_F1) then
    SetMsg('Z-IconStudio v' + IconStudioVersion + ' · 图标/图像/视频工作台 · 支持 --path=<目录> / --file=<文件> / --theme=dark / --scenario=N')
  else if Key = 70 then BtnFavoriteClick(nil)
  else if Key = 67 then BtnCopyPathClick(nil)
  else if Key = 13 then OpenEditorForSelected;
end;

procedure TIconStudioForm.EditSearchChange(Sender: TObject);
begin
  if FUpdating then Exit;
  FSearch := EditSearch.Text;
  RefreshAll;
end;

procedure TIconStudioForm.ComboFormatChange(Sender: TObject);
begin
  if FUpdating then Exit;
  if ComboFormat.ItemIndex <= 0 then FFmtFilter := ''
  else FFmtFilter := ComboFormat.Items[ComboFormat.ItemIndex];
  RefreshAll;
  SetMsg('格式筛选：' + FormatLabel);
end;

procedure TIconStudioForm.BtnOpenFolderClick(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
begin
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择图标 / 图像目录';
    Dlg.InitialDir := FRootPath;
    if Dlg.Execute then
    begin
      LoadFolder(Dlg.FileName, '');
      SetMsg('已打开目录：' + FRootPath);
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TIconStudioForm.BtnRefreshClick(Sender: TObject);
var
  Cur: string;
begin
  if FRootPath = '' then Exit;
  Cur := '';
  if (FSelectedItem >= 0) and (FSelectedItem < Length(FItems)) then
    Cur := FItems[FSelectedItem].Path;
  LoadFolder(FRootPath, Cur);
  SetMsg(Format('已刷新目录：%s（%d 个资源）', [FRootPath, Length(FItems)]));
end;

procedure TIconStudioForm.BtnFavOnlyClick(Sender: TObject);
begin
  FFavOnly := not FFavOnly;
  RefreshAll;
end;

procedure TIconStudioForm.BtnSortClick(Sender: TObject);
begin
  FSortMode := (FSortMode + 1) mod 4;
  RefreshAll;
  SetMsg('排序方式：' + SortLabel);
end;

procedure TIconStudioForm.BtnClearClick(Sender: TObject);
begin
  FCatSel := '';
  FFmtFilter := '';
  FSearch := '';
  FFavOnly := False;
  FSortMode := 0;
  FUpdating := True;
  EditSearch.Text := '';
  ComboFormat.ItemIndex := 0;
  FUpdating := False;
  RefreshAll;
  SetMsg('已清空全部筛选条件');
end;

procedure TIconStudioForm.BtnThemeClick(Sender: TObject);
begin
  FDark := not FDark;
  ApplyTheme;
  FreeThumbs;
  SetLength(FThumbs, Length(FItems));
  if FSelectedItem >= 0 then FPreviewItem := -1;
  RefreshAll;
  if FDark then SetMsg('已切换到深色主题') else SetMsg('已切换到浅色主题');
end;

procedure TIconStudioForm.ListBoxCatsClick(Sender: TObject);
var
  K: Integer;
begin
  if FUpdating then Exit;
  K := ListBoxCats.ItemIndex;
  if K <= 0 then FCatSel := ''
  else if K = 1 then FCatSel := '*'
  else if K - 2 < FCats.Count then FCatSel := FCats[K - 2]
  else FCatSel := '';
  RefreshAll;
end;

procedure TIconStudioForm.OpenEditorForSelected;
var
  Dlg: TImageEditorForm;
  Idx: Integer;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  if FItems[Idx].Kind = 'video' then
  begin
    BtnPlayMediaClick(nil);
    Exit;
  end;
  if FItems[Idx].Fmt = 'SVG' then
  begin
    SetMsg('SVG 为矢量元数据，无法直接栅格编辑；请选择 ICO/PNG/JPG/BMP/GIF/TGA/TIFF。');
    Exit;
  end;
  Dlg := TImageEditorForm.Create(Self);
  try
    Dlg.SourcePath := FItems[Idx].Path;
    Dlg.DarkTheme := FDark;
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
  FPreviewItem := -1;
  SetMsg('编辑器已关闭：' + FItems[Idx].Path);
end;

procedure TIconStudioForm.OpenCompilerForSelected;
var
  Dlg: TIcoCompilerForm;
  Idx: Integer;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  if FItems[Idx].Fmt = 'SVG' then
  begin
    SetMsg('SVG 为矢量元数据，无法直接编译为 ICO；请先准备位图源。');
    Exit;
  end;
  Dlg := TIcoCompilerForm.Create(Self);
  try
    Dlg.SourcePath := FItems[Idx].Path;
    Dlg.DarkTheme := FDark;
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
  SetMsg('ICO 编译器已关闭：' + FItems[Idx].Path);
end;

procedure TIconStudioForm.BtnEditImageClick(Sender: TObject);
begin
  OpenEditorForSelected;
end;

procedure TIconStudioForm.BtnCompileIcoClick(Sender: TObject);
begin
  OpenCompilerForSelected;
end;

procedure TIconStudioForm.BtnExtractIcoClick(Sender: TObject);
var
  Idx: Integer;
  Dlg: TSelectDirectoryDialog;
  Res: string;
begin
  if FSelectedItem < 0 then Exit;
  Idx := FSelectedItem;
  if (Idx < 0) or (Idx >= Length(FItems)) then Exit;
  if FItems[Idx].Fmt <> 'ICO' then
  begin
    SetMsg('仅 ICO 文件支持提取图层。');
    Exit;
  end;
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择图层输出目录';
    Dlg.InitialDir := ExtractFileDir(FItems[Idx].Path);
    if not Dlg.Execute then Exit;
    Res := ExtractIcoJSON(FItems[Idx].Path, Dlg.FileName);
    if Pos('"ok":true', Res) > 0 then
    begin
      SetMsg('已提取 ICO 图层到：' + Dlg.FileName);
      LoadFolder(FRootPath, FItems[Idx].Path);
    end
    else
      SetMsg('图层提取失败：' + Res);
  finally
    Dlg.Free;
  end;
end;

procedure TIconStudioForm.BtnConvertClick(Sender: TObject);
var
  Idx: Integer;
  Dlg: TFormatConvertForm;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  Dlg := TFormatConvertForm.Create(Self);
  try
    Dlg.RootPath := FRootPath;
    Dlg.InitialFile := FItems[Idx].Path;
    Dlg.DefaultOutDir := ExtractFileDir(FItems[Idx].Path);
    Dlg.DarkTheme := FDark;
    Dlg.ShowModal;
    if Dlg.DidConvert and (Dlg.LastSummary <> '') then
    begin
      SetMsg(Dlg.LastSummary);
      if Dlg.LastOutputPath <> '' then
      begin
        if Pos(LowerCase(IncludeTrailingPathDelimiter(ExpandFileName(FRootPath))),
          LowerCase(ExpandFileName(Dlg.LastOutputPath))) = 1 then
          LoadFolder(FRootPath, Dlg.LastOutputPath)
        else
          LoadFolder(ExtractFileDir(ExpandFileName(Dlg.LastOutputPath)), Dlg.LastOutputPath);
      end;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TIconStudioForm.BtnFavoriteClick(Sender: TObject);
var
  Idx, P: Integer;
begin
  if FSelectedItem < 0 then Exit;
  Idx := FSelectedItem;
  P := FFFavPaths.IndexOf(FItems[Idx].Path);
  if P >= 0 then
  begin
    FFFavPaths.Delete(P);
    SetMsg('已取消收藏：' + FItems[Idx].Name);
  end
  else
  begin
    FFFavPaths.Add(FItems[Idx].Path);
    SetMsg('已收藏：' + FItems[Idx].Name);
  end;
  RefreshAll;
end;

procedure TIconStudioForm.BtnCopyPathClick(Sender: TObject);
begin
  if FSelectedItem < 0 then Exit;
  Clipboard.AsText := FItems[FSelectedItem].Path;
  SetMsg('已复制路径到剪贴板：' + FItems[FSelectedItem].Path);
end;

procedure TIconStudioForm.BtnCycleSizeClick(Sender: TObject);
begin
  FThumbSizeIdx := (FThumbSizeIdx + 1) mod 3;
  { 缩略图尺寸档位变化后必须丢弃旧尺寸缓存，按新 PreviewBox 重新生成 }
  FreeThumbs;
  SetLength(FThumbs, Length(FItems));
  ApplyGridMetrics;
  if FSelectedItem >= 0 then
    BtnCycleSize.Caption := Format('⇄ 缩略图：%d px', [PreviewBox]);
  GridAssets.Invalidate;
  SetMsg(Format('缩略图尺寸已切换为 %d px', [PreviewBox]));
end;

procedure TIconStudioForm.BtnPaintFEClick(Sender: TObject);
var
  Idx: Integer;
  Src, OutPath: string;
  Res: TPaintFEReturnResult;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  Src := FItems[Idx].Path;
  if not CanPaintFEEdit(Src) then
  begin
    SetMsg('PaintFE 精修仅支持位图图像（ICO/PNG/JPG/BMP/GIF/TGA/TIFF），视频请使用 Shotcut 或 MediaStudio。');
    Exit;
  end;
  if ResolvePaintFEExe = '' then
  begin
    SetMsg('未找到 PaintFE-LF：请设置 ZICONSTUDIO_PAINTFE_EXE 或 ZSNAP_PAINTFE_EXE，或安装 PaintFE。');
    Exit;
  end;
  OutPath := BuildPaintFEOutputPath(Src);
  SetMsg('正在打开 PaintFE 精修：' + ExtractFileName(Src) + '（完成后自动返回并另存新图）');
  Hide;
  try
    RunPaintFEEdit(Src, OutPath, '', 0, Res);
  finally
    Show;
    BringToFront;
  end;
  if (Res.Status = phsOk) and FileExists(Res.OutputFile) then
  begin
    LoadFolder(FRootPath, Res.OutputFile);
    SetMsg('PaintFE 精修完成：已生成 ' + ExtractFileName(Res.OutputFile) + '（原图保留）');
  end
  else if Res.Status = phsCancelled then
    SetMsg('已取消 PaintFE 精修，原图未改动')
  else
    SetMsg('PaintFE 精修未完成：' + Res.Message);
end;

procedure TIconStudioForm.BtnShotcutClick(Sender: TObject);
var
  Idx: Integer;
  Src, OutPath, ProjPath: string;
  Res: TShotcutEditResult;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  Src := FItems[Idx].Path;
  if not CanShotcutEdit(Src) then
  begin
    SetMsg('Shotcut 剪辑仅支持视频文件（MP4/M4V/MKV/MOV/AVI/WEBM/WMV）。');
    Exit;
  end;
  if ResolveShotcutExe = '' then
  begin
    SetMsg('未找到 Z-Shotcut-LF：请设置 ZICONSTUDIO_SHOTCUT_EXE 或 ZSNAP_SHOTCUT_EXE，或安装 Shotcut。');
    Exit;
  end;
  if ResolveShotcutBridgeExe = '' then
  begin
    SetMsg('缺少 Shotcut 桥接程序 ziconstudio-shotcut-bridge.exe。');
    Exit;
  end;
  if not LingoFuseRuntimeReady then
  begin
    SetMsg('LingoFuse 运行库缺失：请确保程序目录含 LingoFuse64.dll、z_ipc_64.dll、mimalloc64.dll。');
    Exit;
  end;
  BuildShotcutOutputPaths(Src, OutPath, ProjPath);
  SetMsg('正在打开 Z-Shotcut-LF 编辑器：完成并导出后将自动返回工作台');
  Hide;
  try
    RunShotcutEdit(Src, OutPath, ProjPath, Res);
  finally
    Show;
    BringToFront;
  end;
  if Res.Ok then
  begin
    LoadFolder(FRootPath, Res.OutputFile);
    SetMsg('Shotcut 剪辑完成：已导出 ' + ExtractFileName(Res.OutputFile) + '（工程文件 ' + ExtractFileName(Res.ProjectFile) + '，原视频保留）');
  end
  else if Res.Cancelled then
    SetMsg('已取消 Shotcut 剪辑，原视频保留')
  else
    SetMsg('Shotcut 剪辑未完成：' + Res.Message);
end;

procedure TIconStudioForm.BtnPlayMediaClick(Sender: TObject);
var
  Idx: Integer;
  Src, Err: string;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  Src := FItems[Idx].Path;
  if not CanMediaStudioPlay(Src) then
  begin
    SetMsg('MediaStudio 播放仅支持视频文件（MP4/M4V/MKV/MOV/AVI/WEBM/WMV）。');
    Exit;
  end;
  if LaunchMediaStudio(Src, Err) then
    SetMsg('已启动 Z-MediaStudio 播放：' + ExtractFileName(Src))
  else
    SetMsg('无法启动 Z-MediaStudio 播放：' + Err);
end;

procedure TIconStudioForm.BtnAiIconClick(Sender: TObject);
var
  Dlg: TAiIconDialog;
  OutDir, OutPath: string;
begin
  Dlg := TAiIconDialog.Create(Self);
  try
    if FRootPath <> '' then OutDir := FRootPath
    else OutDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'output';
    Dlg.DefaultOutDir := OutDir;
    Dlg.DefaultThemeDark := FDark;
    Dlg.ShowModal;
    OutPath := Dlg.GeneratedPath;
    if (OutPath <> '') and FileExists(OutPath) then
    begin
      if (FRootPath <> '') and
         (LowerCase(ExcludeTrailingPathDelimiter(ExtractFileDir(ExpandFileName(OutPath)))) =
          LowerCase(ExcludeTrailingPathDelimiter(ExpandFileName(FRootPath)))) then
        LoadFolder(FRootPath, OutPath)
      else
        LoadFolder(ExtractFileDir(ExpandFileName(OutPath)), OutPath);
      SetMsg('AI 图标生成完成：' + ExtractFileName(OutPath) + '（纯黑底已自动转透明，可继续编译 ICO 或 PaintFE 精修）');
    end
    else if Dlg.GeneratedJSON <> '' then
      SetMsg('AI 图标生成未完成：' + JsonGetString(Dlg.GeneratedJSON, 'message') +
        '（' + JsonGetString(Dlg.GeneratedJSON, 'error') + '）')
    else
      SetMsg('已关闭 AI 生成图标对话框');
  finally
    Dlg.Free;
  end;
end;

procedure TIconStudioForm.BtnChromaKeyClick(Sender: TObject);
var
  Idx: Integer;
  Src, OutPath, J, Msg: string;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  Src := FItems[Idx].Path;
  if (FItems[Idx].Kind = 'video') or (FItems[Idx].Fmt = 'SVG') then
  begin
    SetMsg('黑底转透明仅支持位图图像（PNG/JPG/BMP/GIF/TGA/TIFF/ICO），视频与 SVG 请使用对应工具。');
    Exit;
  end;
  SetMsg('正在执行黑底转透明：' + ExtractFileName(Src) + '（色键 #000000，容差 16，柔边 48，自动去黑边）');
  StatusBar1.Repaint;
  J := ChromaKeyToolJSON(Src, '', '#000000', 16, 48, 'edge', True);
  if JsonGetString(J, 'ok') = 'true' then
  begin
    OutPath := JsonGetString(J, 'output');
    if FileExists(OutPath) then
    begin
      LoadFolder(FRootPath, OutPath);
      Msg := Format('黑底转透明完成：已生成 %s（%d×%d，移除 %d 像素，柔边还原 %d 像素，原图保留）',
        [ExtractFileName(OutPath), JsonGetInt(J, 'width', 0), JsonGetInt(J, 'height', 0),
         JsonGetInt(J, 'removedPixels', 0), JsonGetInt(J, 'semiTransparentPixels', 0)]);
      SetMsg(Msg);
    end
    else
      SetMsg('黑底转透明完成但输出文件不存在：' + OutPath);
  end
  else
    SetMsg('黑底转透明失败：' + JsonGetString(J, 'message') + '（' + JsonGetString(J, 'error') + '）');
end;

procedure TIconStudioForm.BtnClassifyClick(Sender: TObject);
var
  I, Total, Gray, FailN, SelIdx: Integer;
  CR: TIconClassRecord;
  OldCursor: TCursor;
begin
  if Length(FItems) = 0 then Exit;
  SelIdx := FSelectedItem;
  OldCursor := Screen.Cursor;
  Screen.Cursor := crHourGlass;
  BtnClassify.Enabled := False;
  try
    Total := 0;
    Gray := 0;
    FailN := 0;
    for I := 0 to High(FItems) do
    begin
      if (FItems[I].Path = '') or
        ((FItems[I].Kind <> 'image') and (FItems[I].Kind <> 'icon')) then
        Continue;
      CR := ClassifyImageFile(FItems[I].Path, True);
      ApplyClassRecord(FItems[I], CR);
      if FItems[I].Classified then
      begin
        Inc(Total);
        if FItems[I].ClassNeedLLM and (not FItems[I].ClassHasLLM) then Inc(Gray);
      end
      else
        Inc(FailN);
    end;
    FlushClassifyCache;
    if (SelIdx >= 0) and (SelIdx < Length(FItems)) then
    begin
      FSelectedItem := SelIdx;
      UpdateInspector;
    end;
    GridAssets.Invalidate;
    UpdateStatusPanels;
    SetMsg(Format('智能分类完成：%d 个已分类，灰区 %d 个，失败 %d 个；灰区可点“✨ AI 精分”或运行 classify --deep。',
      [Total, Gray, FailN]));
  finally
    Screen.Cursor := OldCursor;
    BtnClassify.Enabled := Length(FItems) > 0;
  end;
end;

procedure TIconStudioForm.BtnAiClassifyClick(Sender: TObject);
var
  Idx: Integer;
  BaseRec, Rec: TIconClassRecord;
  Err, Summary: string;
  OldCursor: TCursor;
begin
  if (FSelectedItem < 0) or (FSelectedItem >= Length(FItems)) then Exit;
  Idx := FSelectedItem;
  if FItems[Idx].Kind = 'video' then
  begin
    SetMsg('AI 精分仅支持位图图标/图像，视频资源不支持。');
    Exit;
  end;
  if (FItems[Idx].Fmt = 'SVG') or (FItems[Idx].Kind = 'vector') then
  begin
    SetMsg('AI 精分仅支持位图图像；SVG 请先转为 PNG。');
    Exit;
  end;
  OldCursor := Screen.Cursor;
  Screen.Cursor := crHourGlass;
  BtnAiClassify.Enabled := False;
  try
    BaseRec := ClassifyImageFile(FItems[Idx].Path, True);
    Rec := Default(TIconClassRecord);
    SetMsg('正在调用本地 Z-AgentHub 视觉模型精分：' + FItems[Idx].Name + ' …');
    StatusBar1.Repaint;
    if not AiRefineRecord(FItems[Idx].Path, BaseRec, Rec, Err, 20000) then
    begin
      SetMsg('AI 精分失败：' + Err + '（算法分类结果已保留）');
      UpdateInspector;
      Exit;
    end;
    ApplyClassRecord(FItems[Idx], Rec);
    FlushClassifyCache;
    UpdateInspector;
    GridAssets.Invalidate;
    UpdateStatusPanels;
    Summary := ClassRecordSummary(Rec);
    SetMsg('AI 精分完成：' + Summary);
  finally
    Screen.Cursor := OldCursor;
    BtnAiClassify.Enabled := (FSelectedItem >= 0) and FItems[FSelectedItem].Classified;
  end;
end;

end.

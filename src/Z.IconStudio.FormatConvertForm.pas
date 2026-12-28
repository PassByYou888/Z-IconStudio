unit Z.IconStudio.FormatConvertForm;

{ Dedicated modal format conversion dialog for Z-IconStudio.
  Supports explicit export ("转出") vs import ("转入") directions, target format
  selection, batch source checklist, output directory selection and per-file
  result log. Source files are never overwritten. }

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, LCLType, Graphics, Forms, Controls, Dialogs, StdCtrls,
  ExtCtrls, CheckLst, ComCtrls, Math, StrUtils,
  Z.IconStudio.Types, Z.IconStudio.Imaging;

type
  TFormatConvertForm = class(TForm)
    PanelHeader: TPanel;
    LabelTitle: TLabel;
    LabelSub: TLabel;
    PanelSources: TPanel;
    LabelSourcesTitle: TLabel;
    LabelSourceCount: TLabel;
    CheckListSources: TCheckListBox;
    BtnAddFiles: TButton;
    BtnAddFolder: TButton;
    BtnSelectAll: TButton;
    BtnSelectNone: TButton;
    LabelSourceHint: TLabel;
    PanelSettings: TPanel;
    LabelSettingsTitle: TLabel;
    LabelDirection: TLabel;
    RadioExport: TRadioButton;
    RadioImport: TRadioButton;
    LabelDirectionHint: TLabel;
    LabelTarget: TLabel;
    ComboTarget: TComboBox;
    LabelTargetHint: TLabel;
    LabelQuality: TLabel;
    ComboQuality: TComboBox;
    LabelOutDir: TLabel;
    EditOutDir: TEdit;
    BtnBrowse: TButton;
    LabelOutHint: TLabel;
    PanelSummary: TPanel;
    LabelSummary: TLabel;
    LabelResult: TLabel;
    MemoResult: TMemo;
    PanelFooter: TPanel;
    LabelStatus: TLabel;
    ProgressBar: TProgressBar;
    BtnConvert: TButton;
    BtnClose: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormDestroy(Sender: TObject);
    procedure DirectionChange(Sender: TObject);
    procedure SettingsChange(Sender: TObject);
    procedure OutDirChange(Sender: TObject);
    procedure SourcesChanged(Sender: TObject);
    procedure SourcesKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BtnAddFilesClick(Sender: TObject);
    procedure BtnAddFolderClick(Sender: TObject);
    procedure BtnSelectAllClick(Sender: TObject);
    procedure BtnSelectNoneClick(Sender: TObject);
    procedure BtnBrowseClick(Sender: TObject);
    procedure BtnConvertClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
  private
    FPaths: TStringList;
    FListLoaded: Boolean;
    FUpdating: Boolean;
    FBusy: Boolean;
    FDark: Boolean;
    procedure ApplyTheme;
    procedure LayoutResponsive;
    procedure LoadInitialList;
    procedure AddPath(const APath: string; AChecked: Boolean);
    function AddFolderPaths(const AFolder: string): Integer;
    function RasterImagePath(const APath: string): Boolean;
    function TargetExt: string;
    function TargetFormatName: string;
    function TargetHint: string;
    function SelectedQuality: Integer;
    function UniqueTargetPath(const ASrc, OutDir, Base, Ext: string): string;
    function ConvertOne(const Src, Dst, Ext: string; Quality: Integer; out Err: string): Boolean;
    procedure UpdateCheckedCount;
    procedure UpdateSummary;
    procedure UpdateDirectionUI;
    procedure SetBusy(Busy: Boolean);
  public
    RootPath: string;
    InitialFile: string;
    DefaultOutDir: string;
    DarkTheme: Boolean;
    DidConvert: Boolean;
    LastOutputPath: string;
    LastSummary: string;
    function CheckedCount: Integer;
  end;

implementation

{$R *.lfm}

function TFormatConvertForm.RasterImagePath(const APath: string): Boolean;
var
  E: string;
begin
  E := LowerCase(ExtractFileExt(APath));
  Result := (E = '.ico') or (E = '.png') or (E = '.jpg') or (E = '.jpeg') or
    (E = '.bmp') or (E = '.gif') or (E = '.tga') or (E = '.tif') or (E = '.tiff');
end;

function TFormatConvertForm.CheckedCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  if CheckListSources = nil then Exit;
  for I := 0 to CheckListSources.Items.Count - 1 do
    if CheckListSources.Checked[I] then Inc(Result);
end;

procedure TFormatConvertForm.AddPath(const APath: string; AChecked: Boolean);
var
  Full, E, ItemText: string;
  Idx: Integer;
begin
  if Trim(APath) = '' then Exit;
  Full := ExpandFileName(Trim(APath));
  if not FileExists(Full) then Exit;
  if not RasterImagePath(Full) then Exit;
  if FPaths.IndexOf(Full) >= 0 then Exit;
  E := UpperCase(StringReplace(ExtractFileExt(Full), '.', '', []));
  if E = 'JPEG' then E := 'JPG';
  if E = 'TIF' then E := 'TIFF';
  ItemText := ExtractFileName(Full) + '  |  ' + E;
  Idx := FPaths.Add(Full);
  CheckListSources.Items.Add(ItemText);
  CheckListSources.Checked[Idx] := AChecked;
end;

function TFormatConvertForm.AddFolderPaths(const AFolder: string): Integer;
var
  Tmp: TStringList;
  I, Before: Integer;
begin
  Result := 0;
  if not DirectoryExists(AFolder) then Exit;
  Tmp := TStringList.Create;
  try
    ScanMediaFiles(AFolder, Tmp, 2000);
    Before := CheckListSources.Items.Count;
    for I := 0 to Tmp.Count - 1 do
      if RasterImagePath(Tmp[I]) then AddPath(Tmp[I], True);
    Result := CheckListSources.Items.Count - Before;
  finally
    Tmp.Free;
  end;
end;

procedure TFormatConvertForm.LoadInitialList;
var
  Tmp: TStringList;
  I, Idx: Integer;
  FullInit: string;
begin
  CheckListSources.Items.Clear;
  FPaths.Clear;
  FUpdating := True;
  try
    if (RootPath <> '') and DirectoryExists(RootPath) then
    begin
      Tmp := TStringList.Create;
      try
        ScanMediaFiles(RootPath, Tmp, 2000);
        for I := 0 to Tmp.Count - 1 do
          if RasterImagePath(Tmp[I]) then AddPath(Tmp[I], False);
      finally
        Tmp.Free;
      end;
    end;
    if Trim(InitialFile) <> '' then
    begin
      FullInit := ExpandFileName(Trim(InitialFile));
      Idx := FPaths.IndexOf(FullInit);
      if Idx < 0 then
      begin
        AddPath(FullInit, True);
        Idx := FPaths.IndexOf(FullInit);
      end
      else
        CheckListSources.Checked[Idx] := True;
      if Idx >= 0 then
      begin
        CheckListSources.ItemIndex := Idx;
        CheckListSources.TopIndex := Max(0, Idx - 3);
      end;
    end;
    if (CheckListSources.Items.Count > 0) and (CheckedCount = 0) then
      CheckListSources.Checked[0] := True;
  finally
    FUpdating := False;
  end;
  if Trim(EditOutDir.Text) = '' then
  begin
    if Trim(DefaultOutDir) <> '' then
      EditOutDir.Text := DefaultOutDir
    else if Trim(InitialFile) <> '' then
      EditOutDir.Text := ExtractFileDir(ExpandFileName(InitialFile))
    else if (RootPath <> '') and DirectoryExists(RootPath) then
      EditOutDir.Text := RootPath
    else
      EditOutDir.Text := GetCurrentDir;
  end;
  UpdateCheckedCount;
  UpdateSummary;
end;

function TFormatConvertForm.TargetExt: string;
begin
  if RadioImport.Checked then
  begin
    case ComboTarget.ItemIndex of
      1: Result := '.ico';
    else
      Result := '.png';
    end;
  end
  else
  begin
    case ComboTarget.ItemIndex of
      1: Result := '.jpg';
      2: Result := '.bmp';
      3: Result := '.tga';
      4: Result := '.tiff';
      5: Result := '.ico';
    else
      Result := '.png';
    end;
  end;
end;

function TFormatConvertForm.TargetFormatName: string;
begin
  Result := UpperCase(StringReplace(TargetExt, '.', '', []));
end;

function TFormatConvertForm.TargetHint: string;
var
  E: string;
begin
  E := TargetExt;
  if E = '.ico' then
    Result := 'ICO：自动生成 16 / 24 / 32 / 48 / 64 / 128 / 256 七层，fit 等比居中透明补齐。'
  else if E = '.jpg' then
    Result := 'JPG：有损压缩，适合照片与发布图；透明像素会合成到白色背景。'
  else if E = '.bmp' then
    Result := 'BMP：无损未压缩位图，兼容性高但文件较大。'
  else if E = '.tga' then
    Result := 'TGA：无损 TrueColor 位图，常用于游戏引擎与设计素材。'
  else if E = '.tiff' then
    Result := 'TIFF：无损文档图像格式，适合归档与印刷流程。'
  else
    Result := 'PNG：无损压缩并保留透明通道，工作台与图标流程首选。';
end;

function TFormatConvertForm.SelectedQuality: Integer;
begin
  case ComboQuality.ItemIndex of
    0: Result := 70;
    1: Result := 82;
  else
    Result := 92;
  end;
end;

function TFormatConvertForm.UniqueTargetPath(const ASrc, OutDir, Base, Ext: string): string;
var
  N: Integer;
  SrcFull: string;
begin
  SrcFull := ExpandFileName(ASrc);
  Result := IncludeTrailingPathDelimiter(OutDir) + Base + Ext;
  if (not SameText(ExpandFileName(Result), SrcFull)) and (not FileExists(Result)) then Exit;
  Result := IncludeTrailingPathDelimiter(OutDir) + Base + '_converted' + Ext;
  N := 2;
  while (SameText(ExpandFileName(Result), SrcFull)) or FileExists(Result) do
  begin
    Result := IncludeTrailingPathDelimiter(OutDir) + Base + '_converted_' + IntToStr(N) + Ext;
    Inc(N);
  end;
end;

function TFormatConvertForm.ConvertOne(const Src, Dst, Ext: string;
  Quality: Integer; out Err: string): Boolean;
var
  Img: TRgbaImage;
begin
  Result := False;
  Err := '';
  if not LoadImageFile(Src, Img, Err) then Exit;
  if Ext = '.ico' then
    Result := CompileIcoFromImage(Img, Dst, '16,24,32,48,64,128,256', 'fit', Err)
  else
    Result := SaveImageFile(Dst, Img, Quality, Err);
end;

procedure TFormatConvertForm.UpdateCheckedCount;
var
  N: Integer;
begin
  if FUpdating or (CheckListSources = nil) then Exit;
  N := CheckedCount;
  LabelSourceCount.Caption := Format('已勾选 %d / 共 %d 项', [N, CheckListSources.Items.Count]);
end;

procedure TFormatConvertForm.UpdateSummary;
var
  Ext, Dir, DirState: string;
  N: Integer;
begin
  if FUpdating or (LabelSummary = nil) then Exit;
  N := CheckedCount;
  Ext := TargetFormatName;
  Dir := Trim(EditOutDir.Text);
  if Dir = '' then DirState := '未设置输出目录' else DirState := Dir;
  if N <= 0 then
    LabelSummary.Caption := '尚未勾选源文件：请在左侧勾选至少 1 项，或点击“添加文件/添加目录”。'
  else
    LabelSummary.Caption := Format('准备就绪：已勾选 %d 个文件 → %s（%s）', [N, Ext,
      IfThen(RadioImport.Checked, '转入工作台', '转出副本')]) + LineEnding +
      '输出：' + DirState;
  UpdateCheckedCount;
  LabelTargetHint.Caption := TargetHint;
  LabelQuality.Enabled := (not RadioImport.Checked) and (TargetExt = '.jpg');
  ComboQuality.Enabled := LabelQuality.Enabled;
end;

procedure TFormatConvertForm.UpdateDirectionUI;
begin
  if FUpdating then Exit;
  FUpdating := True;
  try
    ComboTarget.Items.BeginUpdate;
    try
      ComboTarget.Items.Clear;
      if RadioImport.Checked then
      begin
        ComboTarget.Items.Add('PNG 位图（工作台标准图像）');
        ComboTarget.Items.Add('ICO 多尺寸图标（16–256 七层）');
        LabelDirectionHint.Caption := '转入：把外部或其他格式统一为工作台可直接使用的 PNG / ICO，转换后自动刷新并定位结果。';
      end
      else
      begin
        ComboTarget.Items.Add('PNG 图像（*.png）');
        ComboTarget.Items.Add('JPEG 图像（*.jpg）');
        ComboTarget.Items.Add('BMP 图像（*.bmp）');
        ComboTarget.Items.Add('TGA 图像（*.tga）');
        ComboTarget.Items.Add('TIFF 图像（*.tiff）');
        ComboTarget.Items.Add('ICO 多尺寸图标（16–256 七层）');
        LabelDirectionHint.Caption := '转出：把勾选的源图另存为其他格式，用于发布、打包或交付；不修改源文件。';
      end;
      ComboTarget.ItemIndex := 0;
    finally
      ComboTarget.Items.EndUpdate;
    end;
  finally
    FUpdating := False;
  end;
  UpdateSummary;
end;

procedure TFormatConvertForm.SetBusy(Busy: Boolean);
begin
  FBusy := Busy;
  BtnConvert.Enabled := not Busy;
  BtnClose.Enabled := not Busy;
  BtnAddFiles.Enabled := not Busy;
  BtnAddFolder.Enabled := not Busy;
  BtnSelectAll.Enabled := not Busy;
  BtnSelectNone.Enabled := not Busy;
  BtnBrowse.Enabled := not Busy;
  RadioExport.Enabled := not Busy;
  RadioImport.Enabled := not Busy;
  ComboTarget.Enabled := not Busy;
  EditOutDir.Enabled := not Busy;
  CheckListSources.Enabled := not Busy;
  if Busy then
  begin
    BtnConvert.Caption := '⏳ 转换中…';
    BtnClose.Caption := '请稍候';
  end
  else
  begin
    BtnConvert.Caption := '⇄ 开始转换';
    BtnClose.Caption := '关闭';
    ComboQuality.Enabled := LabelQuality.Enabled;
  end;
end;

procedure TFormatConvertForm.ApplyTheme;
var
  Bg, Pnl, Txt, Sub, PreviewBg, TipBg: TColor;
begin
  if FDark then
  begin
    Bg := $1F1A19; Pnl := $2C2523; Txt := $F8F4F2; Sub := $B2A19A;
    PreviewBg := $27201E; TipBg := $332A28;
  end
  else
  begin
    Bg := $FAF6F5; Pnl := $FFFFFF; Txt := $37291F; Sub := $80726B;
    PreviewBg := $F8F4F3; TipBg := $F4ECE9;
  end;
  Self.Color := Bg;
  PanelHeader.Color := $37291F;
  LabelTitle.Font.Color := $F7FAFF;
  LabelSub.Font.Color := $C7D2E8;
  PanelSources.Color := Pnl;
  PanelSettings.Color := Pnl;
  PanelFooter.Color := Pnl;
  PanelSummary.Color := TipBg;
  LabelSourcesTitle.Font.Color := Txt;
  LabelSourceCount.Font.Color := Sub;
  LabelSourceHint.Font.Color := Sub;
  CheckListSources.Color := PreviewBg;
  CheckListSources.Font.Color := Txt;
  LabelSettingsTitle.Font.Color := Txt;
  LabelDirection.Font.Color := Txt;
  RadioExport.Font.Color := Txt;
  RadioImport.Font.Color := Txt;
  LabelDirectionHint.Font.Color := Sub;
  LabelTarget.Font.Color := Txt;
  ComboTarget.Color := PreviewBg;
  ComboTarget.Font.Color := Txt;
  LabelTargetHint.Font.Color := Sub;
  LabelQuality.Font.Color := Txt;
  ComboQuality.Color := PreviewBg;
  ComboQuality.Font.Color := Txt;
  LabelOutDir.Font.Color := Txt;
  EditOutDir.Color := PreviewBg;
  EditOutDir.Font.Color := Txt;
  LabelOutHint.Font.Color := Sub;
  LabelSummary.Font.Color := Txt;
  LabelResult.Font.Color := Txt;
  MemoResult.Color := PreviewBg;
  MemoResult.Font.Color := Txt;
  LabelStatus.Font.Color := Sub;
end;

procedure TFormatConvertForm.LayoutResponsive;
var
  BodyTop, BodyH, SourcesW, ContentW, ListH, BtnTop, HintTop: Integer;
  Gap, Avail, WAdd, WAll, WNone, X: Integer;
  FootW, StatusW, BtnCloseLeft, BtnConvertLeft: Integer;
begin
  if (PanelHeader = nil) or (PanelFooter = nil) or (PanelSources = nil) or (PanelSettings = nil) then Exit;
  PanelHeader.SetBounds(0, 0, ClientWidth, 72);
  LabelTitle.SetBounds(24, 10, Max(200, ClientWidth - 48), 32);
  LabelSub.SetBounds(26, 46, Max(200, ClientWidth - 54), 20);

  FootW := 72;
  PanelFooter.SetBounds(0, ClientHeight - FootW, ClientWidth, FootW);
  BodyTop := 72;
  BodyH := Max(200, ClientHeight - BodyTop - FootW);
  SourcesW := (ClientWidth * 55) div 100;
  if SourcesW < 500 then SourcesW := 500;
  if SourcesW > 640 then SourcesW := 640;
  if SourcesW > ClientWidth - 400 then SourcesW := Max(400, ClientWidth - 400);
  PanelSources.SetBounds(0, BodyTop, SourcesW, BodyH);
  PanelSettings.SetBounds(SourcesW, BodyTop, Max(400, ClientWidth - SourcesW), BodyH);

  ContentW := Max(300, PanelSources.ClientWidth - 40);
  LabelSourcesTitle.SetBounds(20, 18, Max(120, ContentW - 210), 24);
  LabelSourceCount.SetBounds(20 + ContentW - 200, 20, 200, 22);
  BtnTop := BodyH - 104;
  if BtnTop < 200 then BtnTop := 200;
  HintTop := BtnTop + 44;
  ListH := Max(120, BtnTop - 10 - 52);
  CheckListSources.SetBounds(20, 52, ContentW, ListH);

  Gap := 8;
  Avail := Max(360, ContentW - Gap * 3);
  WAdd := (Avail * 30) div 100;
  WAll := (Avail * 18) div 100;
  WNone := Avail - WAdd * 2 - WAll;
  BtnAddFiles.SetBounds(20, BtnTop, WAdd, 34);
  BtnAddFolder.SetBounds(20 + WAdd + Gap, BtnTop, WAdd, 34);
  BtnSelectAll.SetBounds(20 + WAdd * 2 + Gap * 2, BtnTop, WAll, 34);
  BtnSelectNone.SetBounds(20 + WAdd * 2 + WAll + Gap * 3, BtnTop, WNone, 34);
  LabelSourceHint.SetBounds(20, HintTop, ContentW, Max(30, BodyH - HintTop - 16));

  X := 24;
  ContentW := Max(320, PanelSettings.ClientWidth - 48);
  LabelSettingsTitle.SetBounds(X, 18, ContentW, 24);
  LabelDirection.SetBounds(X, 54, ContentW, 22);
  RadioExport.SetBounds(X, 78, ContentW, 24);
  RadioImport.SetBounds(X, 106, ContentW, 24);
  LabelDirectionHint.SetBounds(X, 136, ContentW, 34);
  LabelTarget.SetBounds(X, 178, ContentW, 22);
  ComboTarget.SetBounds(X, 204, ContentW, 34);
  LabelTargetHint.SetBounds(X, 242, ContentW, 34);
  LabelQuality.SetBounds(X, 282, 232, 22);
  ComboQuality.SetBounds(X + 240, 276, Max(100, ContentW - 240), 32);
  LabelOutDir.SetBounds(X, 320, ContentW, 22);
  EditOutDir.SetBounds(X, 346, Max(120, ContentW - 84), 34);
  BtnBrowse.SetBounds(X + ContentW - 76, 346, 76, 34);
  LabelOutHint.SetBounds(X, 386, ContentW, 34);
  PanelSummary.SetBounds(X, 424, ContentW, 50);
  LabelSummary.SetBounds(12, 8, Max(100, ContentW - 24), 34);
  LabelResult.SetBounds(X, 482, ContentW, 22);
  MemoResult.SetBounds(X, 508, ContentW, Max(44, PanelSettings.ClientHeight - 508 - 16));

  BtnCloseLeft := ClientWidth - 24 - 120;
  BtnConvertLeft := BtnCloseLeft - 12 - 190;
  StatusW := Max(180, BtnConvertLeft - 24 - 20);
  LabelStatus.SetBounds(24, 12, StatusW, 22);
  ProgressBar.SetBounds(24, 42, StatusW, 12);
  BtnConvert.SetBounds(BtnConvertLeft, 16, 190, 40);
  BtnClose.SetBounds(BtnCloseLeft, 16, 120, 40);
end;

procedure TFormatConvertForm.FormCreate(Sender: TObject);
begin
  FPaths := TStringList.Create;
  FPaths.CaseSensitive := False;
  FListLoaded := False;
  FUpdating := False;
  FBusy := False;
  FDark := False;
  DidConvert := False;
  LastOutputPath := '';
  LastSummary := '';
  ComboQuality.Items.BeginUpdate;
  try
    ComboQuality.Items.Clear;
    ComboQuality.Items.Add('70 · 较小');
    ComboQuality.Items.Add('82 · 均衡');
    ComboQuality.Items.Add('92 · 高质量');
    ComboQuality.ItemIndex := 2;
  finally
    ComboQuality.Items.EndUpdate;
  end;
  MemoResult.Lines.Clear;
  LabelTargetHint.WordWrap := True;
end;

procedure TFormatConvertForm.FormShow(Sender: TObject);
begin
  FDark := DarkTheme;
  FUpdating := True;
  try
    ComboTarget.Items.Clear;
  finally
    FUpdating := False;
  end;
  UpdateDirectionUI;
  if not FListLoaded then
  begin
    FListLoaded := True;
    LoadInitialList;
  end;
  ApplyTheme;
  LayoutResponsive;
  { LCL can reset the Windows listbox item height to the default (20px)
    while the checkbox rows are painted at 30px, which makes click hit-testing
    drift from the visible rows. Re-apply the row height after the window
    handle exists so mouse clicks and keyboard selection match the visuals. }
  CheckListSources.ItemHeight := 30;
  UpdateSummary;
  if CheckListSources.Items.Count > 0 then
    CheckListSources.SetFocus;
end;

procedure TFormatConvertForm.FormResize(Sender: TObject);
begin
  LayoutResponsive;
end;

procedure TFormatConvertForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := not FBusy;
end;

procedure TFormatConvertForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (not FBusy) then
  begin
    Key := 0;
    Close;
  end;
end;

procedure TFormatConvertForm.FormDestroy(Sender: TObject);
begin
  FPaths.Free;
end;

procedure TFormatConvertForm.DirectionChange(Sender: TObject);
begin
  if FBusy then Exit;
  UpdateDirectionUI;
  { LCL/Windows theme can repaint the focused radio label with a dark
    system color; re-apply theme colors after the checked state changes. }
  ApplyTheme;
end;

procedure TFormatConvertForm.SettingsChange(Sender: TObject);
begin
  if FUpdating then Exit;
  UpdateSummary;
end;

procedure TFormatConvertForm.OutDirChange(Sender: TObject);
begin
  if FUpdating then Exit;
  UpdateSummary;
end;

procedure TFormatConvertForm.SourcesChanged(Sender: TObject);
begin
  if FUpdating then Exit;
  UpdateCheckedCount;
  UpdateSummary;
end;

procedure TFormatConvertForm.SourcesKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  SourcesChanged(Sender);
end;

procedure TFormatConvertForm.BtnAddFilesClick(Sender: TObject);
var
  Dlg: TOpenDialog;
  I, Before, Added: Integer;
  Path: string;
begin
  if FBusy then Exit;
  Dlg := TOpenDialog.Create(Self);
  try
    Dlg.Title := '添加要转换的图片文件（可多选）';
    if (RootPath <> '') and DirectoryExists(RootPath) then Dlg.InitialDir := RootPath;
    Dlg.Filter := '栅格图片 (*.ico;*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.tga;*.tif;*.tiff)|*.ico;*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.tga;*.tif;*.tiff|所有文件 (*.*)|*.*';
    Dlg.Options := [ofAllowMultiSelect, ofFileMustExist, ofPathMustExist];
    if not Dlg.Execute then Exit;
    Before := CheckListSources.Items.Count;
    for I := 0 to Dlg.Files.Count - 1 do
    begin
      Path := Dlg.Files[I];
      if not RasterImagePath(Path) then
      begin
        LabelStatus.Caption := '已跳过非栅格图片文件：' + ExtractFileName(Path);
        Continue;
      end;
      AddPath(Path, True);
    end;
    Added := CheckListSources.Items.Count - Before;
    if Added > 0 then
      LabelStatus.Caption := Format('已添加 %d 个文件，当前共 %d 项。', [Added, CheckListSources.Items.Count])
    else if Dlg.Files.Count > 0 then
      LabelStatus.Caption := '所选文件已在列表中，或不是可转换的栅格图片。';
    UpdateSummary;
  finally
    Dlg.Free;
  end;
end;

procedure TFormatConvertForm.BtnAddFolderClick(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
  Added: Integer;
begin
  if FBusy then Exit;
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择要批量加入的图片目录';
    if Trim(EditOutDir.Text) <> '' then Dlg.InitialDir := Trim(EditOutDir.Text);
    if not Dlg.Execute then Exit;
    Added := AddFolderPaths(Dlg.FileName);
    if Added > 0 then
      LabelStatus.Caption := Format('已从目录添加 %d 个栅格图片。', [Added])
    else
      LabelStatus.Caption := '该目录下没有新的栅格图片可添加。';
    UpdateSummary;
  finally
    Dlg.Free;
  end;
end;

procedure TFormatConvertForm.BtnSelectAllClick(Sender: TObject);
var
  I: Integer;
begin
  if FBusy then Exit;
  FUpdating := True;
  try
    for I := 0 to CheckListSources.Items.Count - 1 do
      CheckListSources.Checked[I] := True;
  finally
    FUpdating := False;
  end;
  CheckListSources.Invalidate;
  UpdateSummary;
  LabelStatus.Caption := Format('已全选 %d 项。', [CheckListSources.Items.Count]);
end;

procedure TFormatConvertForm.BtnSelectNoneClick(Sender: TObject);
var
  I: Integer;
begin
  if FBusy then Exit;
  FUpdating := True;
  try
    for I := 0 to CheckListSources.Items.Count - 1 do
      CheckListSources.Checked[I] := False;
  finally
    FUpdating := False;
  end;
  CheckListSources.Invalidate;
  UpdateSummary;
  LabelStatus.Caption := '已取消全部勾选。';
end;

procedure TFormatConvertForm.BtnBrowseClick(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
begin
  if FBusy then Exit;
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择输出目录';
    if DirectoryExists(Trim(EditOutDir.Text)) then
      Dlg.InitialDir := Trim(EditOutDir.Text)
    else if (RootPath <> '') and DirectoryExists(RootPath) then
      Dlg.InitialDir := RootPath;
    if not Dlg.Execute then Exit;
    EditOutDir.Text := Dlg.FileName;
    UpdateSummary;
    LabelStatus.Caption := '输出目录已更改为：' + Dlg.FileName;
  finally
    Dlg.Free;
  end;
end;

procedure TFormatConvertForm.BtnConvertClick(Sender: TObject);
var
  Paths: TStringList;
  I, OkCount, FailCount: Integer;
  OutDir, Ext, FormatName, Src, Dst, Base, Err: string;
begin
  if FBusy then Exit;
  Paths := TStringList.Create;
  try
    for I := 0 to CheckListSources.Items.Count - 1 do
      if CheckListSources.Checked[I] then
        Paths.Add(FPaths[I]);
    if Paths.Count = 0 then
    begin
      LabelStatus.Caption := '请至少勾选一个源文件后再开始转换。';
      CheckListSources.SetFocus;
      Exit;
    end;
    OutDir := Trim(EditOutDir.Text);
    if OutDir = '' then
    begin
      LabelStatus.Caption := '请先填写或浏览选择输出目录。';
      EditOutDir.SetFocus;
      Exit;
    end;
    if not ForceDirectories(OutDir) then
    begin
      LabelStatus.Caption := '无法创建输出目录：' + OutDir;
      Exit;
    end;
    OutDir := ExpandFileName(OutDir);
    Ext := TargetExt;
    FormatName := UpperCase(StringReplace(Ext, '.', '', []));
    OkCount := 0;
    FailCount := 0;
    DidConvert := False;
    LastOutputPath := '';
    LastSummary := '';
    MemoResult.Lines.Clear;
    MemoResult.Lines.Add(Format('开始转换：%d 个文件 → %s（%s）', [Paths.Count, FormatName,
      IfThen(RadioImport.Checked, '转入工作台', '转出副本')]));
    MemoResult.Lines.Add('输出目录：' + OutDir);
    ProgressBar.Max := Paths.Count;
    ProgressBar.Position := 0;
    SetBusy(True);
    try
      for I := 0 to Paths.Count - 1 do
      begin
        Src := Paths[I];
        LabelStatus.Caption := Format('正在转换 %d/%d：%s', [I + 1, Paths.Count, ExtractFileName(Src)]);
        Application.ProcessMessages;
        Base := ChangeFileExt(ExtractFileName(Src), '');
        Dst := UniqueTargetPath(Src, OutDir, Base, Ext);
        if ConvertOne(Src, Dst, Ext, SelectedQuality, Err) then
        begin
          Inc(OkCount);
          if LastOutputPath = '' then LastOutputPath := Dst;
          MemoResult.Lines.Add('✓ ' + ExtractFileName(Src) + ' → ' + ExtractFileName(Dst));
        end
        else
        begin
          Inc(FailCount);
          MemoResult.Lines.Add('✗ ' + ExtractFileName(Src) + '：' + IfThen(Err = '', '转换失败', Err));
        end;
        ProgressBar.Position := I + 1;
        Application.ProcessMessages;
      end;
    finally
      DidConvert := OkCount > 0;
      LastSummary := Format('转换完成：成功 %d，失败 %d，输出目录 %s', [OkCount, FailCount, OutDir]);
      MemoResult.Lines.Add(LastSummary);
      SetBusy(False);
      UpdateSummary;
      LabelStatus.Caption := LastSummary;
    end;
  finally
    Paths.Free;
  end;
end;

procedure TFormatConvertForm.BtnCloseClick(Sender: TObject);
begin
  if FBusy then Exit;
  Close;
end;

end.
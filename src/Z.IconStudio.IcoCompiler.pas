unit Z.IconStudio.IcoCompiler;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, Math, StrUtils,
  Z.IconStudio.Imaging, Z.IconStudio.UiRender;

type
  TIcoCompilerForm = class(TForm)
    PanelPreview: TPanel;
    LabelPreview: TLabel;
    PaintBoxPreview: TPaintBox;
    LabelSource: TLabel;
    LabelSummary: TLabel;
    PanelOptions: TPanel;
    LabelTitle: TLabel;
    LabelSub: TLabel;
    LabelSizes: TLabel;
    CB16: TCheckBox;
    CB24: TCheckBox;
    CB32: TCheckBox;
    CB48: TCheckBox;
    CB64: TCheckBox;
    CB128: TCheckBox;
    CB256: TCheckBox;
    LabelFit: TLabel;
    ComboFit: TComboBox;
    BtnCompile: TButton;
    BtnClose: TButton;
    LabelResult: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure PaintBoxPreviewPaint(Sender: TObject);
    procedure SizeChange(Sender: TObject);
    procedure BtnCompileClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FSourcePath: string;
    FSourceTitle: string;
    FHasImage: Boolean;
    FImage: TRgbaImage;
    FLoaded: Boolean;
    FErr: string;
    FDark: Boolean;
    FBmp: TBitmap;
    function SizesText: string;
    procedure UpdateSummary;
    procedure ApplyTheme;
    procedure LayoutResponsive;
  public
    property SourceImage: TRgbaImage read FImage write FImage;
    property HasSourceImage: Boolean read FHasImage write FHasImage;
    property SourcePath: string read FSourcePath write FSourcePath;
    property SourceTitle: string read FSourceTitle write FSourceTitle;
    property DarkTheme: Boolean read FDark write FDark;
  end;

implementation

{$R *.lfm}

procedure TIcoCompilerForm.FormCreate(Sender: TObject);
begin
  KeyPreview := True;
  FBmp := TBitmap.Create;
  ComboFit.Items.Clear;
  ComboFit.Items.Add('适应（fit）：完整保留图像，透明留白补齐正方形');
  ComboFit.Items.Add('拉伸（stretch）：直接拉伸铺满正方形');
  ComboFit.Items.Add('裁剪（crop）：居中裁剪正方形后缩放');
  ComboFit.ItemIndex := 0;
  FLoaded := False;
end;

procedure TIcoCompilerForm.ApplyTheme;
begin
  if FDark then
  begin
    Color := $1E1F24;
    PanelPreview.Color := $25272E;
    PanelOptions.Color := $25272E;
    LabelPreview.Font.Color := $F2F4F8;
    LabelTitle.Font.Color := $F2F4F8;
    LabelSub.Font.Color := $8F95A3;
    LabelSizes.Font.Color := $F2F4F8;
    LabelFit.Font.Color := $F2F4F8;
    LabelSource.Font.Color := $C8CCD6;
    LabelSummary.Font.Color := $C8CCD6;
    LabelResult.Font.Color := $C8CCD6;
  end;
end;

procedure TIcoCompilerForm.LayoutResponsive;
var
  LeftW, ContentW, X, PreviewH, ResultH: Integer;
begin
  if (PanelPreview = nil) or (PanelOptions = nil) or (PaintBoxPreview = nil) then Exit;
  LeftW := ClientWidth * 42 div 100;
  if LeftW < 320 then LeftW := 320;
  if LeftW > 420 then LeftW := 420;
  PanelPreview.Width := LeftW;

  LabelPreview.Left := 16;
  LabelPreview.Width := Max(120, LeftW - 32);
  PaintBoxPreview.Left := 16;
  PaintBoxPreview.Top := 44;
  PaintBoxPreview.Width := Max(120, LeftW - 32);
  LabelSource.Left := 16;
  LabelSource.Width := Max(120, LeftW - 32);
  LabelSummary.Left := 16;
  LabelSummary.Width := Max(120, LeftW - 32);
  LabelSummary.Top := Max(150, ClientHeight - 16 - 60);
  LabelSource.Top := Max(100, LabelSummary.Top - 8 - 44);
  PreviewH := LabelSource.Top - 8 - PaintBoxPreview.Top;
  if PreviewH < 100 then PreviewH := 100;
  PaintBoxPreview.Height := PreviewH;

  X := 20;
  ContentW := Max(280, PanelOptions.ClientWidth - 40);
  LabelTitle.Left := X;
  LabelTitle.Width := ContentW;
  LabelSub.Left := X;
  LabelSub.Width := ContentW;
  LabelSizes.Left := X;
  LabelSizes.Width := ContentW;
  LabelFit.Left := X;
  LabelFit.Width := ContentW;
  ComboFit.Left := X;
  ComboFit.Width := ContentW;
  BtnCompile.Left := X;
  BtnCompile.Width := ContentW;
  BtnClose.Left := X;
  BtnClose.Width := ContentW;
  LabelResult.Left := X;
  LabelResult.Width := ContentW;
  ResultH := ClientHeight - LabelResult.Top - 14;
  if ResultH < 48 then ResultH := 48;
  LabelResult.Height := ResultH;
  PaintBoxPreview.Invalidate;
end;

procedure TIcoCompilerForm.FormResize(Sender: TObject);
begin
  LayoutResponsive;
end;

procedure TIcoCompilerForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = 27 then Close;
end;

procedure TIcoCompilerForm.FormShow(Sender: TObject);
begin
  ApplyTheme;
  LayoutResponsive;
  FLoaded := False;
  if FHasImage then
  begin
    FLoaded := True;
    if FSourceTitle = '' then FSourceTitle := '编辑器当前图像';
  end
  else if FSourcePath <> '' then
  begin
    if LoadImageFile(FSourcePath, FImage, FErr) then
    begin
      FLoaded := True;
      if FSourceTitle = '' then FSourceTitle := ExtractFileName(FSourcePath);
    end
    else
      LabelResult.Caption := '无法读取源图：' + FErr;
  end;
  LabelSource.Caption := '源：' + FSourceTitle;
  if FLoaded then
    LabelResult.Caption := Format('源图 %d × %d px，可直接编译。', [FImage.Width, FImage.Height]);
  UpdateSummary;
  LayoutResponsive;
  PaintBoxPreview.Invalidate;
end;

procedure TIcoCompilerForm.SizeChange(Sender: TObject);
begin
  UpdateSummary;
end;

function TIcoCompilerForm.SizesText: string;
begin
  Result := '';
  if CB16.Checked then Result := Result + '16,';
  if CB24.Checked then Result := Result + '24,';
  if CB32.Checked then Result := Result + '32,';
  if CB48.Checked then Result := Result + '48,';
  if CB64.Checked then Result := Result + '64,';
  if CB128.Checked then Result := Result + '128,';
  if CB256.Checked then Result := Result + '256,';
  if Result <> '' then SetLength(Result, Length(Result) - 1);
end;

procedure TIcoCompilerForm.UpdateSummary;
var
  S: string;
begin
  S := SizesText;
  if S = '' then
    LabelSummary.Caption := '将生成：未选择任何尺寸（至少勾选一个）'
  else
    LabelSummary.Caption := '将生成图层：' + StringReplace(S, ',', ' / ', [rfReplaceAll]) + ' px';
  BtnCompile.Enabled := FLoaded and (S <> '');
end;

procedure TIcoCompilerForm.PaintBoxPreviewPaint(Sender: TObject);
var
  Sc: Double;
  DW, DH, OX, OY: Integer;
  Bg: TColor;
  Bmp: TBitmap;
begin
  with PaintBoxPreview do
  begin
    if FDark then Bg := $2A2C33 else Bg := $FFFFFF;
    Canvas.Brush.Color := Bg;
    Canvas.FillRect(ClientRect);
    if not FLoaded then Exit;
    Sc := Min((ClientWidth - 20) / FImage.Width, (ClientHeight - 20) / FImage.Height);
    if Sc > 4 then Sc := 4;
    if Sc < 0.05 then Sc := 0.05;
    DW := Max(1, Round(FImage.Width * Sc));
    DH := Max(1, Round(FImage.Height * Sc));
    OX := (ClientWidth - DW) div 2;
    OY := (ClientHeight - DH) div 2;
    Bmp := RgbaToBitmap(FImage, DW, DH, Bg);
    try
      Canvas.Draw(OX, OY, Bmp);
    finally
      Bmp.Free;
    end;
    Canvas.Pen.Color := $9CA3AF;
    Canvas.Brush.Style := bsClear;
    Canvas.Rectangle(OX - 1, OY - 1, OX + DW + 1, OY + DH + 1);
    Canvas.Brush.Style := bsSolid;
  end;
end;

procedure TIcoCompilerForm.BtnCompileClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Fit: string;
  S: string;
  Err: string;
begin
  if not FLoaded then Exit;
  S := SizesText;
  if S = '' then
  begin
    LabelResult.Caption := '请至少勾选一个尺寸。';
    Exit;
  end;
  Dlg := TSaveDialog.Create(Self);
  try
    Dlg.Title := '保存编译后的 ICO';
    if FSourcePath <> '' then
    begin
      Dlg.InitialDir := ExtractFileDir(FSourcePath);
      Dlg.FileName := ChangeFileExt(ExtractFileName(FSourcePath), '') + '.ico';
    end
    else
      Dlg.FileName := 'ziconstudio.ico';
    Dlg.Filter := 'Windows 图标 (*.ico)|*.ico';
    Dlg.DefaultExt := 'ico';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt];
    if not Dlg.Execute then Exit;
    case ComboFit.ItemIndex of
      1: Fit := 'stretch';
      2: Fit := 'crop';
    else
      Fit := 'fit';
    end;
    Err := '';
    if CompileIcoFromImage(FImage, Dlg.FileName, S, Fit, Err) then
    begin
      LabelResult.Caption := Format('编译成功：%s（%d 个尺寸）。', [ExtractFileName(Dlg.FileName), Length(SplitString(S, ','))]);
      ModalResult := mrOk;
    end
    else
      LabelResult.Caption := '编译失败：' + Err;
  finally
    Dlg.Free;
  end;
end;

procedure TIcoCompilerForm.BtnCloseClick(Sender: TObject);
begin
  Close;
end;

end.


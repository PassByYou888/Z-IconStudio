unit Z.IconStudio.ImageEditor;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, LCLType,
  Math, Z.IconStudio.Imaging, Z.IconStudio.UiRender;

type
  TImageEditorForm = class(TForm)
    PanelTop: TPanel;
    BtnRotateL: TButton;
    BtnRotateR: TButton;
    BtnFlipH: TButton;
    BtnFlipV: TButton;
    BtnGray: TButton;
    BtnUndo: TButton;
    BtnReset: TButton;
    BtnFit: TButton;
    BtnActual: TButton;
    PanelBottom: TPanel;
    BtnSaveAs: TButton;
    BtnCompileIco: TButton;
    BtnClose: TButton;
    LabelHint: TLabel;
    PanelRight: TPanel;
    LabelName: TLabel;
    LabelSize: TLabel;
    LabelInfo: TLabel;
    LabelResize: TLabel;
    LabelW: TLabel;
    EditWidth: TEdit;
    LabelH: TLabel;
    EditHeight: TEdit;
    BtnResize: TButton;
    LabelCrop: TLabel;
    LabelX: TLabel;
    EditCropX: TEdit;
    LabelY: TLabel;
    EditCropY: TEdit;
    EditCropW: TEdit;
    EditCropH: TEdit;
    BtnCrop: TButton;
    LabelAdj: TLabel;
    LabelBright: TLabel;
    EditBright: TEdit;
    LabelContrast: TLabel;
    EditContrast: TEdit;
    BtnAdjust: TButton;
    LabelTip: TLabel;
    PanelCanvas: TPanel;
    PaintBoxCanvas: TPaintBox;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BtnRotateLClick(Sender: TObject);
    procedure BtnRotateRClick(Sender: TObject);
    procedure BtnFlipHClick(Sender: TObject);
    procedure BtnFlipVClick(Sender: TObject);
    procedure BtnGrayClick(Sender: TObject);
    procedure BtnUndoClick(Sender: TObject);
    procedure BtnResetClick(Sender: TObject);
    procedure BtnFitClick(Sender: TObject);
    procedure BtnActualClick(Sender: TObject);
    procedure BtnSaveAsClick(Sender: TObject);
    procedure BtnCompileIcoClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure BtnResizeClick(Sender: TObject);
    procedure BtnCropClick(Sender: TObject);
    procedure BtnAdjustClick(Sender: TObject);
    procedure PaintBoxCanvasPaint(Sender: TObject);
  private
    FPath: string;
    FErr: string;
    FImg: TRgbaImage;
    FOrig: TRgbaImage;
    FLoaded: Boolean;
    FUndo: array of TRgbaImage;
    FUndoCount: Integer;
    FZoomFit: Boolean;
    FScale: Double;
    FDark: Boolean;
    FBmp: TBitmap;
    FHintText: string;
    procedure LoadFromPath;
    procedure PushUndo;
    procedure SyncEdits;
    procedure RefreshView;
    procedure ApplyTheme;
    procedure SetHint(const S: string);
    procedure LayoutResponsive;
    procedure RefreshHeaderText;
  public
    property SourcePath: string read FPath write FPath;
    property DarkTheme: Boolean read FDark write FDark;
  end;

implementation

{$R *.lfm}

uses Z.IconStudio.IcoCompiler;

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

procedure TImageEditorForm.FormCreate(Sender: TObject);
begin
  KeyPreview := True;
  SetLength(FUndo, 8);
  FBmp := TBitmap.Create;
  FUndoCount := 0;
  FZoomFit := True;
  FScale := 1.0;
  FHintText := '';
  EditBright.Text := '0';
  EditContrast.Text := '0';
  LabelTip.Caption := '常用工作流：' + sLineBreak +
    '1. 缩放 / 裁剪到目标尺寸；' + sLineBreak +
    '2. 旋转、翻转修正方向；' + sLineBreak +
    '3. 调整亮度 / 对比度或转灰度；' + sLineBreak +
    '4. 另存为 PNG/JPG/BMP/TGA/TIFF，或直接编译为多尺寸 ICO。' + sLineBreak + sLineBreak +
    '支持 PNG、JPG、BMP、GIF、TGA、TIFF、ICO 的读取。';
end;

procedure TImageEditorForm.ApplyTheme;
begin
  if FDark then
  begin
    Color := $1E1F24;
    PanelTop.Color := $2A2C33;
    PanelBottom.Color := $2A2C33;
    PanelRight.Color := $25272E;
    PanelCanvas.Color := $16171B;
    LabelName.Font.Color := $F2F4F8;
    LabelSize.Font.Color := $C8CCD6;
    LabelInfo.Font.Color := $8F95A3;
    LabelResize.Font.Color := $F2F4F8;
    LabelCrop.Font.Color := $F2F4F8;
    LabelAdj.Font.Color := $F2F4F8;
    LabelHint.Font.Color := $8F95A3;
    LabelTip.Font.Color := $8F95A3;
  end
  else
  begin
    Color := $F5F6FA;
    PanelTop.Color := $FFFFFF;
    PanelBottom.Color := $FFFFFF;
    PanelRight.Color := $FFFFFF;
    PanelCanvas.Color := $ECEEF3;
    LabelName.Font.Color := $1F2937;
    LabelSize.Font.Color := $374151;
    LabelInfo.Font.Color := $6B7280;
    LabelResize.Font.Color := $1F2937;
    LabelCrop.Font.Color := $1F2937;
    LabelAdj.Font.Color := $1F2937;
    LabelHint.Font.Color := $6B7280;
    LabelTip.Font.Color := $6B7280;
  end;
end;

procedure TImageEditorForm.SetHint(const S: string);
begin
  FHintText := S;
  LabelHint.Caption := ClipTextToWidth(LabelHint.Canvas, FHintText, LabelHint.Width);
  LabelHint.Repaint;
end;

procedure TImageEditorForm.RefreshHeaderText;
var
  FN: string;
begin
  if FPath <> '' then
  begin
    FN := ExtractFileName(FPath);
    LabelName.Caption := ClipTextToWidth(LabelName.Canvas, FN, LabelName.Width);
    LabelInfo.Caption := ClipTextToWidth(LabelInfo.Canvas, '源文件：' + FN, LabelInfo.Width);
  end
  else
  begin
    LabelName.Caption := ClipTextToWidth(LabelName.Canvas, LabelName.Caption, LabelName.Width);
    LabelInfo.Caption := ClipTextToWidth(LabelInfo.Canvas, LabelInfo.Caption, LabelInfo.Width);
  end;
end;

procedure TImageEditorForm.LayoutResponsive;
var
  Btns: array[0..8] of TButton;
  I, X, Row, MaxRight, RightW, TipH: Integer;
begin
  if (PanelTop = nil) or (PanelBottom = nil) or (PanelRight = nil) or
     (LabelHint = nil) or (LabelName = nil) then Exit;
  Btns[0] := BtnRotateL; Btns[1] := BtnRotateR; Btns[2] := BtnFlipH;
  Btns[3] := BtnFlipV; Btns[4] := BtnGray; Btns[5] := BtnUndo;
  Btns[6] := BtnReset; Btns[7] := BtnFit; Btns[8] := BtnActual;
  MaxRight := ClientWidth - 12;
  X := 12;
  Row := 0;
  for I := 0 to High(Btns) do
  begin
    if (X > 12) and (X + Btns[I].Width > MaxRight) then
    begin
      Inc(Row);
      X := 12;
    end;
    Btns[I].Left := X;
    Btns[I].Top := 10 + Row * 44;
    X := X + Btns[I].Width + 8;
  end;
  if Row > 0 then
    PanelTop.Height := 10 + (Row + 1) * 44 + 4
  else
    PanelTop.Height := 64;

  LabelHint.Left := 448;
  LabelHint.Width := Max(100, ClientWidth - LabelHint.Left - 12);
  LabelHint.Caption := ClipTextToWidth(LabelHint.Canvas, FHintText, LabelHint.Width);

  RightW := PanelRight.ClientWidth;
  LabelName.Width := Max(80, RightW - 28);
  LabelSize.Width := Max(80, RightW - 28);
  LabelInfo.Width := Max(80, RightW - 28);
  LabelResize.Width := Max(80, RightW - 28);
  BtnResize.Width := Max(100, RightW - 28);
  LabelCrop.Width := Max(80, RightW - 28);
  BtnCrop.Width := Max(100, RightW - 28);
  LabelAdj.Width := Max(80, RightW - 28);
  BtnAdjust.Width := Max(100, RightW - 28);
  LabelTip.Width := Max(80, RightW - 28);
  LabelTip.Left := 14;
  LabelTip.Top := 456;
  TipH := PanelRight.ClientHeight - LabelTip.Top - 10;
  if TipH < 28 then
  begin
    LabelTip.Visible := False;
  end
  else
  begin
    LabelTip.Visible := True;
    LabelTip.Height := TipH;
    if TipH < 100 then
      LabelTip.Caption := '工作流：裁剪 → 旋转 → 调色 → 另存 / ICO' + LineEnding +
        '支持常见位图与 ICO 读写。'
    else
      LabelTip.Caption := '常用工作流：' + sLineBreak +
        '1. 缩放 / 裁剪到目标尺寸；' + sLineBreak +
        '2. 旋转、翻转修正方向；' + sLineBreak +
        '3. 调整亮度 / 对比度或转灰度；' + sLineBreak +
        '4. 另存为 PNG/JPG/BMP/TGA/TIFF，或直接编译为多尺寸 ICO。' + sLineBreak + sLineBreak +
        '支持 PNG、JPG、BMP、GIF、TGA、TIFF、ICO 的读取。';
  end;
  RefreshHeaderText;
  SetHint(FHintText);
end;

procedure TImageEditorForm.FormResize(Sender: TObject);
begin
  LayoutResponsive;
end;

procedure TImageEditorForm.LoadFromPath;
begin
  FLoaded := False;
  if FPath = '' then Exit;
  if not LoadImageFile(FPath, FImg, FErr) then
  begin
    SetHint('无法读取图像：' + FErr);
    Exit;
  end;
  FOrig := CloneRgbaImage(FImg);
  FUndoCount := 0;
  FLoaded := True;
  LabelName.Caption := ExtractFileName(FPath);
  LabelInfo.Caption := '源文件：' + ExtractFileName(FPath);
  SetHint('已载入 ' + ExtractFileName(FPath) + '；所有修改在内存中，另存后才写盘。');
end;

procedure TImageEditorForm.SyncEdits;
begin
  if not FLoaded then Exit;
  LabelSize.Caption := Format('当前尺寸：%d × %d px', [FImg.Width, FImg.Height]);
  EditWidth.Text := IntToStr(FImg.Width);
  EditHeight.Text := IntToStr(FImg.Height);
  EditCropX.Text := '0';
  EditCropY.Text := '0';
  EditCropW.Text := IntToStr(FImg.Width);
  EditCropH.Text := IntToStr(FImg.Height);
end;

procedure TImageEditorForm.RefreshView;
begin
  SyncEdits;
  PaintBoxCanvas.Repaint;
end;

procedure TImageEditorForm.PushUndo;
var
  I: Integer;
begin
  if FUndoCount >= 8 then
  begin
    for I := 0 to 6 do FUndo[I] := FUndo[I + 1];
    FUndoCount := 7;
  end;
  FUndo[FUndoCount] := CloneRgbaImage(FImg);
  Inc(FUndoCount);
  BtnUndo.Enabled := True;
end;

procedure TImageEditorForm.FormShow(Sender: TObject);
begin
  ApplyTheme;
  LayoutResponsive;
  BtnUndo.Enabled := False;
  if FPath <> '' then
  begin
    LoadFromPath;
    FOrig := CloneRgbaImage(FImg);
  end;
  RefreshView;
  LayoutResponsive;
end;

procedure TImageEditorForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) then Close;
  if (Key = 90) and (ssCtrl in Shift) then BtnUndoClick(nil);
end;

procedure TImageEditorForm.PaintBoxCanvasPaint(Sender: TObject);
var
  CW, CH, DW, DH, OX, OY: Integer;
  Sc: Double;
  Bg: TColor;
  Bmp: TBitmap;
begin
  with PaintBoxCanvas do
  begin
    Canvas.Brush.Color := PanelCanvas.Color;
    Canvas.FillRect(ClientRect);
    if not FLoaded then
    begin
      Canvas.Font.Color := $6B7280;
      Canvas.TextOut(24, 24, '未载入图像');
      Exit;
    end;
    CW := ClientWidth;
    CH := ClientHeight;
    if FZoomFit then
    begin
      Sc := Min((CW - 32) / FImg.Width, (CH - 32) / FImg.Height);
      if Sc < 0.05 then Sc := 0.05;
      if Sc > 6 then Sc := 6;
    end
    else
      Sc := FScale;
    DW := Max(1, Round(FImg.Width * Sc));
    DH := Max(1, Round(FImg.Height * Sc));
    OX := (CW - DW) div 2;
    OY := (CH - DH) div 2;
    if FDark then Bg := $2A2C33 else Bg := $FFFFFF;
    Bmp := RgbaToBitmap(FImg, DW, DH, Bg);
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

procedure TImageEditorForm.BtnRotateLClick(Sender: TObject);
begin
  if not FLoaded then Exit;
  PushUndo;
  FImg := RotateImage90(FImg, False);
  RefreshView;
  SetHint('已逆时针旋转 90°。');
end;

procedure TImageEditorForm.BtnRotateRClick(Sender: TObject);
begin
  if not FLoaded then Exit;
  PushUndo;
  FImg := RotateImage90(FImg, True);
  RefreshView;
  SetHint('已顺时针旋转 90°。');
end;

procedure TImageEditorForm.BtnFlipHClick(Sender: TObject);
begin
  if not FLoaded then Exit;
  PushUndo;
  FImg := FlipImage(FImg, True);
  RefreshView;
  SetHint('已水平翻转。');
end;

procedure TImageEditorForm.BtnFlipVClick(Sender: TObject);
begin
  if not FLoaded then Exit;
  PushUndo;
  FImg := FlipImage(FImg, False);
  RefreshView;
  SetHint('已垂直翻转。');
end;

procedure TImageEditorForm.BtnGrayClick(Sender: TObject);
begin
  if not FLoaded then Exit;
  PushUndo;
  FImg := AdjustImage(FImg, 0, 0, True);
  RefreshView;
  SetHint('已转换为灰度。');
end;

procedure TImageEditorForm.BtnUndoClick(Sender: TObject);
begin
  if (not FLoaded) or (FUndoCount <= 0) then Exit;
  Dec(FUndoCount);
  FImg := CloneRgbaImage(FUndo[FUndoCount]);
  BtnUndo.Enabled := FUndoCount > 0;
  RefreshView;
  SetHint('已撤销上一步操作。');
end;

procedure TImageEditorForm.BtnResetClick(Sender: TObject);
begin
  if not FLoaded then Exit;
  PushUndo;
  FImg := CloneRgbaImage(FOrig);
  EditBright.Text := '0';
  EditContrast.Text := '0';
  RefreshView;
  SetHint('已恢复到打开时的原始图像。');
end;

procedure TImageEditorForm.BtnFitClick(Sender: TObject);
begin
  FZoomFit := True;
  PaintBoxCanvas.Repaint;
  SetHint('预览已切换为适应窗口。');
end;

procedure TImageEditorForm.BtnActualClick(Sender: TObject);
begin
  FZoomFit := False;
  FScale := 1.0;
  PaintBoxCanvas.Repaint;
  SetHint('预览已切换为 1:1 原始像素。');
end;

procedure TImageEditorForm.BtnResizeClick(Sender: TObject);
var
  W, H: Integer;
begin
  if not FLoaded then Exit;
  W := StrToIntDef(Trim(EditWidth.Text), 0);
  H := StrToIntDef(Trim(EditHeight.Text), 0);
  if (W < 1) or (H < 1) or (W > 4096) or (H > 4096) then
  begin
    SetHint('缩放失败：宽高需在 1–4096 像素之间。');
    Exit;
  end;
  PushUndo;
  FImg := ResizeImage(FImg, W, H, 'bilinear');
  RefreshView;
  SetHint(Format('已缩放到 %d × %d px。', [W, H]));
end;

procedure TImageEditorForm.BtnCropClick(Sender: TObject);
var
  X, Y, W, H: Integer;
begin
  if not FLoaded then Exit;
  X := StrToIntDef(Trim(EditCropX.Text), 0);
  Y := StrToIntDef(Trim(EditCropY.Text), 0);
  W := StrToIntDef(Trim(EditCropW.Text), 0);
  H := StrToIntDef(Trim(EditCropH.Text), 0);
  if (W < 1) or (H < 1) or (X < 0) or (Y < 0) or (X + W > FImg.Width) or (Y + H > FImg.Height) then
  begin
    SetHint(Format('裁剪失败：区域需在当前图像 %d × %d 范围内。', [FImg.Width, FImg.Height]));
    Exit;
  end;
  PushUndo;
  FImg := CropImage(FImg, X, Y, W, H);
  RefreshView;
  SetHint(Format('已裁剪为 %d × %d px。', [W, H]));
end;

procedure TImageEditorForm.BtnAdjustClick(Sender: TObject);
var
  B, C: Integer;
begin
  if not FLoaded then Exit;
  B := StrToIntDef(Trim(EditBright.Text), 0);
  C := StrToIntDef(Trim(EditContrast.Text), 0);
  if B < -100 then B := -100;
  if B > 100 then B := 100;
  if C < -100 then C := -100;
  if C > 100 then C := 100;
  EditBright.Text := IntToStr(B);
  EditContrast.Text := IntToStr(C);
  PushUndo;
  FImg := AdjustImage(FImg, B, C, False);
  RefreshView;
  SetHint(Format('已应用亮度 %d / 对比度 %d。', [B, C]));
end;

procedure TImageEditorForm.BtnSaveAsClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Ext, Err: string;
  OK: Boolean;
begin
  if not FLoaded then Exit;
  Dlg := TSaveDialog.Create(Self);
  try
    Dlg.Title := '另存图像';
    Dlg.InitialDir := ExtractFileDir(FPath);
    Dlg.FileName := ChangeFileExt(ExtractFileName(FPath), '') + '_edited.png';
    Dlg.Filter := 'PNG 图像 (*.png)|*.png|JPEG 图像 (*.jpg;*.jpeg)|*.jpg;*.jpeg|BMP 图像 (*.bmp)|*.bmp|TGA 图像 (*.tga)|*.tga|TIFF 图像 (*.tif;*.tiff)|*.tif;*.tiff|ICO 图标 (*.ico)|*.ico';
    Dlg.FilterIndex := 1;
    Dlg.DefaultExt := 'png';
    Dlg.Options := Dlg.Options + [ofOverwritePrompt];
    if not Dlg.Execute then Exit;
    Ext := LowerCase(ExtractFileExt(Dlg.FileName));
    Err := '';
    if Ext = '.ico' then
    begin
      if CompileIcoFromImage(FImg, Dlg.FileName, '256,128,64,48,32,24,16', 'fit', Err) then
      begin
        FPath := Dlg.FileName;
        SetHint('已编译并保存 ICO：' + Dlg.FileName);
      end
      else
        SetHint('ICO 保存失败：' + Err);
      Exit;
    end;
    OK := SaveImageFile(Dlg.FileName, FImg, 92, Err);
    if OK then
    begin
      FPath := Dlg.FileName;
      LabelName.Caption := ExtractFileName(FPath);
      LabelInfo.Caption := '最近保存：' + FPath;
      SetHint('已保存：' + Dlg.FileName);
    end
    else
      SetHint('保存失败：' + Err);
  finally
    Dlg.Free;
  end;
end;

procedure TImageEditorForm.BtnCompileIcoClick(Sender: TObject);
var
  Dlg: TIcoCompilerForm;
begin
  if not FLoaded then Exit;
  Dlg := TIcoCompilerForm.Create(Self);
  try
    Dlg.SourceImage := CloneRgbaImage(FImg);
    Dlg.HasSourceImage := True;
    Dlg.SourceTitle := ExtractFileName(FPath) + '（编辑器当前结果）';
    Dlg.DarkTheme := FDark;
    if Dlg.ShowModal = mrOk then
      SetHint('ICO 编译完成，已写入你选择的路径。');
  finally
    Dlg.Free;
  end;
end;

procedure TImageEditorForm.BtnCloseClick(Sender: TObject);
begin
  Close;
end;

end.



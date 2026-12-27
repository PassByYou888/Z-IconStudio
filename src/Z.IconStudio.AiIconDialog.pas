{ Z-IconStudio AI icon generation dialog.

  Collects an icon subject, style, diffusion model and chroma-key options, then
  calls the local zSD Studio (SD.Cpp Studio / zSDCPP-LF) HTTP API on a worker thread
  so the UI stays responsive. The generated pure-black-background image is
  automatically chroma-keyed to a transparent PNG and saved into the current folder. }
unit Z.IconStudio.AiIconDialog;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, LCLType, Graphics, Forms, Controls, StdCtrls, ExtCtrls,
  fpjson, jsonparser,
  Z.IconStudio.Types, Z.IconStudio.SDStudio;

type
  TAiIconDialog = class(TForm)
    PanelHeader: TPanel;
    LabelTitle: TLabel;
    LabelSub: TLabel;
    LabelPrompt: TLabel;
    EditPrompt: TEdit;
    LabelStyle: TLabel;
    ComboStyle: TComboBox;
    LabelModel: TLabel;
    ComboModel: TComboBox;
    LabelSize: TLabel;
    ComboSize: TComboBox;
    LabelSteps: TLabel;
    EditSteps: TEdit;
    LabelCfg: TLabel;
    EditCfg: TEdit;
    LabelSeed: TLabel;
    EditSeed: TEdit;
    CheckAutoKey: TCheckBox;
    LabelTol: TLabel;
    EditTol: TEdit;
    LabelSoft: TLabel;
    EditSoft: TEdit;
    LabelMode: TLabel;
    ComboMode: TComboBox;
    LabelIconSize: TLabel;
    ComboIconSize: TComboBox;
    CheckDecontam: TCheckBox;
    CheckKeepRaw: TCheckBox;
    PanelTip: TPanel;
    LabelTip: TLabel;
    PanelFooter: TPanel;
    LabelStatus: TLabel;
    BtnGenerate: TButton;
    BtnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure BtnGenerateClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
  private
    FBusy: Boolean;
    FDark: Boolean;
    FThread: TThread;
    FLastJSON: string;
    procedure ApplyTheme;
    procedure SetBusy(Busy: Boolean);
    procedure ThreadGenDone;
    procedure HandleResult(const Json: string);
  public
    GeneratedPath: string;
    GeneratedJSON: string;
    DefaultOutDir: string;
    DefaultThemeDark: Boolean;
    function StyleKey: string;
    function SelectedWidth: Integer;
    function SelectedHeight: Integer;
  end;

implementation

uses
  Z.IconStudio.Imaging;

type
  TGenThread = class(TThread)
  private
    FOpt: TIconGenOptions;
    FDone: TThreadMethod;
    FJson: string;
  public
    constructor CreateThread(const AOpt: TIconGenOptions; ADone: TThreadMethod);
    procedure Execute; override;
    property JsonResult: string read FJson;
  end;

constructor TGenThread.CreateThread(const AOpt: TIconGenOptions; ADone: TThreadMethod);
begin
  inherited Create(True);
  FOpt := AOpt;
  FDone := ADone;
  FreeOnTerminate := True;
  Start;
end;

procedure TGenThread.Execute;
begin
  FJson := SDGenerateIconJSON(FOpt);
  if Assigned(FDone) then Synchronize(FDone);
end;

{$R *.lfm}

procedure TAiIconDialog.FormCreate(Sender: TObject);
var
  I: Integer;
begin
  FBusy := False;
  GeneratedPath := '';
  GeneratedJSON := '';
  DefaultOutDir := '';
  FDark := False;

  ComboStyle.Items.BeginUpdate;
  try
    ComboStyle.Items.Clear;
    ComboStyle.Items.Add('扁平高对比（推荐）');
    ComboStyle.Items.Add('玻璃质感（冷蓝发光）');
    ComboStyle.Items.Add('霓虹光效');
    ComboStyle.Items.Add('3D 立体');
    ComboStyle.ItemIndex := 0;
  finally
    ComboStyle.Items.EndUpdate;
  end;

  ComboModel.Items.BeginUpdate;
  try
    ComboModel.Items.Clear;
    for I := Low(SDModelPresets) to High(SDModelPresets) do
      ComboModel.Items.Add(SDModelPresets[I]);
    ComboModel.ItemIndex := 0;
    ComboModel.Text := 'z-image-turbo';
  finally
    ComboModel.Items.EndUpdate;
  end;

  ComboSize.Items.BeginUpdate;
  try
    ComboSize.Items.Clear;
    ComboSize.Items.Add('512 × 512');
    ComboSize.Items.Add('768 × 768');
    ComboSize.Items.Add('1024 × 1024');
    ComboSize.Items.Add('512 × 768');
    ComboSize.Items.Add('768 × 512');
    ComboSize.Items.Add('1024 × 576');
    ComboSize.Items.Add('576 × 1024');
    ComboSize.ItemIndex := 0;
  finally
    ComboSize.Items.EndUpdate;
  end;

  ComboMode.Items.BeginUpdate;
  try
    ComboMode.Items.Clear;
    ComboMode.Items.Add('边缘连通（护内部暗色）');
    ComboMode.Items.Add('全局色键（含内部空洞）');
    ComboMode.ItemIndex := 0;
  finally
    ComboMode.Items.EndUpdate;
  end;

  ComboIconSize.Items.BeginUpdate;
  try
    ComboIconSize.Items.Clear;
    ComboIconSize.Items.Add('保持原图');
    ComboIconSize.Items.Add('256 × 256');
    ComboIconSize.Items.Add('128 × 128');
    ComboIconSize.Items.Add('64 × 64');
    ComboIconSize.ItemIndex := 1;
  finally
    ComboIconSize.Items.EndUpdate;
  end;

  EditPrompt.Text := '';
end;

procedure TAiIconDialog.FormShow(Sender: TObject);
begin
  FDark := DefaultThemeDark;
  ApplyTheme;
  EditPrompt.SetFocus;
end;

procedure TAiIconDialog.ApplyTheme;
var
  Bg, Pnl, Txt, Sub, TipBg, EditBg: TColor;
begin
  if FDark then
  begin
    Bg := $1F1A19; Pnl := $27201E; Txt := $F8F4F2; Sub := $B2A19A;
    TipBg := $2D2523; EditBg := $332A28;
  end
  else
  begin
    Bg := $F8F4F3; Pnl := $FFFFFF; Txt := $37291F; Sub := $80726B;
    TipBg := $F4ECE9; EditBg := $FFFFFF;
  end;
  Self.Color := Bg;
  PanelHeader.Color := $37291F;
  LabelTitle.Font.Color := $F7FAFF;
  LabelSub.Font.Color := $C7D2E8;
  LabelPrompt.Font.Color := Txt;
  LabelStyle.Font.Color := Sub;
  LabelModel.Font.Color := Sub;
  LabelSize.Font.Color := Sub;
  LabelSteps.Font.Color := Sub;
  LabelCfg.Font.Color := Sub;
  LabelSeed.Font.Color := Sub;
  LabelTol.Font.Color := Sub;
  LabelSoft.Font.Color := Sub;
  LabelMode.Font.Color := Sub;
  LabelIconSize.Font.Color := Sub;
  CheckAutoKey.Font.Color := Txt;
  CheckDecontam.Font.Color := Txt;
  CheckKeepRaw.Font.Color := Txt;
  EditPrompt.Color := EditBg; EditPrompt.Font.Color := Txt;
  ComboStyle.Color := EditBg; ComboStyle.Font.Color := Txt;
  ComboModel.Color := EditBg; ComboModel.Font.Color := Txt;
  ComboSize.Color := EditBg; ComboSize.Font.Color := Txt;
  EditSteps.Color := EditBg; EditSteps.Font.Color := Txt;
  EditCfg.Color := EditBg; EditCfg.Font.Color := Txt;
  EditSeed.Color := EditBg; EditSeed.Font.Color := Txt;
  EditTol.Color := EditBg; EditTol.Font.Color := Txt;
  EditSoft.Color := EditBg; EditSoft.Font.Color := Txt;
  ComboMode.Color := EditBg; ComboMode.Font.Color := Txt;
  ComboIconSize.Color := EditBg; ComboIconSize.Font.Color := Txt;
  PanelTip.Color := TipBg;
  LabelTip.Font.Color := Sub;
  PanelFooter.Color := Pnl;
  LabelStatus.Font.Color := Sub;
end;

procedure TAiIconDialog.SetBusy(Busy: Boolean);
begin
  FBusy := Busy;
  BtnGenerate.Enabled := not Busy;
  BtnCancel.Enabled := not Busy;
  if Busy then
  begin
    BtnGenerate.Caption := '⏳ 生成中…';
    BtnCancel.Caption := '请稍候';
  end
  else
  begin
    BtnGenerate.Caption := '✨ 生成图标';
    BtnCancel.Caption := '关闭';
  end;
end;

function TAiIconDialog.StyleKey: string;
begin
  case ComboStyle.ItemIndex of
    1: Result := 'glass';
    2: Result := 'neon';
    3: Result := '3d';
  else
    Result := 'flat';
  end;
end;

function TAiIconDialog.SelectedWidth: Integer;
begin
  case ComboSize.ItemIndex of
    1: Result := 768;
    2: Result := 1024;
    3: Result := 512;
    4: Result := 768;
    5: Result := 1024;
    6: Result := 576;
  else
    Result := 512;
  end;
end;

function TAiIconDialog.SelectedHeight: Integer;
begin
  case ComboSize.ItemIndex of
    1: Result := 768;
    2: Result := 1024;
    3: Result := 768;
    4: Result := 512;
    5: Result := 576;
    6: Result := 1024;
  else
    Result := 512;
  end;
end;

procedure TAiIconDialog.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := not FBusy;
end;

procedure TAiIconDialog.BtnGenerateClick(Sender: TObject);
var
  Opt: TIconGenOptions;
  Subject: string;
  V: Integer;
  CfgV: Double;
begin
  if FBusy then Exit;
  Subject := Trim(EditPrompt.Text);
  if Subject = '' then
  begin
    LabelStatus.Caption := '请先输入图标主题，例如：cute robot head / 蓝色玻璃风格音乐符号 / 安全盾牌。';
    EditPrompt.SetFocus;
    Exit;
  end;

  FillChar(Opt, SizeOf(Opt), 0);
  Opt.Prompt := Subject;
  Opt.Style := StyleKey;
  Opt.Model := Trim(ComboModel.Text);
  if Opt.Model = '' then Opt.Model := 'z-image-turbo';
  Opt.Width := SelectedWidth;
  Opt.Height := SelectedHeight;
  V := StrToIntDef(Trim(EditSteps.Text), 0);
  if V <= 0 then V := DefaultStepsForModel(Opt.Model);
  Opt.Steps := V;
  CfgV := StrToFloatDef(Trim(EditCfg.Text), 0.0);
  if CfgV <= 0 then CfgV := DefaultCfgForModel(Opt.Model);
  Opt.Cfg := CfgV;
  Opt.Seed := StrToInt64Def(Trim(EditSeed.Text), -1);
  Opt.Count := 1;
  Opt.OutDir := DefaultOutDir;
  Opt.BaseName := '';
  Opt.TimeoutSec := 300;
  Opt.KeepRaw := CheckKeepRaw.Checked;
  Opt.AutoTransparent := CheckAutoKey.Checked;
  Opt.KeyColor := '#000000';
  V := StrToIntDef(Trim(EditTol.Text), 16);
  Opt.Tolerance := V;
  V := StrToIntDef(Trim(EditSoft.Text), 48);
  Opt.Softness := V;
  if ComboMode.ItemIndex = 1 then Opt.KeyMode := 'global' else Opt.KeyMode := 'edge';
  Opt.Decontaminate := CheckDecontam.Checked;
  case ComboIconSize.ItemIndex of
    1: Opt.IconSize := 256;
    2: Opt.IconSize := 128;
    3: Opt.IconSize := 64;
  else
    Opt.IconSize := 0;
  end;
  Opt.ApiUrl := '';
  Opt.ApiToken := '';
  Opt.SdExe := '';
  Opt.Backend := '';
  Opt.AutoStart := True;

  GeneratedPath := '';
  GeneratedJSON := '';
  FLastJSON := '';
  SetBusy(True);
  LabelStatus.Caption := '正在请求本地 zSD Studio 生成图标…' + LineEnding +
    '提示词已强制：纯黑背景、居中单体、高对比亮色主体、无文字无阴影、留白充足。' + LineEnding +
    '若 API 未启动会自动拉起 zSDStudio.exe；首次加载模型可能需要 30–120 秒。';
  LabelStatus.Repaint;
  FThread := TGenThread.CreateThread(Opt, @ThreadGenDone);
end;

procedure TAiIconDialog.ThreadGenDone;
var
  J: string;
begin
  if FThread <> nil then
    J := TGenThread(FThread).JsonResult
  else
    J := '';
  FThread := nil;
  FLastJSON := J;
  SetBusy(False);
  HandleResult(J);
end;

procedure TAiIconDialog.HandleResult(const Json: string);
var
  Data: TJSONData;
  Obj, OutObj, JobObj, KeyObj: TJSONObject;
  Ok, Transparent: Boolean;
  ErrCode, ErrMsg, OutPath, ModelName: string;
  W, H, Removed, Semi: Int64;
  SeedUsed: Int64;
  ElapsedMs: Double;
  J: string;
begin
  GeneratedJSON := Json;
  FLastJSON := Json;
  Ok := False;
  ErrCode := '';
  ErrMsg := '';
  OutPath := '';
  Transparent := False;
  ModelName := '';
  SeedUsed := 0;
  ElapsedMs := 0;
  W := 0; H := 0; Removed := 0; Semi := 0;
  try
    Data := GetJSON(Json);
    if (Data <> nil) and (Data.JSONType = jtObject) then
    begin
      Obj := TJSONObject(Data);
      Ok := Obj.Get('ok', False);
      ErrCode := Obj.Get('error', '');
      ErrMsg := Obj.Get('message', '');
      if Ok then
      begin
        Transparent := Obj.Get('transparent', False);
        if (Obj.Find('output') <> nil) and (Obj.Find('output').JSONType = jtObject) then
        begin
          OutObj := TJSONObject(Obj.Find('output'));
          OutPath := OutObj.Get('path', '');
          W := OutObj.Get('width', 0);
          H := OutObj.Get('height', 0);
        end;
        if (Obj.Find('job') <> nil) and (Obj.Find('job').JSONType = jtObject) then
        begin
          JobObj := TJSONObject(Obj.Find('job'));
          ModelName := JobObj.Get('model', '');
          SeedUsed := JobObj.Get('seed', Int64(0));
          ElapsedMs := JobObj.Get('elapsedMs', 0.0);
        end;
        if (Obj.Find('key') <> nil) and (Obj.Find('key').JSONType = jtObject) then
        begin
          KeyObj := TJSONObject(Obj.Find('key'));
          Removed := KeyObj.Get('removedPixels', 0);
          Semi := KeyObj.Get('semiTransparentPixels', 0);
        end;
      end;
      Data.Free;
    end
    else
    begin
      if Data <> nil then Data.Free;
      ErrCode := 'invalid_response';
      ErrMsg := '生成服务返回了无法解析的结果';
    end;
  except
    on E: Exception do
    begin
      Ok := False;
      ErrCode := 'parse_error';
      ErrMsg := E.Message;
    end;
  end;

  if Ok and (OutPath <> '') and FileExists(OutPath) then
  begin
    GeneratedPath := OutPath;
    J := '生成完成！透明图标已保存到当前目录：' + ExtractFileName(OutPath) + LineEnding;
    J := J + Format('尺寸 %d × %d · 模型 %s · 种子 %d · 耗时 %.1f 秒', [W, H, ModelName, SeedUsed, ElapsedMs / 1000.0]) + LineEnding;
    if Transparent then
      J := J + Format('色键去底：移除 %d 像素 · 柔边还原 %d 像素 · 边缘去黑边已启用', [Removed, Semi]) + LineEnding
    else
      J := J + '未启用自动透明：已保存黑底母版 PNG' + LineEnding;
    J := J + '点击「完成」返回工作台预览；可继续编译 ICO 或交给 PaintFE 精修。';
    LabelStatus.Caption := J;
    BtnGenerate.Caption := '✨ 再生成一张';
    BtnCancel.Caption := '完成';
  end
  else
  begin
    GeneratedPath := '';
    if ErrMsg = '' then ErrMsg := '未知错误';
    if ErrCode = '' then ErrCode := 'failed';
    if (ErrCode = 'sd_service_unavailable') and (Pos('zSDStudio.exe not found', ErrMsg) > 0) then
      ErrMsg := '未找到 zSDStudio.exe，且本地 HTTP API 未运行。请安装 zSDCPP-LF / zSD Studio 或设置环境变量 ZICONSTUDIO_SDSTUDIO_EXE / ZSDCPP_API_URL。'
    else if ErrCode = 'sd_service_unavailable' then
      ErrMsg := '无法连接 zSD Studio API，且自动拉起失败：' + ErrMsg
    else if ErrCode = 'sd_timeout' then
      ErrMsg := '生成超时：' + ErrMsg + '（可减少步数、改用更快的模型或提高生成超时）';
    LabelStatus.Caption := '生成失败：' + ErrMsg + LineEnding + '错误码：' + ErrCode + LineEnding +
      '可检查 zSD Studio 是否运行、模型是否存在；或在 CLI 使用 sd-status 诊断。';
    BtnGenerate.Caption := '✨ 重试生成';
    BtnCancel.Caption := '关闭';
  end;
end;

procedure TAiIconDialog.BtnCancelClick(Sender: TObject);
begin
  if FBusy then Exit;
  if GeneratedPath <> '' then ModalResult := mrOk
  else ModalResult := mrCancel;
end;

end.
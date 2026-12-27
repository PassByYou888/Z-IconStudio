unit Z.IconStudio.Form;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, Types, LCLType, Graphics, Forms, Controls, StdCtrls, ExtCtrls,
  Grids, ComCtrls, Dialogs, Clipbrd, Math;

type
  TGlyphKind = (gkHome, gkSearch, gkMenu, gkArrowL, gkArrowR,
    gkPlus, gkEdit, gkTrash, gkSave, gkCopy, gkDownload,
    gkCheck, gkClose, gkInfo, gkWarn, gkImage, gkCamera,
    gkFolder, gkLogo, gkAvatar);

  TAssetRec = record
    Name: string;
    CnName: string;
    Category: string;
    Fmt: string;
    SizeText: string;
    Tags: string;
    Path: string;
    Desc: string;
    Glyph: TGlyphKind;
    Color: TColor;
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
    BtnFavOnly: TButton;
    BtnSort: TButton;
    BtnClear: TButton;
    BtnReset: TButton;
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
    PanelSync: TPanel;
    LabelSyncTitle: TLabel;
    LabelSyncSub: TLabel;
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
    PaintBoxLarge: TPaintBox;
    LabelSelTags: TLabel;
    LabelSelPath: TLabel;
    LabelSelDesc: TLabel;
    LabelSelUsage: TLabel;
    PanelActions: TPanel;
    BtnFavorite: TButton;
    BtnCopyPath: TButton;
    BtnCycleSize: TButton;
    LabelRightTip: TLabel;
    StatusBar1: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditSearchChange(Sender: TObject);
    procedure ComboFormatChange(Sender: TObject);
    procedure BtnFavOnlyClick(Sender: TObject);
    procedure BtnSortClick(Sender: TObject);
    procedure BtnClearClick(Sender: TObject);
    procedure BtnResetClick(Sender: TObject);
    procedure ListBoxCatsClick(Sender: TObject);
    procedure ListBoxCatsDrawItem(Control: TWinControl; Index: Integer;
      ARect: TRect; State: TOwnerDrawState);
    procedure GridAssetsDrawCell(Sender: TObject; ACol, ARow: Integer;
      ARect: TRect; State: TGridDrawState);
    procedure GridAssetsMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure BtnFavoriteClick(Sender: TObject);
    procedure BtnCopyPathClick(Sender: TObject);
    procedure BtnCycleSizeClick(Sender: TObject);
    procedure PaintLargePaint(Sender: TObject);
  private
    FAssets: array[0..19] of TAssetRec;
    FFav: array[0..19] of Boolean;
    FVisible: array[0..19] of Integer;
    FVisibleCount: Integer;
    FSelectedIdx: Integer;
    FCatIdx: Integer;
    FFmtFilter: string;
    FSearch: string;
    FFavOnly: Boolean;
    FSortMode: Integer;
    FPreviewSizeIdx: Integer;
    FUpdating: Boolean;
    FScenario: Integer;
    FShownOnce: Boolean;
    FDark: Boolean;
    procedure SetupAssets;
    procedure ApplyTheme;
    procedure SetAsset(AIdx: Integer; const AName, ACnName, ACategory, AFmt,
      ASize, ATags, APath, ADesc: string; AGlyph: TGlyphKind; AR, AG, AB: Byte);
    procedure SetDefaultFavs;
    procedure RebuildVisible;
    procedure RefreshAll;
    procedure UpdateCatList;
    procedure UpdateToolbarState;
    procedure UpdateStats;
    procedure UpdateInspector;
    procedure UpdateStatusPanels;
    procedure SetMsg(const S: string);
    procedure ApplyScenario(N: Integer);
    function CatNameOf(Idx: Integer): string;
    function FormatIndex(const Fmt: string): Integer;
    function FormatLabel: string;
    function SortLabel: string;
    function PreviewPx: Integer;
    function FavCount: Integer;
    function MatchSearch(AIdx: Integer; const Q: string): Boolean;
    function IsVisibleAsset(AIdx: Integer): Boolean;
    function UsageForCategory(const Cat: string): string;
  end;

var
  IconStudioForm: TIconStudioForm;

implementation

{$R *.lfm}

function C3(R, G, B: Byte): TColor;
begin
  Result := TColor(R or (G shl 8) or (B shl 16));
end;

function MixColor(Base: TColor; WhitePct: Integer): TColor;
var
  R, G, B: Integer;
begin
  R := Base and $FF;
  G := (Base shr 8) and $FF;
  B := (Base shr 16) and $FF;
  R := R + ((255 - R) * WhitePct) div 100;
  G := G + ((255 - G) * WhitePct) div 100;
  B := B + ((255 - B) * WhitePct) div 100;
  Result := C3(R, G, B);
end;

var
  GDarkTheme: Boolean = False;

function IsDarkTheme: Boolean;
begin
  Result := GDarkTheme;
end;

function ThBg: TColor;
begin
  if IsDarkTheme then Result := C3(15, 23, 42) else Result := C3(246, 248, 251);
end;

function ThPanel: TColor;
begin
  if IsDarkTheme then Result := C3(17, 24, 39) else Result := C3(255, 255, 255);
end;

function ThCard: TColor;
begin
  if IsDarkTheme then Result := C3(30, 41, 59) else Result := C3(255, 255, 255);
end;

function ThSelBg: TColor;
begin
  if IsDarkTheme then Result := C3(30, 58, 95) else Result := C3(232, 242, 255);
end;

function ThBorder: TColor;
begin
  if IsDarkTheme then Result := C3(51, 65, 85) else Result := C3(216, 224, 235);
end;

function ThText: TColor;
begin
  if IsDarkTheme then Result := C3(226, 232, 240) else Result := C3(15, 23, 42);
end;

function ThSub: TColor;
begin
  if IsDarkTheme then Result := C3(148, 163, 184) else Result := C3(100, 116, 139);
end;

function ThGridBg: TColor;
begin
  if IsDarkTheme then Result := C3(15, 23, 42) else Result := C3(246, 248, 251);
end;

function ThPreviewBg: TColor;
begin
  if IsDarkTheme then Result := C3(17, 24, 39) else Result := C3(248, 250, 252);
end;

function ThLine: TColor;
begin
  if IsDarkTheme then Result := C3(51, 65, 85) else Result := C3(226, 232, 240);
end;

function ThAccent: TColor;
begin
  if IsDarkTheme then Result := C3(96, 165, 250) else Result := C3(37, 99, 235);
end;
function PtAt(CX, CY, S, X, Y: Integer): TPoint;
begin
  Result.X := CX + (X * S) div 100;
  Result.Y := CY + (Y * S) div 100;
end;

procedure DrawGlyph(ACanvas: TCanvas; CX, CY, S: Integer; G: TGlyphKind; AColor: TColor);

  function P(X, Y: Integer): TPoint;
  begin
    Result := PtAt(CX, CY, S, X, Y);
  end;

  procedure Line2(X1, Y1, X2, Y2: Integer);
  begin
    ACanvas.MoveTo(P(X1, Y1).X, P(X1, Y1).Y);
    ACanvas.LineTo(P(X2, Y2).X, P(X2, Y2).Y);
  end;

  procedure Dot(X, Y, R: Integer);
  begin
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := AColor;
    ACanvas.Ellipse(P(X - R, Y - R).X, P(X - R, Y - R).Y,
      P(X + R, Y + R).X, P(X + R, Y + R).Y);
    ACanvas.Brush.Style := bsClear;
  end;

begin
  ACanvas.Pen.Color := AColor;
  ACanvas.Pen.Width := Max(2, S div 11);
  ACanvas.Brush.Style := bsClear;

  case G of
    gkHome:
      begin
        ACanvas.Polyline([P(-78, -6), P(0, -78), P(78, -6)]);
        ACanvas.Rectangle(P(-62, -6).X, P(-62, -6).Y, P(62, 72).X, P(62, 72).Y);
        ACanvas.Rectangle(P(-18, 22).X, P(-18, 22).Y, P(18, 72).X, P(18, 72).Y);
      end;
    gkSearch:
      begin
        ACanvas.Ellipse(P(-78, -78).X, P(-78, -78).Y, P(12, 12).X, P(12, 12).Y);
        Line2(8, 8, 78, 78);
      end;
    gkMenu:
      begin
        Line2(-75, -54, 75, -54);
        Line2(-75, 0, 75, 0);
        Line2(-75, 54, 75, 54);
      end;
    gkArrowL:
      begin
        Line2(78, 0, -78, 0);
        ACanvas.Polyline([P(-28, -46), P(-78, 0), P(-28, 46)]);
      end;
    gkArrowR:
      begin
        Line2(-78, 0, 78, 0);
        ACanvas.Polyline([P(28, -46), P(78, 0), P(28, 46)]);
      end;
    gkPlus:
      begin
        ACanvas.Ellipse(P(-78, -78).X, P(-78, -78).Y, P(78, 78).X, P(78, 78).Y);
        Line2(-42, 0, 42, 0);
        Line2(0, -42, 0, 42);
      end;
    gkEdit:
      begin
        ACanvas.Polyline([P(-64, 64), P(46, -54), P(70, -28), P(-40, 80),
          P(-78, 90), P(-64, 64)]);
        Line2(24, -34, 48, -10);
      end;
    gkTrash:
      begin
        Line2(-72, -48, 72, -48);
        ACanvas.Rectangle(P(-18, -72).X, P(-18, -72).Y, P(18, -48).X, P(18, -48).Y);
        ACanvas.Polyline([P(-50, -48), P(-40, 78), P(40, 78), P(50, -48)]);
        Line2(-18, -26, -18, 56);
        Line2(18, -26, 18, 56);
      end;
    gkSave:
      begin
        ACanvas.Rectangle(P(-72, -72).X, P(-72, -72).Y, P(72, 72).X, P(72, 72).Y);
        ACanvas.Rectangle(P(-38, -72).X, P(-38, -72).Y, P(30, -28).X, P(30, -28).Y);
        ACanvas.Rectangle(P(-44, 16).X, P(-44, 16).Y, P(44, 72).X, P(44, 72).Y);
      end;
    gkCopy:
      begin
        ACanvas.Rectangle(P(-70, -72).X, P(-70, -72).Y, P(22, -4).X, P(22, -4).Y);
        ACanvas.Rectangle(P(-22, -6).X, P(-22, -6).Y, P(70, 76).X, P(70, 76).Y);
      end;
    gkDownload:
      begin
        Line2(0, -78, 0, 20);
        ACanvas.Polyline([P(-38, -14), P(0, 24), P(38, -14)]);
        ACanvas.Polyline([P(-70, 52), P(-70, 78), P(70, 78), P(70, 52)]);
      end;
    gkCheck:
      ACanvas.Polyline([P(-76, 2), P(-20, 58), P(78, -56)]);
    gkClose:
      begin
        Line2(-62, -62, 62, 62);
        Line2(62, -62, -62, 62);
      end;
    gkInfo:
      begin
        ACanvas.Ellipse(P(-78, -78).X, P(-78, -78).Y, P(78, 78).X, P(78, 78).Y);
        Line2(0, -26, 0, 48);
        Dot(0, -52, 9);
      end;
    gkWarn:
      begin
        ACanvas.Polyline([P(0, -78), P(82, 68), P(-82, 68), P(0, -78)]);
        Line2(0, -30, 0, 24);
        Dot(0, 48, 8);
      end;
    gkImage:
      begin
        ACanvas.Rectangle(P(-80, -62).X, P(-80, -62).Y, P(80, 62).X, P(80, 62).Y);
        ACanvas.Ellipse(P(-56, -42).X, P(-56, -42).Y, P(-28, -14).X, P(-28, -14).Y);
        ACanvas.Polyline([P(-66, 46), P(-18, -2), P(8, 22), P(38, -8), P(76, 42)]);
      end;
    gkCamera:
      begin
        ACanvas.Rectangle(P(-80, -34).X, P(-80, -34).Y, P(80, 64).X, P(80, 64).Y);
        ACanvas.Polyline([P(-34, -34), P(-20, -58), P(20, -58), P(34, -34)]);
        ACanvas.Ellipse(P(-30, -12).X, P(-30, -12).Y, P(30, 48).X, P(30, 48).Y);
      end;
    gkFolder:
      ACanvas.Polyline([P(-82, -58), P(-24, -58), P(-4, -34), P(82, -34),
        P(82, 68), P(-82, 68), P(-82, -58)]);
    gkLogo:
      begin
        ACanvas.Polyline([P(0, -82), P(82, 0), P(0, 82), P(-82, 0), P(0, -82)]);
        ACanvas.Polyline([P(0, -42), P(42, 0), P(0, 42), P(-42, 0), P(0, -42)]);
      end;
    gkAvatar:
      begin
        ACanvas.Ellipse(P(-35, -82).X, P(-35, -82).Y, P(35, -12).X, P(35, -12).Y);
        ACanvas.Polyline([P(-78, 78), P(-66, 40), P(-40, 24), P(0, 18),
          P(40, 24), P(66, 40), P(78, 78), P(-78, 78)]);
      end;
  end;
end;

procedure TIconStudioForm.SetAsset(AIdx: Integer; const AName, ACnName, ACategory, AFmt,
  ASize, ATags, APath, ADesc: string; AGlyph: TGlyphKind; AR, AG, AB: Byte);
begin
  FAssets[AIdx].Name := AName;
  FAssets[AIdx].CnName := ACnName;
  FAssets[AIdx].Category := ACategory;
  FAssets[AIdx].Fmt := AFmt;
  FAssets[AIdx].SizeText := ASize;
  FAssets[AIdx].Tags := ATags;
  FAssets[AIdx].Path := APath;
  FAssets[AIdx].Desc := ADesc;
  FAssets[AIdx].Glyph := AGlyph;
  FAssets[AIdx].Color := C3(AR, AG, AB);
end;

procedure TIconStudioForm.SetupAssets;
begin
  SetAsset(0, 'home', '首页', '导航', 'SVG', '24 × 24', '主页,导航,房子',
    'assets/nav/home.svg', '返回首页的通用入口图标。', gkHome, 37, 99, 235);
  SetAsset(1, 'search', '搜索', '导航', 'PNG', '24 × 24', '查找,放大镜,筛选',
    'assets/nav/search.png', '全局搜索与顶部筛选输入框。', gkSearch, 59, 130, 246);
  SetAsset(2, 'menu', '菜单', '导航', 'ICO', '24 × 24', '汉堡,导航,折叠',
    'assets/nav/menu.ico', '移动端与侧栏导航展开入口。', gkMenu, 71, 85, 105);
  SetAsset(3, 'arrow-left', '返回', '导航', 'SVG', '24 × 24', '左箭头,返回,上一步',
    'assets/nav/arrow-left.svg', '返回上一级页面或上一步操作。', gkArrowL, 14, 116, 144);
  SetAsset(4, 'arrow-right', '前进', '导航', 'SVG', '24 × 24', '右箭头,前进,下一步',
    'assets/nav/arrow-right.svg', '前进到下一步或下一项。', gkArrowR, 14, 116, 144);
  SetAsset(5, 'plus', '新增', '操作', 'SVG', '24 × 24', '添加,新建,加号',
    'assets/action/plus.svg', '新建条目或打开创建面板。', gkPlus, 22, 163, 74);
  SetAsset(6, 'edit', '编辑', '操作', 'SVG', '24 × 24', '修改,铅笔,重命名',
    'assets/action/edit.svg', '编辑当前选中的资源或记录。', gkEdit, 37, 99, 235);
  SetAsset(7, 'trash', '删除', '操作', 'PNG', '24 × 24', '移除,回收站,清空',
    'assets/action/trash.png', '删除当前选中项或清空列表。', gkTrash, 220, 38, 38);
  SetAsset(8, 'save', '保存', '操作', 'SVG', '24 × 24', '存储,磁盘,写入',
    'assets/action/save.svg', '保存当前更改到本地存储。', gkSave, 37, 99, 235);
  SetAsset(9, 'copy', '复制', '操作', 'SVG', '24 × 24', '拷贝,剪贴板,副本',
    'assets/action/copy.svg', '复制路径或创建资源副本。', gkCopy, 79, 70, 229);
  SetAsset(10, 'download', '下载', '操作', 'PNG', '24 × 24', '导出,向下箭头,拉取',
    'assets/action/download.png', '下载或导出当前图标资源。', gkDownload, 14, 165, 233);
  SetAsset(11, 'check', '成功', '状态', 'SVG', '24 × 24', '通过,勾选,完成',
    'assets/status/check.svg', '操作成功与校验通过状态。', gkCheck, 22, 163, 74);
  SetAsset(12, 'close', '关闭', '状态', 'SVG', '24 × 24', '错误,失败,叉号',
    'assets/status/close.svg', '关闭弹层或表示操作失败。', gkClose, 220, 38, 38);
  SetAsset(13, 'info', '信息', '状态', 'SVG', '24 × 24', '提示,关于,说明',
    'assets/status/info.svg', '信息提示与字段说明。', gkInfo, 37, 99, 235);
  SetAsset(14, 'warning', '警告', '状态', 'PNG', '24 × 24', '警示,风险,感叹号',
    'assets/status/warning.png', '风险提示与需要确认的操作。', gkWarn, 217, 119, 6);
  SetAsset(15, 'image', '图片', '媒体', 'SVG', '48 × 48', '图像,相册,媒体',
    'assets/media/image.svg', '图片资源与媒体占位图。', gkImage, 124, 58, 237);
  SetAsset(16, 'camera', '相机', '媒体', 'PNG', '48 × 48', '拍照,镜头,采集',
    'assets/media/camera.png', '截图与相机采集入口。', gkCamera, 13, 148, 136);
  SetAsset(17, 'folder', '文件夹', '媒体', 'SVG', '24 × 24', '目录,文件,归档',
    'assets/media/folder.svg', '目录、文件与归档入口。', gkFolder, 202, 138, 4);
  SetAsset(18, 'logo-mark', '品牌标识', '品牌', 'ICO', '48 × 48', 'logo,品牌,标识',
    'assets/brand/logo-mark.ico', 'Z 系设计系统品牌主标识。', gkLogo, 147, 51, 234);
  SetAsset(19, 'avatar', '用户头像', '品牌', 'ICO', '48 × 48', '用户,头像,个人中心',
    'assets/brand/avatar.ico', '用户头像与个人中心入口。', gkAvatar, 219, 39, 119);
end;

procedure TIconStudioForm.SetDefaultFavs;
var
  I: Integer;
begin
  for I := 0 to 19 do
    FFav[I] := False;
  FFav[0] := True;
  FFav[15] := True;
  FFav[18] := True;
end;

function TIconStudioForm.CatNameOf(Idx: Integer): string;
begin
  case Idx of
    1: Result := '导航';
    2: Result := '操作';
    3: Result := '状态';
    4: Result := '媒体';
    5: Result := '品牌';
  else
    Result := '全部';
  end;
end;

function TIconStudioForm.FormatIndex(const Fmt: string): Integer;
begin
  if Fmt = 'SVG' then Result := 1
  else if Fmt = 'PNG' then Result := 2
  else if Fmt = 'ICO' then Result := 3
  else Result := 0;
end;

function TIconStudioForm.FormatLabel: string;
begin
  if FFmtFilter = '' then Result := '全部' else Result := FFmtFilter;
end;

function TIconStudioForm.SortLabel: string;
begin
  case FSortMode of
    1: Result := '名称 A→Z';
    2: Result := '分类优先';
  else
    Result := '默认';
  end;
end;

function TIconStudioForm.PreviewPx: Integer;
begin
  case FPreviewSizeIdx of
    1: Result := 72;
    2: Result := 96;
  else
    Result := 48;
  end;
end;

function TIconStudioForm.FavCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to 19 do
    if FFav[I] then Inc(Result);
end;

function TIconStudioForm.UsageForCategory(const Cat: string): string;
begin
  if Cat = '导航' then Result := '导航栏、面包屑与侧边菜单。'
  else if Cat = '操作' then Result := '工具栏、列表行操作与右键菜单。'
  else if Cat = '状态' then Result := '表单校验、通知条与结果页。'
  else if Cat = '媒体' then Result := '空状态、媒体库与上传入口。'
  else if Cat = '品牌' then Result := '登录页、启动页与品牌标识位。'
  else Result := '通用界面场景。';
end;

function TIconStudioForm.MatchSearch(AIdx: Integer; const Q: string): Boolean;
var
  Hay: string;
begin
  if Q = '' then
    Exit(True);
  Hay := LowerCase(FAssets[AIdx].Name + ' ' + FAssets[AIdx].CnName + ' ' +
    FAssets[AIdx].Category + ' ' + FAssets[AIdx].Fmt + ' ' +
    FAssets[AIdx].SizeText + ' ' + FAssets[AIdx].Tags + ' ' + FAssets[AIdx].Path);
  Result := Pos(Q, Hay) > 0;
end;

function TIconStudioForm.IsVisibleAsset(AIdx: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to FVisibleCount - 1 do
    if FVisible[I] = AIdx then
      Exit(True);
end;

procedure TIconStudioForm.RebuildVisible;
var
  I, J, Tmp: Integer;
  Cat: string;
  NeedSwap: Boolean;
begin
  Cat := CatNameOf(FCatIdx);
  FVisibleCount := 0;
  for I := 0 to 19 do
  begin
    if (FCatIdx <> 0) and (FAssets[I].Category <> Cat) then
      Continue;
    if (FFmtFilter <> '') and (FAssets[I].Fmt <> FFmtFilter) then
      Continue;
    if FFavOnly and (not FFav[I]) then
      Continue;
    if not MatchSearch(I, FSearch) then
      Continue;
    FVisible[FVisibleCount] := I;
    Inc(FVisibleCount);
  end;

  if FSortMode <> 0 then
  begin
    for I := 0 to FVisibleCount - 2 do
      for J := 0 to FVisibleCount - 2 - I do
      begin
        if FSortMode = 1 then
          NeedSwap := CompareText(FAssets[FVisible[J]].Name, FAssets[FVisible[J + 1]].Name) > 0
        else
        begin
          NeedSwap := CompareText(FAssets[FVisible[J]].Category, FAssets[FVisible[J + 1]].Category) > 0;
          if not NeedSwap then
            NeedSwap := CompareText(FAssets[FVisible[J]].Name, FAssets[FVisible[J + 1]].Name) > 0;
        end;
        if NeedSwap then
        begin
          Tmp := FVisible[J];
          FVisible[J] := FVisible[J + 1];
          FVisible[J + 1] := Tmp;
        end;
      end;
  end;

  if (FSelectedIdx >= 0) and (not IsVisibleAsset(FSelectedIdx)) then
    FSelectedIdx := -1;
  if (FSelectedIdx < 0) and (FVisibleCount > 0) then
    FSelectedIdx := FVisible[0];
  if FVisibleCount = 0 then
    FSelectedIdx := -1;
end;

procedure TIconStudioForm.UpdateCatList;
var
  Counts: array[0..5] of Integer;
  I, CatIdx: Integer;
  Cat: string;
begin
  for I := 0 to 5 do
    Counts[I] := 0;
  Counts[0] := 20;
  for I := 0 to 19 do
  begin
    if FAssets[I].Category = '导航' then CatIdx := 1
    else if FAssets[I].Category = '操作' then CatIdx := 2
    else if FAssets[I].Category = '状态' then CatIdx := 3
    else if FAssets[I].Category = '媒体' then CatIdx := 4
    else if FAssets[I].Category = '品牌' then CatIdx := 5
    else CatIdx := 0;
    if CatIdx > 0 then Inc(Counts[CatIdx]);
  end;
  FUpdating := True;
  ListBoxCats.Items.BeginUpdate;
  try
    ListBoxCats.Items.Clear;
    ListBoxCats.Items.Add(Format('全部 (%d)', [Counts[0]]));
    for I := 1 to 5 do
    begin
      Cat := CatNameOf(I);
      ListBoxCats.Items.Add(Format('%s (%d)', [Cat, Counts[I]]));
    end;
    ListBoxCats.ItemIndex := FCatIdx;
  finally
    ListBoxCats.Items.EndUpdate;
    FUpdating := False;
  end;
end;

procedure TIconStudioForm.UpdateToolbarState;
begin
  FUpdating := True;
  try
    if EditSearch.Text <> FSearch then
      EditSearch.Text := FSearch;
    ComboFormat.ItemIndex := FormatIndex(FFmtFilter);
  finally
    FUpdating := False;
  end;
  if FFavOnly then
    BtnFavOnly.Caption := '★ 仅看收藏 ✓'
  else
    BtnFavOnly.Caption := '★ 仅看收藏';
  BtnSort.Caption := '⇅ 排序：' + SortLabel;
  BtnClear.Enabled := (FCatIdx <> 0) or (FFmtFilter <> '') or (FSearch <> '') or FFavOnly or (FSortMode <> 0);
end;

procedure TIconStudioForm.UpdateStats;
var
  FilterFav: string;
begin
  LabelStatTotal.Caption := Format('资源总数：%d 个', [20]);
  LabelStatVisible.Caption := Format('当前显示：%d 个', [FVisibleCount]);
  if FFavOnly then
    FilterFav := '（仅看收藏）'
  else
    FilterFav := '';
  LabelStatFav.Caption := Format('已收藏：%d 个%s', [FavCount, FilterFav]);
  LabelStatFormat.Caption := '格式筛选：' + FormatLabel;
  LabelStatSort.Caption := '排序方式：' + SortLabel;
end;

procedure TIconStudioForm.UpdateInspector;
var
  Idx: Integer;
  FavTxt: string;
begin
  Idx := FSelectedIdx;
  if Idx < 0 then
  begin
    LabelSelName.Caption := '未选中资源';
    LabelSelCategory.Caption := '分类：— · 格式：—';
    LabelSelFormat.Caption := '规格：— · 预览 ' + IntToStr(PreviewPx) + ' px';
    LabelSelTags.Caption := '标签：—';
    LabelSelPath.Caption := '路径：—';
    LabelSelDesc.Caption := '没有符合当前筛选条件的图标资源。';
    LabelSelUsage.Caption := '使用场景：调整搜索关键词或点击“清空筛选”后重试。';
    BtnFavorite.Caption := '☆ 收藏此资源';
    BtnFavorite.Enabled := False;
    BtnCopyPath.Enabled := False;
    BtnCycleSize.Enabled := False;
  end
  else
  begin
    LabelSelName.Caption := FAssets[Idx].CnName + ' / ' + FAssets[Idx].Name;
    LabelSelCategory.Caption := '分类：' + FAssets[Idx].Category + ' · 格式：' + FAssets[Idx].Fmt;
    LabelSelFormat.Caption := '规格：' + FAssets[Idx].SizeText + ' · 预览 ' + IntToStr(PreviewPx) + ' px';
    LabelSelTags.Caption := '标签：' + StringReplace(FAssets[Idx].Tags, ',', '、', [rfReplaceAll]);
    LabelSelPath.Caption := '路径：' + FAssets[Idx].Path;
    LabelSelDesc.Caption := '说明：' + FAssets[Idx].Desc;
    LabelSelUsage.Caption := '使用场景：' + UsageForCategory(FAssets[Idx].Category);
    if FFav[Idx] then
      FavTxt := '★ 已收藏（点击取消）'
    else
      FavTxt := '☆ 收藏此资源';
    BtnFavorite.Caption := FavTxt;
    BtnFavorite.Enabled := True;
    BtnCopyPath.Enabled := True;
    BtnCycleSize.Enabled := True;
  end;
  BtnCycleSize.Caption := '⇄ 预览尺寸：' + IntToStr(PreviewPx) + ' px';
  PaintBoxLarge.Invalidate;
end;

procedure TIconStudioForm.UpdateStatusPanels;
begin
  StatusBar1.Panels[1].Text := Format('可见 %d/20 · 收藏 %d', [FVisibleCount, FavCount]);
  StatusBar1.Panels[2].Text := Format('分类：%s · 格式：%s', [CatNameOf(FCatIdx), FormatLabel]);
  StatusBar1.Repaint;
end;

procedure TIconStudioForm.SetMsg(const S: string);
begin
  StatusBar1.Panels[0].Text := S;
  StatusBar1.Repaint;
end;

procedure TIconStudioForm.RefreshAll;
begin
  RebuildVisible;
  UpdateCatList;
  UpdateToolbarState;
  UpdateStats;
  UpdateInspector;
  if FVisibleCount = 0 then
  begin
    GridAssets.Visible := False;
    LabelEmpty.Visible := True;
  end
  else
  begin
    GridAssets.Visible := True;
    LabelEmpty.Visible := False;
  end;
  LabelGridTitle.Caption := Format('图标资源 · %d 个', [FVisibleCount]);
  if FVisibleCount = 0 then
    LabelGridSummary.Caption := '没有匹配的资源 · 请调整搜索关键词、格式或分类筛选'
  else if (FSearch <> '') or (FCatIdx <> 0) or (FFmtFilter <> '') or FFavOnly then
    LabelGridSummary.Caption := Format('筛选命中 %d 个 · 点击磁贴选择 · F 收藏 · C 复制路径', [FVisibleCount])
  else
    LabelGridSummary.Caption := '全部资源 · 点击磁贴选择 · F 收藏 · C 复制路径';
  GridAssets.Invalidate;
  UpdateStatusPanels;
end;

procedure TIconStudioForm.ApplyScenario(N: Integer);
var
  I: Integer;
begin
  FCatIdx := 0;
  FFmtFilter := '';
  FSearch := '';
  FFavOnly := False;
  FSortMode := 0;
  FPreviewSizeIdx := 0;
  SetDefaultFavs;
  FSelectedIdx := 0;

  case N of
    1: begin
      FSelectedIdx := 6;
    end;
    2: begin
      FSelectedIdx := 6;
      FFav[6] := True;
    end;
    3: begin
      FCatIdx := 3;
      FSelectedIdx := 14;
    end;
    4: begin
      FSearch := 'arrow';
    end;
    5: begin
      FFmtFilter := 'ICO';
      FSelectedIdx := 18;
    end;
    6: begin
      FFavOnly := True;
      FSelectedIdx := 15;
    end;
    7: begin
      FSearch := 'zzzz';
      FSelectedIdx := -1;
    end;
  else
    begin
      FSelectedIdx := 0;
    end;
  end;

  FUpdating := True;
  try
    EditSearch.Text := FSearch;
    ComboFormat.ItemIndex := FormatIndex(FFmtFilter);
  finally
    FUpdating := False;
  end;
  RefreshAll;

  case N of
    0: SetMsg('就绪：20 个图标资源，点击磁贴查看详情（F 收藏 / C 复制路径）');
    1: SetMsg('示例：已选中 edit 编辑图标（操作分类，SVG）');
    2: SetMsg('示例：已收藏 edit 编辑图标 · 当前收藏 4 项');
    3: SetMsg('示例：分类筛选“状态”显示 4 项，已选 warning');
    4: SetMsg('示例：搜索“arrow”命中 2 项（arrow-left / arrow-right）');
    5: SetMsg('示例：格式筛选 ICO 显示 3 项，已选 logo-mark');
    6: SetMsg('示例：仅看收藏显示 3 项（home / image / logo-mark）');
    7: SetMsg('示例：搜索“zzzz”无结果，显示空状态');
  else
    SetMsg('就绪');
  end;
end;

procedure TIconStudioForm.FormCreate(Sender: TObject);
var
  I: Integer;
  P: string;
begin
  SetupAssets;
  SetDefaultFavs;
  FCatIdx := 0;
  FFmtFilter := '';
  FSearch := '';
  FFavOnly := False;
  FSortMode := 0;
  FPreviewSizeIdx := 0;
  FSelectedIdx := 0;
  FVisibleCount := 0;
  FUpdating := False;
  FShownOnce := False;
  FScenario := 0;
  for I := 1 to ParamCount do
  begin
    P := ParamStr(I);
    if Pos('--scenario=', P) = 1 then
      FScenario := StrToIntDef(Copy(P, 12, Length(P)), 0);
    if Pos('--theme=dark', LowerCase(P)) = 1 then
      FDark := True;
  end;
  if FScenario < 0 then FScenario := 0;
  if FScenario > 7 then FScenario := 7;

  StatusBar1.Panels[1].Width := 360;
  StatusBar1.Panels[2].Width := 280;
  GridAssets.DefaultDrawing := False;
  GridAssets.Options := [goFixedVertLine, goFixedHorzLine, goRangeSelect];
  GridAssets.ColWidths[0] := 162;
  GridAssets.ColWidths[1] := 162;
  GridAssets.ColWidths[2] := 162;
  GridAssets.ColWidths[3] := 162;
  ComboFormat.Items.Clear;
  ComboFormat.Items.Add('全部格式');
  ComboFormat.Items.Add('SVG');
  ComboFormat.Items.Add('PNG');
  ComboFormat.Items.Add('ICO');
  ComboFormat.ItemIndex := 0;
  LabelSyncSub.Caption := 'Z-IconStudio v1.0.0' + #13#10 + '20 个内置图标 · SVG / PNG / ICO' + #13#10 + '支持 48 / 72 / 96 px 预览';
  LabelSideTip.Caption := '操作说明：' + #13#10 +
    '1. 左侧分类或顶部搜索筛选' + #13#10 +
    '2. 点击磁贴查看右侧详情' + #13#10 +
    '3. F 收藏 / C 复制路径' + #13#10 +
    '4. 格式、收藏与排序可叠加';
  GDarkTheme := FDark;
  ApplyTheme;
  RefreshAll;
  SetMsg('就绪：20 个图标资源，点击磁贴查看详情');
end;

procedure TIconStudioForm.ApplyTheme;
var
  I: Integer;
begin
  GDarkTheme := FDark;
  Color := ThBg;
  PanelToolbar.Color := ThPanel;
  PanelSidebar.Color := ThPanel;
  PanelMain.Color := ThBg;
  PanelRight.Color := ThPanel;
  PanelSync.Color := ThCard;
  PanelActions.Color := ThCard;
  GridAssets.Color := ThGridBg;
  PaintBoxLarge.Color := ThPreviewBg;
  ListBoxCats.Color := ThPanel;
  ListBoxCats.Font.Color := ThText;
  EditSearch.Color := ThCard;
  EditSearch.Font.Color := ThText;
  ComboFormat.Color := ThCard;
  ComboFormat.Font.Color := ThText;
  StatusBar1.Color := ThPanel;
  StatusBar1.Font.Color := ThText;
  LabelTitle.Font.Color := C3(255, 255, 255);
  LabelSideTitle.Font.Color := ThText;
  LabelOverviewTitle.Font.Color := ThText;
  LabelGridTitle.Font.Color := ThText;
  LabelInspectorTitle.Font.Color := ThText;
  LabelSelName.Font.Color := ThText;
  LabelSelCategory.Font.Color := ThText;
  LabelSelFormat.Font.Color := ThText;
  LabelSelTags.Font.Color := ThText;
  LabelSelPath.Font.Color := ThText;
  LabelSelDesc.Font.Color := ThText;
  LabelSelUsage.Font.Color := ThText;
  LabelSideSub.Font.Color := ThSub;
  LabelGridSummary.Font.Color := ThSub;
  LabelSideTip.Font.Color := ThSub;
  LabelRightTip.Font.Color := ThSub;
  LabelEmpty.Font.Color := ThSub;
  LabelStatTotal.Font.Color := ThText;
  LabelStatVisible.Font.Color := ThText;
  LabelStatFav.Font.Color := ThText;
  LabelStatFormat.Font.Color := ThText;
  LabelStatSort.Font.Color := ThText;
  LabelSyncTitle.Font.Color := ThText;
  LabelSyncSub.Font.Color := ThSub;
  for I := 0 to ComponentCount - 1 do
    if Components[I] is TButton then
    begin
      TButton(Components[I]).Font.Color := ThText;
      TButton(Components[I]).Color := ThCard;
    end;
end;
procedure TIconStudioForm.FormShow(Sender: TObject);
begin
  if not FShownOnce then
  begin
    FShownOnce := True;
    ApplyScenario(FScenario);
  end;
end;

procedure TIconStudioForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (ssCtrl in Shift) and (Key = Ord('F')) then
  begin
    EditSearch.SetFocus;
    EditSearch.SelectAll;
    Key := 0;
    Exit;
  end;
  if Key = VK_ESCAPE then
  begin
    if (EditSearch.Text <> '') and (not FUpdating) then
    begin
      FUpdating := True;
      EditSearch.Text := '';
      FSearch := '';
      FUpdating := False;
      RefreshAll;
      SetMsg('已清空搜索（' + IntToStr(FVisibleCount) + ' 项）');
    end;
    Key := 0;
    Exit;
  end;
  if Shift = [] then
  begin
    if Key = Ord('T') then
    begin
      FDark := not FDark;
      ApplyTheme;
      RefreshAll;
      SetMsg('主题已切换：' + BoolToStr(FDark, '深色', '浅色') + '，按 T 切换');
      Key := 0;
      Exit;
    end;
  end;
  if (Shift = []) and (ActiveControl <> TWinControl(EditSearch)) then
  begin
    if Key = Ord('F') then
    begin
      if BtnFavorite.Enabled then BtnFavoriteClick(nil);
      Key := 0;
    end
    else if Key = Ord('C') then
    begin
      if BtnCopyPath.Enabled then BtnCopyPathClick(nil);
      Key := 0;
    end;
  end;
end;

procedure TIconStudioForm.EditSearchChange(Sender: TObject);
begin
  if FUpdating then Exit;
  FSearch := LowerCase(Trim(EditSearch.Text));
  RefreshAll;
  if FSearch = '' then
    SetMsg('已清空搜索（' + IntToStr(FVisibleCount) + ' 项）')
  else
    SetMsg('搜索：“' + FSearch + '”（' + IntToStr(FVisibleCount) + ' 项）');
end;

procedure TIconStudioForm.ComboFormatChange(Sender: TObject);
begin
  if FUpdating then Exit;
  case ComboFormat.ItemIndex of
    1: FFmtFilter := 'SVG';
    2: FFmtFilter := 'PNG';
    3: FFmtFilter := 'ICO';
  else
    FFmtFilter := '';
  end;
  RefreshAll;
  SetMsg('格式筛选：' + FormatLabel + '（' + IntToStr(FVisibleCount) + ' 项）');
end;

procedure TIconStudioForm.BtnFavOnlyClick(Sender: TObject);
begin
  FFavOnly := not FFavOnly;
  RefreshAll;
  if FFavOnly then
    SetMsg('收藏筛选：仅看收藏（' + IntToStr(FVisibleCount) + ' 项）')
  else
    SetMsg('收藏筛选：已关闭（' + IntToStr(FVisibleCount) + ' 项）');
end;

procedure TIconStudioForm.BtnSortClick(Sender: TObject);
begin
  FSortMode := (FSortMode + 1) mod 3;
  RefreshAll;
  SetMsg('排序方式：' + SortLabel);
end;

procedure TIconStudioForm.BtnClearClick(Sender: TObject);
begin
  FCatIdx := 0;
  FFmtFilter := '';
  FSearch := '';
  FFavOnly := False;
  FSortMode := 0;
  FUpdating := True;
  try
    EditSearch.Text := '';
    ComboFormat.ItemIndex := 0;
  finally
    FUpdating := False;
  end;
  RefreshAll;
  SetMsg('已清空筛选：显示全部 20 个资源');
end;

procedure TIconStudioForm.BtnResetClick(Sender: TObject);
begin
  FCatIdx := 0;
  FFmtFilter := '';
  FSearch := '';
  FFavOnly := False;
  FSortMode := 0;
  FPreviewSizeIdx := 0;
  SetDefaultFavs;
  FSelectedIdx := 0;
  FUpdating := True;
  try
    EditSearch.Text := '';
    ComboFormat.ItemIndex := 0;
  finally
    FUpdating := False;
  end;
  RefreshAll;
  SetMsg('已重置：20 个资源、收藏 3 项、分类/搜索/格式筛选全部恢复默认');
end;

procedure TIconStudioForm.ListBoxCatsClick(Sender: TObject);
begin
  if FUpdating then Exit;
  if (ListBoxCats.ItemIndex >= 0) and (ListBoxCats.ItemIndex <= 5) then
  begin
    FCatIdx := ListBoxCats.ItemIndex;
    RefreshAll;
    SetMsg('分类筛选：' + CatNameOf(FCatIdx) + '（' + IntToStr(FVisibleCount) + ' 项）');
  end;
end;

procedure TIconStudioForm.ListBoxCatsDrawItem(Control: TWinControl; Index: Integer;
  ARect: TRect; State: TOwnerDrawState);
var
  L: TListBox;
  IsSel: Boolean;
  Txt: string;
begin
  L := TListBox(Control);
  if (Index < 0) or (Index >= L.Items.Count) then Exit;
  IsSel := ListBoxCats.ItemIndex = Index;
  if odSelected in State then IsSel := True;
  L.Canvas.Brush.Style := bsSolid;
  if IsSel then
  begin
    L.Canvas.Brush.Color := ThSelBg;
    L.Canvas.Pen.Color := ThSelBg;
  end
  else
  begin
    L.Canvas.Brush.Color := ThPanel;
    L.Canvas.Pen.Color := ThPanel;
  end;
  L.Canvas.FillRect(ARect);
  Txt := L.Items[Index];
  L.Canvas.Font.Name := 'Microsoft YaHei';
  L.Canvas.Font.Height := -14;
  L.Canvas.Font.Color := ThText;
  if IsSel then
  begin
    L.Canvas.Font.Style := [fsBold];
    L.Canvas.Font.Color := ThAccent;
  end
  else
    L.Canvas.Font.Style := [];
  L.Canvas.TextOut(ARect.Left + 12, ARect.Top + 4, Txt);
end;

procedure TIconStudioForm.GridAssetsDrawCell(Sender: TObject; ACol, ARow: Integer;
  ARect: TRect; State: TGridDrawState);
var
  Idx, AssetIdx, CX, CY, TX, TY, TW: Integer;
  R, IconR: TRect;
  Bg, BorderCol: TColor;
  Txt: string;
begin
  with GridAssets.Canvas do
  begin
    Brush.Style := bsSolid;
    Brush.Color := ThGridBg;
    Pen.Style := psClear;
    FillRect(ARect);
    Pen.Style := psSolid;
    Brush.Style := bsClear;
  end;

  Idx := ARow * 4 + ACol;
  if (Idx < 0) or (Idx >= FVisibleCount) then Exit;
  AssetIdx := FVisible[Idx];

  R := Rect(ARect.Left + 6, ARect.Top + 5, ARect.Right - 6, ARect.Bottom - 5);
  if AssetIdx = FSelectedIdx then
  begin
    Bg := ThSelBg;
    BorderCol := ThAccent;
    GridAssets.Canvas.Pen.Width := 2;
  end
  else
  begin
    Bg := ThCard;
    BorderCol := ThBorder;
    GridAssets.Canvas.Pen.Width := 1;
  end;
  GridAssets.Canvas.Brush.Style := bsSolid;
  GridAssets.Canvas.Brush.Color := Bg;
  GridAssets.Canvas.Pen.Style := psSolid;
  GridAssets.Canvas.Pen.Color := BorderCol;
  GridAssets.Canvas.Rectangle(R);

  CX := (R.Left + R.Right) div 2;
  CY := R.Top + 34;
  IconR := Rect(CX - 27, CY - 27, CX + 27, CY + 27);
  GridAssets.Canvas.Brush.Color := MixColor(FAssets[AssetIdx].Color, 88);
  GridAssets.Canvas.Pen.Color := MixColor(FAssets[AssetIdx].Color, 62);
  GridAssets.Canvas.Pen.Width := 1;
  GridAssets.Canvas.Rectangle(IconR);
  DrawGlyph(GridAssets.Canvas, CX, CY, 18, FAssets[AssetIdx].Glyph, FAssets[AssetIdx].Color);

  GridAssets.Canvas.Brush.Style := bsClear;
  GridAssets.Canvas.Font.Name := 'Consolas';
  GridAssets.Canvas.Font.Height := -11;
  GridAssets.Canvas.Font.Style := [fsBold];
  GridAssets.Canvas.Font.Color := FAssets[AssetIdx].Color;
  GridAssets.Canvas.TextOut(R.Left + 8, R.Top + 5, FAssets[AssetIdx].Fmt);

  if FFav[AssetIdx] then
  begin
    GridAssets.Canvas.Font.Name := 'Microsoft YaHei';
    GridAssets.Canvas.Font.Height := -14;
    GridAssets.Canvas.Font.Style := [];
    GridAssets.Canvas.Font.Color := C3(217, 119, 6);
    GridAssets.Canvas.TextOut(R.Right - 20, R.Top + 3, '★');
  end;

  GridAssets.Canvas.Font.Name := 'Microsoft YaHei';
  GridAssets.Canvas.Font.Height := -13;
  GridAssets.Canvas.Font.Style := [fsBold];
  GridAssets.Canvas.Font.Color := ThText;
  Txt := FAssets[AssetIdx].CnName;
  TX := CX - (GridAssets.Canvas.TextWidth(Txt) div 2);
  TY := CY + 31;
  GridAssets.Canvas.TextOut(TX, TY, Txt);

  GridAssets.Canvas.Font.Height := -11;
  GridAssets.Canvas.Font.Style := [];
  GridAssets.Canvas.Font.Color := ThSub;
  Txt := FAssets[AssetIdx].Name;
  TW := GridAssets.Canvas.TextWidth(Txt);
  if TW > R.Width - 10 then
  begin
    GridAssets.Canvas.Font.Height := -10;
    TW := GridAssets.Canvas.TextWidth(Txt);
  end;
  TX := CX - (TW div 2);
  TY := CY + 49;
  GridAssets.Canvas.TextOut(TX, TY, Txt);
end;

procedure TIconStudioForm.GridAssetsMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow, Idx: Integer;
begin
  if Button <> mbLeft then Exit;
  GridAssets.MouseToCell(X, Y, ACol, ARow);
  if (ACol < 0) or (ACol > 3) or (ARow < 0) or (ARow > 4) then Exit;
  Idx := ARow * 4 + ACol;
  if (Idx >= 0) and (Idx < FVisibleCount) then
  begin
    FSelectedIdx := FVisible[Idx];
    RefreshAll;
    SetMsg('已选择资源：' + FAssets[FSelectedIdx].CnName + ' / ' + FAssets[FSelectedIdx].Name);
  end;
end;

procedure TIconStudioForm.BtnFavoriteClick(Sender: TObject);
var
  Idx: Integer;
  Act: string;
begin
  Idx := FSelectedIdx;
  if Idx < 0 then Exit;
  if FFav[Idx] then
  begin
    FFav[Idx] := False;
    Act := '已取消收藏';
  end
  else
  begin
    FFav[Idx] := True;
    Act := '已收藏';
  end;
  RefreshAll;
  SetMsg(Act + '「' + FAssets[Idx].CnName + ' / ' + FAssets[Idx].Name + '」· 当前收藏 ' + IntToStr(FavCount) + ' 项');
end;

procedure TIconStudioForm.BtnCopyPathClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FSelectedIdx;
  if Idx < 0 then Exit;
  try
    Clipboard.AsText := FAssets[Idx].Path;
    SetMsg('已复制路径：' + FAssets[Idx].Path + '（剪贴板）');
  except
    on E: Exception do
      SetMsg('复制路径失败：' + E.Message);
  end;
end;

procedure TIconStudioForm.BtnCycleSizeClick(Sender: TObject);
begin
  FPreviewSizeIdx := (FPreviewSizeIdx + 1) mod 3;
  RefreshAll;
  SetMsg('预览尺寸已切换：' + IntToStr(PreviewPx) + ' px');
end;

procedure TIconStudioForm.PaintLargePaint(Sender: TObject);
var
  Idx, CX, CY, SQ, S, I, W, H: Integer;
  Tint, BorderCol: TColor;
  Txt: string;
begin
  W := PaintBoxLarge.ClientWidth;
  H := PaintBoxLarge.ClientHeight;
  with PaintBoxLarge.Canvas do
  begin
    Brush.Style := bsSolid;
    Brush.Color := ThPreviewBg;
    Pen.Style := psSolid;
    Pen.Color := ThBorder;
    Pen.Width := 1;
    FillRect(Rect(0, 0, W, H));
    Pen.Color := ThLine;
    for I := 1 to 5 do
    begin
      MoveTo(W * I div 6, 0);
      LineTo(W * I div 6, H);
      MoveTo(0, H * I div 6);
      LineTo(W, H * I div 6);
    end;
    Pen.Color := ThBorder;
    Rectangle(0, 0, W, H);

    Idx := FSelectedIdx;
    if Idx < 0 then
    begin
      Brush.Style := bsClear;
      Font.Name := 'Microsoft YaHei';
      Font.Height := -15;
      Font.Style := [fsBold];
      Font.Color := ThSub;
      Txt := '未选择资源';
      TextOut((W - TextWidth(Txt)) div 2, (H - 22) div 2, Txt);
      Exit;
    end;

    CX := W div 2;
    CY := H div 2 - 2;
    SQ := 128;
    Tint := MixColor(FAssets[Idx].Color, 90);
    BorderCol := MixColor(FAssets[Idx].Color, 55);
    Brush.Style := bsSolid;
    Brush.Color := ThCard;
    Pen.Style := psSolid;
    Pen.Color := ThBorder;
    Pen.Width := 1;
    Rectangle(CX - SQ div 2, CY - SQ div 2, CX + SQ div 2, CY + SQ div 2);

    Brush.Color := Tint;
    Pen.Color := BorderCol;
    Rectangle(CX - 46, CY - 46, CX + 46, CY + 46);
    case FPreviewSizeIdx of
      1: S := 34;
      2: S := 46;
    else
      S := 22;
    end;
    DrawGlyph(PaintBoxLarge.Canvas, CX, CY, S, FAssets[Idx].Glyph, FAssets[Idx].Color);

    Brush.Style := bsClear;
    Font.Name := 'Consolas';
    Font.Height := -12;
    Font.Style := [fsBold];
    Font.Color := FAssets[Idx].Color;
    TextOut(10, 8, FAssets[Idx].Fmt);

    Font.Name := 'Microsoft YaHei';
    Font.Height := -11;
    Font.Style := [];
    Font.Color := ThSub;
    Txt := IntToStr(PreviewPx) + ' px';
    TextOut(W - TextWidth(Txt) - 10, 8, Txt);
  end;
end;

end.

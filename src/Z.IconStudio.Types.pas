{ Z-IconStudio shared types and built-in Z icon library metadata }
unit Z.IconStudio.Types;

{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

const
  IconStudioVersion = '2.3.0';

type
  TIconAsset = record
    Name: string;
    CnName: string;
    Category: string;
    Fmt: string;
    SizeText: string;
    Tags: string;
    Path: string;
    Desc: string;
    ColorR: Byte;
    ColorG: Byte;
    ColorB: Byte;
  end;
  TIconAssetArray = array of TIconAsset;

function JsonEscape(const S: string): string;
function BoolJson(B: Boolean): string;
function BuiltInCatalog: TIconAssetArray;
function UsageForCategory(const Cat: string): string;

implementation

uses SysUtils;

function JsonEscape(const S: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    case C of
      '"': Result := Result + '\"';
      '\': Result := Result + '\\';
      #8: Result := Result + '\b';
      #9: Result := Result + '\t';
      #10: Result := Result + '\n';
      #12: Result := Result + '\f';
      #13: Result := Result + '\r';
    else
      if Ord(C) < 32 then
        Result := Result + '\u' + IntToHex(Ord(C), 4)
      else
        Result := Result + C;
    end;
  end;
end;

function BoolJson(B: Boolean): string;
begin
  if B then Result := 'true' else Result := 'false';
end;

function UsageForCategory(const Cat: string): string;
begin
  if Cat = '导航' then Result := '导航栏、面包屑与侧边菜单。'
  else if Cat = '操作' then Result := '工具栏、列表行操作与右键菜单。'
  else if Cat = '状态' then Result := '表单校验、通知条与结果页。'
  else if Cat = '媒体' then Result := '空状态、媒体库与上传入口。'
  else if Cat = '品牌' then Result := '登录页、启动页与品牌标识位。'
  else Result := '通用界面场景。';
end;

procedure AddAsset(var A: TIconAssetArray; const AName, ACnName, ACategory, AFmt,
  ASize, ATags, APath, ADesc: string; AR, AG, AB: Byte);
var
  N: Integer;
begin
  N := Length(A);
  SetLength(A, N + 1);
  A[N].Name := AName;
  A[N].CnName := ACnName;
  A[N].Category := ACategory;
  A[N].Fmt := AFmt;
  A[N].SizeText := ASize;
  A[N].Tags := ATags;
  A[N].Path := APath;
  A[N].Desc := ADesc;
  A[N].ColorR := AR;
  A[N].ColorG := AG;
  A[N].ColorB := AB;
end;

function BuiltInCatalog: TIconAssetArray;
begin
  Result := nil;
  AddAsset(Result, 'home', '首页', '导航', 'SVG', '24 × 24', '主页,导航,房子',
    'assets/nav/home.svg', '返回首页的通用入口图标。', 37, 99, 235);
  AddAsset(Result, 'search', '搜索', '导航', 'PNG', '24 × 24', '查找,放大镜,筛选',
    'assets/nav/search.png', '全局搜索与顶部筛选输入框。', 59, 130, 246);
  AddAsset(Result, 'menu', '菜单', '导航', 'ICO', '24 × 24', '汉堡,导航,折叠',
    'assets/nav/menu.ico', '移动端与侧栏导航展开入口。', 71, 85, 105);
  AddAsset(Result, 'arrow-left', '返回', '导航', 'SVG', '24 × 24', '左箭头,返回,上一步',
    'assets/nav/arrow-left.svg', '返回上一级页面或上一步操作。', 14, 116, 144);
  AddAsset(Result, 'arrow-right', '前进', '导航', 'SVG', '24 × 24', '右箭头,前进,下一步',
    'assets/nav/arrow-right.svg', '前进到下一步或下一项。', 14, 116, 144);
  AddAsset(Result, 'plus', '新增', '操作', 'SVG', '24 × 24', '添加,新建,加号',
    'assets/action/plus.svg', '新建条目或打开创建面板。', 22, 163, 74);
  AddAsset(Result, 'edit', '编辑', '操作', 'SVG', '24 × 24', '修改,铅笔,重命名',
    'assets/action/edit.svg', '编辑当前选中的资源或记录。', 37, 99, 235);
  AddAsset(Result, 'trash', '删除', '操作', 'PNG', '24 × 24', '移除,回收站,清空',
    'assets/action/trash.png', '删除当前选中项或清空列表。', 220, 38, 38);
  AddAsset(Result, 'save', '保存', '操作', 'SVG', '24 × 24', '存储,磁盘,写入',
    'assets/action/save.svg', '保存当前更改到本地存储。', 37, 99, 235);
  AddAsset(Result, 'copy', '复制', '操作', 'SVG', '24 × 24', '拷贝,剪贴板,副本',
    'assets/action/copy.svg', '复制路径或创建资源副本。', 79, 70, 229);
  AddAsset(Result, 'download', '下载', '操作', 'PNG', '24 × 24', '导出,向下箭头,拉取',
    'assets/action/download.png', '下载或导出当前图标资源。', 14, 165, 233);
  AddAsset(Result, 'check', '成功', '状态', 'SVG', '24 × 24', '通过,勾选,完成',
    'assets/status/check.svg', '操作成功与校验通过状态。', 22, 163, 74);
  AddAsset(Result, 'close', '关闭', '状态', 'SVG', '24 × 24', '错误,失败,叉号',
    'assets/status/close.svg', '关闭弹层或表示操作失败。', 220, 38, 38);
  AddAsset(Result, 'info', '信息', '状态', 'SVG', '24 × 24', '提示,关于,说明',
    'assets/status/info.svg', '信息提示与字段说明。', 37, 99, 235);
  AddAsset(Result, 'warning', '警告', '状态', 'PNG', '24 × 24', '警示,风险,感叹号',
    'assets/status/warning.png', '风险提示与需要确认的操作。', 217, 119, 6);
  AddAsset(Result, 'image', '图片', '媒体', 'SVG', '48 × 48', '图像,相册,媒体',
    'assets/media/image.svg', '图片资源与媒体占位图。', 124, 58, 237);
  AddAsset(Result, 'camera', '相机', '媒体', 'PNG', '48 × 48', '拍照,镜头,采集',
    'assets/media/camera.png', '截图与相机采集入口。', 13, 148, 136);
  AddAsset(Result, 'folder', '文件夹', '媒体', 'SVG', '24 × 24', '目录,文件,归档',
    'assets/media/folder.svg', '目录、文件与归档入口。', 202, 138, 4);
  AddAsset(Result, 'logo-mark', '品牌标识', '品牌', 'ICO', '48 × 48', 'logo,品牌,标识',
    'assets/brand/logo-mark.ico', 'Z 系设计系统品牌主标识。', 147, 51, 234);
  AddAsset(Result, 'avatar', '用户头像', '品牌', 'ICO', '48 × 48', '用户,头像,个人中心',
    'assets/brand/avatar.ico', '用户头像与个人中心入口。', 219, 39, 119);
end;

end.


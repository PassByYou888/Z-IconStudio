# CLI · ziconstudio-cli 2.0

全部命令输出 UTF-8 JSON（可加 `--json`）。15 个命令：`capabilities`、`list`、`search`、`scan`、`inspect`、`export`、`selfcheck`、`info`、`convert`、`resize`、`crop`、`compile-ico`、`extract-ico`、`batch`、`icon-set`。

## 基础与目录

- `ziconstudio-cli capabilities --json`：版本 2.0.0、读写格式、扫描扩展名、features、launchOptions、cliCommands(15)、mcpTools(15)。
- `ziconstudio-cli list --category=导航 --format=SVG --json`：内置 20 图标筛选。
- `ziconstudio-cli search arrow --json`：内置图标搜索。
- `ziconstudio-cli scan <目录> --json`：递归扫描外部目录，返回 name/category/format/kind/width/height/bytes/path。
- `ziconstudio-cli inspect <内置名或文件> --json`：内置资产或外部文件详情（外部文件含 width/height/layers/layerText/hasAlpha/kind）。
- `ziconstudio-cli export <catalog.json> --json`：导出内置目录。
- `ziconstudio-cli selfcheck --json`：能力/目录/扫描/图像 PNG-ICO 管线自检。

## 图像处理

- `ziconstudio-cli info <文件> --json`：返回 `{ok, info:{path,name,format,kind,bytes,width,height,hasAlpha,layers,layerText,writable}}`。
- `ziconstudio-cli convert <src> <dst> --format=jpg --quality=92 [--max-width=N --max-height=N] --json`。
- `ziconstudio-cli resize <src> <dst> --width=64 --height=64 --mode=bilinear --json`（mode：bilinear 或 nearest）。
- `ziconstudio-cli crop <src> <dst> --x=0 --y=0 --width=128 --height=128 --json`。
- `ziconstudio-cli compile-ico <src> <dst> --sizes=16,24,32,48,64,128,256 --fit=fit --json`（fit：fit/stretch/crop；也支持位置参数）。
- `ziconstudio-cli extract-ico <ico> --out=<目录> --json`：按帧导出 PNG。
- `ziconstudio-cli batch <目录> --out=<目录> --format=PNG --quality=92 --json`：递归批量转换。
- `ziconstudio-cli icon-set <src> --out=<目录> --name=app --json`：生成 ICO + 16/24/32/48/64/128/256/512 PNG。

## 读写格式与错误

- 读取：ICO、PNG、JPG/JPEG、BMP、GIF、TGA、TIF/TIFF（SVG 仅元数据）；写出：ICO、PNG、JPG、BMP、TGA、TIFF。
- 常见错误码：400（参数缺失/非法尺寸）、404（文件不存在）、415（不支持的格式）、500（读写失败）。

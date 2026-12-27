# 产品定义 · Z-IconStudio 2.1

## 一句话定义

Z-IconStudio 是面向 Z 系 APP / UI 开发的**图标·图像·视频工作台**：指定一个目录就能浏览成百上千个图标、常用图片与演示视频，直接编辑、转换、编译多尺寸 ICO 并提取图层；同时作为 Z 系工具体系的一员，通过 LingoFuse 接口串联 PaintFE（图片深度精修）、Z-Shotcut-LF（视频剪辑）与 Z-MediaStudio（视频播放），并通过 CLI 与 MCP 把同一套能力暴露给脚本和智能体。

## 目标用户与真实问题

- 桌面应用 / 游戏 / 工具开发者：`APP` 发布前需要准备多尺寸 `.ico`、多种格式图片和演示视频截图/预览，希望在一个工具里完成浏览、编辑、转换和编译。
- UI 工程师：需要快速在真实素材目录里按格式、分组、关键词定位图标/图像/视频，查看尺寸、透明通道、图层或视频属性，并一键交给精修或剪辑工具。
- Agent / 自动化脚本：需要批量转换、编译 ICO、读取图像元数据、调用外部编辑器精修/剪辑/播放，不想安装庞大的额外依赖。

## 核心能力（v2.1.0）

- **目录浏览**：`--path` / `--file` / 打开目录 / 刷新；扫描 16 类扩展名（9 类图标/图像含 SVG 元数据 + 7 类视频 MP4/M4V/MKV/MOV/AVI/WEBM/WMV），最多 2000 个、递归 8 层，按子目录自动分组。
- **专业工作台 UI**：轻量浅色 / 深色双主题、目录分组侧栏、真实缩略图网格（64/96/128 px，视频卡显示 ▶ 占位）、检查器、收藏、搜索、格式筛选、4 种排序、空态引导。
- **图像编辑器**：缩放（双线性）、裁剪、旋转 90°、水平/垂直翻转、亮度/对比度、灰度、8 步撤销、重置、另存为 PNG/JPG/BMP/TGA/TIFF/ICO。
- **ICO 编译器**：勾选 16/24/32/48/64/128/256，fit / stretch / crop 三种非正方形适配；输出标准多图层 ICO；支持 ICO 图层一键提取 PNG。
- **格式转换与批量**：单张转换（可选 JPG 质量与最大宽高）、整目录递归批量转换（自动跳过视频）、图标集（ICO + 16…512 PNG）。
- **Z 系双编辑体系与工具体系联动**：
  - **PaintFE-LF 精修**：宿主返回协议，精修结果自动另存新文件，取消不改原图；适合图标细节/抠图/重绘后的深度处理。
  - **Z-Shotcut-LF 视频剪辑**：独立桥接程序 `ziconstudio-shotcut-bridge.exe` 调 LingoFuse 客户端，剪辑导出新 MP4/MLT 且保留原视频。
  - **Z-MediaStudio 播放**：双击视频或点播放按钮，以 `--play=<绝对路径>` 拉起播放器。
- **CLI 19 命令 + MCP 19 工具**：全部输出 UTF-8 JSON，与 GUI 共享 `Z.IconStudio.Imaging` / `Z.IconStudio.Service` 服务层；新增 `integrations`、`paintfe-edit`、`shotcut-edit`、`play-video` 及 4 个对应 MCP 工具。

## 明确不做

- 不做矢量绘图 / SVG 栅格化渲染（SVG 仅登记元数据）。
- 不内嵌视频解码/渲染引擎，视频播放与剪辑分别交给 Z-MediaStudio 与 Z-Shotcut-LF，通过 LingoFuse / 宿主协议对接。
- 不做在线素材商店、账号同步与云端存储；收藏仅在当前会话生效。
- 不做超大目录分页数据库（当前上限 2000 个/目录、递归 8 层）。

## 验收口径

- 全量构建 4 个工程通过（UI / CLI / MCP / Shotcut 桥接）。
- CLI selfcheck 包含 `imaging_png_ico_pipeline` 与 `integration_status_contract`；冒烟 37 项 PASS（含假 PaintFE 成功/取消、假 MediaStudio `--play` 参数、Shotcut 桥接前置校验与 MCP 集成工具）。
- 实机 10 张单窗口截图通过 P0（仅目标窗口客户区、无桌面/任务栏/豆包/系统信息）。
- 打包 `Z-IconStudio-2.1.0-win64.zip`（4 个 exe + 4 个 LingoFuse DLL + 视频样例 + 10 张截图），双平台 Release、Z-UpdateCenter 索引与 zpascal.net 透明推送闭环。
- 已知边界：本机无 shotcut.exe，真实剪辑链路未端到端实测；真实 PaintFE 交互未自动化；Z-MediaStudio 3.1.0 官方发布版尚无 `--play`，本仓库相关说明以源码改动为准。
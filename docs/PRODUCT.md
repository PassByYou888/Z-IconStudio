# 产品定义 · Z-IconStudio 2.3.0

## 一句话定义

Z-IconStudio 是面向 Z 系 APP / UI 开发的**图标编辑器 · 图标·图像·视频工作台**：指定一个目录就能浏览成百上千个图标、常用图片与演示视频，还能接入本地 **zSD Studio（SD.Cpp Studio / stable-diffusion.cpp）** 用提示词生成纯黑底单体图标并自动色键转透明，直接编辑、精修、转换、编译多尺寸 ICO 并提取图层；同时作为 Z 系工具体系的一员，通过 LingoFuse 接口串联 zSD Studio、PaintFE（图片深度精修）、Z-Shotcut-LF（视频剪辑）与 Z-MediaStudio（视频播放），并通过 CLI 与 MCP 把同一套能力暴露给脚本和智能体。

## 目标用户与真实问题

- 桌面应用 / 游戏 / 工具开发者：`APP` 发布前需要准备多尺寸 `.ico`、多种格式图片和演示视频截图/预览；还需要快速产出风格统一的透明底应用图标，希望在一个工具里完成 AI 生成/黑底转透明、浏览、编辑、转换和编译。
- UI 工程师：需要快速在真实素材目录里按格式、分组、关键词定位图标/图像/视频，查看尺寸、透明通道、图层或视频属性，并一键交给精修或剪辑工具。
- Agent / 自动化脚本：需要批量转换、编译 ICO、AI 生成透明图标、黑底转透明、读取图像元数据、调用外部编辑器精修/剪辑/播放，不想安装庞大的额外依赖，也不使用豆包图像模型。

## 核心能力（v2.3.0）

- **目录浏览**：`--path` / `--file` / 打开目录 / 刷新；扫描 16 类扩展名（9 类图标/图像含 SVG 元数据 + 7 类视频 MP4/M4V/MKV/MOV/AVI/WEBM/WMV），最多 2000 个、递归 8 层，按子目录自动分组。
- **专业工作台 UI**：轻量浅色 / 深色双主题、目录分组侧栏、真实缩略图网格（64/96/128 px，视频卡显示 ▶ 占位）、检查器、收藏、搜索、格式筛选、4 种排序、空态引导；操作区两列 7 行 14 按钮。
- **图标/小图智能分类（v2.3 核心新增）**：主界面「▦ 智能分类」对当前目录位图批量运行纯算法快速分类（19 维视觉特征 + 规则/最近原型，毫秒级），输出角色（线稿/彩色图标、横幅/宽图、照片/浅色图等）、风格（线稿、扁平彩色、渐变/丰富、像素/玻璃/霓虹/3D 等）、置信度、主色与灰区标记；灰区或选中项可点「✨ AI 精分」调用本地 Z-AgentHub 视觉 LLM 做精细语义分类（subject/tags/style/confidence/reason），失败时保留算法结果。结果缓存并在卡片第三行与检查器中展示；CLI `classify` 与 MCP `iconstudio_classify` 同步提供。
- **AI 生成图标（v2.2 核心新增）**：通过本地 zSD Studio HTTP API 生成图标。提示词强制纯黑背景 `#000000`、单体居中、无文字/阴影/发光/边框；默认模型 `z-image-turbo`（真实 GPU 实测纯黑底最稳），512×512、8 步、CFG 1.0；生成后自动色键转透明（默认边缘连通模式保护内部暗色，柔边还原 + 去黑边），可定尺 256/128/64。支持后台线程异步生成、错误码反馈、保留黑底母版。
- **黑底转透明工具**：`chroma-key` / MCP `iconstudio_chroma_key` / 主界面「◧ 黑底转透明」，支持全局或边缘连通模式、容差/柔边/颜色去污。
- **图像编辑器**：缩放（双线性）、裁剪、旋转 90°、水平/垂直翻转、亮度/对比度、灰度、8 步撤销、重置、另存为 PNG/JPG/BMP/TGA/TIFF/ICO。
- **ICO 编译器**：勾选 16/24/32/48/64/128/256，fit / stretch / crop 三种非正方形适配；输出标准多图层 ICO；支持 ICO 图层一键提取 PNG。
- **格式转换与批量**：独立模态对话框 `TFormatConvertForm`（`Z.IconStudio.FormatConvertForm.lfm/.pas`，1040×760 `bsDialog`）支持转出/转入双方向、目标格式/质量、复选框批量源文件、添加文件/目录、全选/全不选、输出目录浏览、同名自动 `_converted` 不覆盖、逐条结果与统计；转换完成后主界面自动刷新并定位输出。另有 CLI 单张转换（JPG 质量与最大宽高）与整目录递归批量转换（自动跳过视频）、图标集（ICO + 16…512 PNG）。
- **Z 系双编辑体系与工具体系联动**：
  - **zSD Studio AI 生图**：`Z.IconStudio.SDStudio.pas` 纯 FCL 实现 HTTP 异步任务、轮询、下载、自动拉起 `zSDStudio.exe --api-only` 与模型目录探测；Windows 下用 `CreateProcessW` 脱离启动，不阻塞调用方管道。
  - **PaintFE-LF 精修**：宿主返回协议，精修结果自动另存新文件，取消不改原图；适合对 AI 生成或现有图标继续深度精修。
  - **Z-Shotcut-LF 视频剪辑**：独立桥接程序 `ziconstudio-shotcut-bridge.exe` 调 LingoFuse 客户端，剪辑导出新 MP4/MLT 且保留原视频。
  - **Z-MediaStudio 播放**：双击视频或点播放按钮，以 `--play=<绝对路径>` 拉起播放器。
- **CLI 23 命令 + MCP 23 工具**：全部输出 UTF-8 JSON，与 GUI 共享 `Z.IconStudio.Imaging` / `Z.IconStudio.SDStudio` / `Z.IconStudio.Classify` / `Z.IconStudio.Service` 服务层；新增 `classify` 及对应 MCP 工具 `iconstudio_classify`。

## 明确不做

- 不做矢量绘图 / SVG 栅格化渲染（SVG 仅登记元数据）。
- 不使用豆包图像模型生成图片；AI 生图只对接本地 zSD Studio / stable-diffusion.cpp。
- 不内嵌 SD 推理引擎或视频解码/渲染引擎：生图交给 zSD Studio，视频播放与剪辑分别交给 Z-MediaStudio 与 Z-Shotcut-LF，通过 HTTP / LingoFuse / 宿主协议对接。
- 不做在线素材商店、账号同步与云端存储；收藏仅在当前会话生效。
- 不做超大目录分页数据库（当前上限 2000 个/目录、递归 8 层）。

## 验收口径

- 全量构建 4 个工程通过（UI / CLI / MCP / Shotcut 桥接）。
- CLI selfcheck 包含能力/目录/扫描/图像 PNG-ICO 管线/集成状态契约/zSD 契约/色键契约/图标分类规则契约共 8 项；冒烟 **64 项 PASS**（含假 zSD HTTP 成功/鉴权 401/带 token/失败 job/服务不可用、提示词与请求体校验、色键 global/edge 像素 alpha 校验、拒绝非 PNG、MCP 23 工具、分类 CLI 目录/单图与 MCP 分类、缩略图缓存失效/卡片缩放适配 2 项契约）。
- 分类跨平台：核心库 `Z.Learn.IconClassify.pas` 在 Windows FPC 3.2.2、Windows Delphi 37.0、Linux FPC 3.2.2 x86_64 上真实编译通过并探针实测；无外部算法库依赖，只基于纯 Pascal 19 维视觉特征实现。
- 本地 LLM 分类实测：31 个样例位图全量 LLM 精分（`--deep --mode=all`）31/31 成功、失败 0、约 30.7 秒；默认灰区模式仅 1 项灰区触发 LLM、31 项约 1.6 秒；单图精分约 1.21 秒；GUI 真实点击与公开演示见 [verification](verification.md)。
- 真实 GPU 端到端（GPU / CUDA）：`z-image-turbo` 512×512 8 步生成纯黑底彩色机器人图标（约 11–21 秒，首次加载模型约 60–76 秒），`edge` 色键输出 256×256 透明 PNG，背景 corner alpha=0、深色面部 alpha=255；真实 GUI 自动化对话框生成并落盘成功。
- 实机 **22 张**单窗口截图 + 1 段演示 GIF 通过 P0（仅目标窗口客户区、无桌面/任务栏/豆包/系统信息）；分类新增 17–20 四张（浅色 AI 精分成功、深色 AI 精分成功、1600×900 宽屏、最小窗口约束），2026-12-29 再增 `21_classify_banner_llm_light.png`（灰区横幅 LLM 精分结果）、`22_gpu_backend_status.png`（本地 GPU 后端运行状态快照）与 `zicon-llm-classify-demo.gif`（5 帧演示）。
- 打包 `Z-IconStudio-2.3.0-win64.zip`（4 个 exe + 4 个 LingoFuse DLL + 视频样例 + 测试夹具 + 分类核心库 + 20 张截图；发布包为当时打包基线，仓库截图目录按 22 张 + GIF 持续更新），双平台 Release、Z-UpdateCenter 索引与 zpascal.net 透明推送闭环。
- 已知边界：本机无 shotcut.exe，真实剪辑链路未端到端实测；真实 PaintFE 交互未自动化；Z-MediaStudio 3.1.0 官方发布版尚无 `--play`，本仓库相关说明以源码改动为准；zSD Studio 为外部依赖，发布包不内嵌其 exe 与模型权重；默认模型 `z-image-turbo` 的纯黑背景遵循度最佳，`sd-turbo` 等模型不保证严格纯黑底。

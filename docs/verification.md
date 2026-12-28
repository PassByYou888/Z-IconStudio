# 验证记录 · Z-IconStudio 2.3.0（2026-12-28）

## 构建与冒烟

- `pmmake.exe pmmake.pms --build --mode=Release`：`projects=4 failed=0 warnings=0` / `builds=4 buildfailed=0`（Release，Windows x64）。
- `scripts/smoke_test.ps1`：**64 项全部 PASS**（`ALL SMOKE TESTS PASS`），CLI/MCP 为 23 命令 / 23 工具，`capabilities` 版本 2.3.0，`selfcheck` 8 项；新增 CLI 目录/单图 `classify` 与 MCP `iconstudio_classify` 3 项断言。

## 分类能力验证（v2.3）

- 算法分类：`examples/sample-icons` 31 个位图全部成功分类（30 个 `color_tile`、1 个 banner；算法判定 banner 的宽图进入灰区，供 LLM 精分）；单图 `app/zeditor.png` 返回 `role=color_tile`、`confidence=0.9`。
- 真实 LLM 精分（本机 Z-AgentHub 经局域网转发到 GUI 测试环境）：`banner-gradient.jpg` 返回 `role=banner`、`style=photo_banner`、`subject=渐变背景`、`tags=渐变,线条,背景,抽象`、`source=llm-qwen3vl`、`confidence=0.95`；GUI 状态栏「AI 精分完成：渐变背景 · 横幅/宽图 / 照片/渐变横幅 · 95% · AI 精分」。
- 失败兜底：Z-AgentHub 不可达时 GUI 状态栏显示 `AI 精分失败：llm_request_failed: ...`，算法结果、卡片第三行与缓存保持不变。
- 跨平台双编译器：`Z.Learn.IconClassify.pas` 在 Windows FPC 3.2.2 与 Windows Delphi 37.0 探针均编译运行通过（输出 `ui_glyph|line_art|0.97`）；Linux 环境使用本地 Debian 13.5 + FPC 3.2.2 x86_64-linux 真实编译生成 ELF 64-bit x86-64 并运行探针，输出 `PROBE1 role=ui_glyph style=line_art conf=0.97 needLLM=FALSE`、`PROBE2 role=color_tile style=gradient_or_rich conf=0.78 needLLM=TRUE`、`FEATURE_COUNT=19`、`ZIC_LINUX_PROBE_OK`；源文件 sha256 `8128a96957efe7d9189364b3da7bddbe1dfa8007534c9ed5c91f57f82d8e6908`。
- MCP 端到端：`initialize` → `tools/list`（23 工具）→ `tools/call iconstudio_classify` 返回 `ok:true` 且含 `role/style/subject/tags/source`；`selfcheck` 通过 8 项。
- GUI 实机点击与截图：启动 `bin\ziconstudio.exe`，真实点击「▦ 智能分类」状态栏显示已分类 31 个、灰区 1 个、失败 0 个；真实点击「✨ AI 精分」成功并在卡片第三行显示 `横向 · 渐变背景 · 95% AI`；浅色/深色主题、1600×900 宽屏、最小窗口 1216×819 均检查无溢出，保存新截图 `17_classify_ai_light.png`、`18_classify_ai_dark.png`、`19_classify_wide_dark.png`、`20_classify_min_dark.png`（共 20 张）。
- 依赖边界：无外部算法库依赖，仅基于纯 Pascal 19 维特征实现；分类核心库无 CoreLibrary 依赖。

### 本地 LLM 分类全量复测（2026-12-29）

- 环境：本地 Z-AgentHub GPU 后端启用，视觉模型 `qwen3-vl-4b-instruct` 与 SD.cpp 图像后端均就绪；测试仅调用本地推理服务，不调用云端模型。
- 单图精分（`classify banner-gradient.jpg --deep --mode=all`）：返回 `exit=0`，端到端约 1.21 秒（内部 `elapsedMs=1109`），`aiApplied=true`、`aiError=""`；结果 `role=banner`、`style=photo_banner`、`subject=渐变背景`、`tags=渐变,线条,背景,抽象`、`source=llm-qwen3vl`、`confidence=0.95`、`reason=宽幅渐变背景带虚线`。
- 全量 LLM 精分（31 个样例位图，覆盖 ICO/PNG/JPG/TGA/TIFF/BMP/GIF，`--deep --mode=all`）：`exit=0`，`total=31`、`algorithmClassified=31`、`grayZone=1`、`llmRefined=31`、`llmFailed=0`，`elapsedMs=30735`（约 30.7 秒，平均约 1 秒/图）；31 项 `source` 均为 `llm-qwen3vl`，主体示例：`zecloud.png → 云朵`、`zetimer.png → 播放按钮`、`home.png → 房屋`、`search.png → 放大镜`、`legacy-tiff.tiff → 下载图标`、`favorite.png → 五角星`、`zegallery.png → 照片图标`。
- 灰区模式（`--deep --mode=gray`）：`exit=0`，总耗时约 1.6 秒；`total=31`、`grayZone=1`、`llmRefined=1`、`llmFailed=0`，仅 `banner-gradient.jpg` 触发 LLM，其余 30 项走纯算法。
- GUI 实机复测：清空分类缓存后载入 31 个样例，真实点击「▦ 智能分类」→ 状态栏“智能分类完成：31 个已分类，灰区 1 个，失败 0 个”；点击「✨ AI 精分」作用于选中的 `legacy-tga` → “AI 精分完成：五角星 · 彩色图标 / 单色线稿 · 98% · AI 精分 · 应用图标,红色,白色,星形”；搜索并选中灰区横幅样本 `banner-gradient.jpg` 后再次点击「✨ AI 精分」→ “AI 精分完成：渐变背景 · 横幅/宽图 / 照片/渐变横幅 · 98% · AI 精分 · 渐变,线条,背景,抽象”。界面截图与 5 帧演示 GIF 已发布至项目页 <https://zpascal.net/project.html?id=z-iconstudio>，仓库内归档为 `assets/screenshots/21_classify_banner_llm_light.png`、`assets/screenshots/22_gpu_backend_status.png` 与 `assets/screenshots/zicon-llm-classify-demo.gif`。
- 质量观察（非阻断）：31 项 `style` 均落到 `line_art`（提示词示例存在风格偏置）；个别同源大小图主体识别不一致（如 `bell.png` 与 `bell_64.png`、`zeditor.png` 与 `zeditor_64.png`、`settings*.png` 被识别为太阳图标）；后续可优化提示词与样本约束，并补充更大规模图标集和离线批处理基准。

---

# 验证记录 · Z-IconStudio 2.2.3（2026-12-28）

## 构建与冒烟

- `pmmake.exe pmmake.pms --build --rebuild`：`projects=4 failed=0 warnings=0` / `builds=4 buildfailed=0`（Release，Windows x64）。
- `scripts/smoke_test.ps1`：**61 项全部 PASS**（`ALL SMOKE TESTS PASS`），CLI/MCP 仍为 22 命令 / 22 工具，`capabilities` 版本 2.2.3；新增缩略图档位切换清除旧缓存、卡片绘制 `StretchDraw` 等比适配 2 项契约检查。
- `scripts/capture_screenshots.ps1`：**16 张** P0 单窗口截图全部重拍成功。

## 列表卡片图标适配实机验证（Win32 探针 + 真实鼠标点击）

- 缺陷复现（修复前）：1360×880 浅色主界面 `--path=examples\sample-icons --scenario=1`，初始 96 px 缓存已生成；真实点击「⇄ 缩略图：96 px」两次（96 → 128 → 64），界面到 64 px 档位时卡片预览框只有 72×72，但图标仍按 96 px 旧缓存绘制，明显越出预览框、顶到卡片上边缘并挤压文件名区域。
- 根因：`BtnCycleSizeClick` 只更新 `FThumbSizeIdx` 与网格行列，没有清空 `FThumbs` 缓存；`GetThumb` 命中旧尺寸位图直接返回，档位缩小时缩略图大于卡片预览框。
- 修复：`BtnCycleSizeClick` 切换档位后 `FreeThumbs` + `SetLength(FThumbs, Length(FItems))` 重建缓存；`GridAssetsDrawCell` 增加防御分支，缩略图任一边大于 `Box` 时按 `Min(Box/W, Box/H)` 等比缩放后居中 `StretchDraw` 到预览框内。
- 修复后回归：同一 1360×880 浅色环境连续真实点击「⇄ 缩略图」三次走完 96 → 128 → 64 → 96 三档循环并逐档截图目检：128 px 档 3 列大图完整落在卡片预览框内；64 px 档 5 列小图与 `banner-gradient` 宽图均完整落在 72×72 预览框内，无越界、无重叠、无残影；96 px 档恢复 4 列布局一致。

---

# 验证记录 · Z-IconStudio 2.2.2（2026-12-28）

## 构建与冒烟

- `pmmake.exe pmmake.pms --build --rebuild`：`projects=4 failed=0 warnings=0` / `builds=4 buildfailed=0`（Release，Windows x64）。
- `scripts/smoke_test.ps1`：**59 项全部 PASS**（`ALL SMOKE TESTS PASS`），CLI/MCP 仍为 22 命令 / 22 工具，`capabilities` 版本 2.2.2；新增 2 项格式转换独立 `.lfm + .pas` 窗体与主界面入口/输出定位契约检查。
- `scripts/capture_screenshots.ps1`：**16 张** P0 单窗口截图全部重拍成功（新增 `15_format_convert_light.png`、`16_format_convert_dark.png`）。

## 格式转换独立对话框实机验证（Win32 探针 + 真实鼠标点击）

- 窗体与工艺：`src/Z.IconStudio.FormatConvertForm.lfm/.pas` 成对，1040×760、`BorderStyle=bsDialog`、`Position=poMainFormCenter`、Min 980×740；全部控件在设计文件声明，`FormShow` 与 `OnResize` 走 `LayoutResponsive`；主窗按钮改为「⇄ 格式转换…」，`--scenario=14/15` 自动打开。
- 关键缺陷定位与修复：Win32 `LB_GETITEMHEIGHT` 实测底层列表项高度为 20px 而复选框按约 30px 绘制，导致点击坐标对应索引漂移（点击第 2 行附近命中第 3 行）；在 `FormShow` 句柄就绪后重设 `CheckListSources.ItemHeight := 30`，复测 `LB_ITEMFROMPOINT` 在 y=140/169/196/224/252 依次返回索引 0/1/2/3/4，真实点击第 2、4 行后计数由 1 变 3 且勾选行与鼠标位置一致。
- 交互逐项点击：多选勾选、转出/转入单选切换（目标列表重建为转入 PNG/ICO）、ICO 目标「16–256 七层」提示自动换行完整显示、JPG 目标下质量下拉启用并切到 82·均衡、全选（31/31 且底栏「已全选 31 项」）、全不选（0/31 与摘要空态提示）、「开始转换」无勾选保护（底栏「请至少勾选一个源文件后再开始转换」）、输出目录清空保护（底栏「请先填写或浏览选择输出目录」）。
- 辅助对话框：`＋ 添加文件…` 打开标题「添加要转换的图片文件（可多选）」，写入外部 PNG 路径并点打开后计数 1/31 → 2/32、底栏「已添加 1 个文件，当前共 32 项」；`📁 添加目录…` 以临时目录为输出目录打开标题「选择要批量加入的图片目录」，点「选择文件夹」后计数变为 2/32、底栏「已从目录添加 1 个栅格图片」；`浏览…` 打开标题「选择输出目录」，改写为 `<临时目录>\fmt_dirextra` 后输入框、摘要与底栏「输出目录已更改为：<临时目录>」同步更新；三个原生对话框打开与 ESC 取消均正常。
- 批量转换实测：
  - 转出 PNG（3 个源文件）首次成功 3/3，输出 `zecloud.png`、`zecloud_64.png`、`legacy-tiff.png`；直接在原输出目录再次转换生成 `*_converted.png` 3 个，源文件未改动。
  - 转出 JPG（质量 82，4 个源文件 legacy-tiff.png / zecloud.png / zeditor.ico / zeditor.png）成功 4/4，输出 `legacy-tiff.jpg`、`zecloud.jpg`、`zeditor.jpg`、`zeditor_converted.jpg`（不同源文件同名基名自动避让），结果区逐条列出 ✓ 与「转换完成：成功 4，失败 0」。
  - 转入 ICO（legacy-tga.tga / legacy-tiff.tiff / zecloud.png 3 项）成功 3/3，输出 3 个多尺寸 ICO（118–133 KB），对话框关闭后主界面自动载入输出目录并选中首个结果。
- 关闭与定位：`--scenario=14` 点击「关闭」返回主界面，主界面检查器与状态栏显示输出目录 `<临时输出目录>\fmt_out4`（4 个资源）并选中 `legacy-tiff.jpg`；在主对话框按 ESC 同样关闭返回主界面。
- 布局与主题目检：浅色/深色初始对话框、导入 ICO 提示两行、深色切换方向、转换结果与保护提示逐张截图确认无截断/重叠；修复目标格式提示 `Height=20` 截断为 `Height=34 + WordWrap`、下方设置区整体下移 6px 并压缩结果区、转换完成状态栏在 `UpdateSummary` 后回写、深色模式切换方向后重新 `ApplyTheme` 修复聚焦单选文字变黑问题。

---
# 验证记录 · Z-IconStudio 2.2.1（2026-12-28）

## 构建与冒烟

- `pmmake.exe pmmake.pms --build`：`projects=4 failed=0 warnings=0` / `builds=4 buildfailed=0`（Release，Windows x64）。
- `scripts/smoke_test.ps1`：**57 项全部 PASS**（`ALL SMOKE TESTS PASS`），CLI/MCP 仍为 22 命令 / 22 工具，`capabilities` 版本 2.2.1。
- `scripts/capture_screenshots.ps1`：14 张 P0 单窗口截图全部重拍成功（含新版响应式布局）。

## 响应式与交互实机验证（Win32 探针 + 真实鼠标点击）

- 主窗体：1200×780 浅色 3 列、1700×1000 深色 6 列、1360×880 默认 4 列，页头/工具栏/侧栏/检查器/状态栏无裁切或错位；运行中连续缩放 1360×880 → 1200×780（3 列）→ 1500×900（5 列）→ 1200×780 → 1700×1000（6 列），来回一致无残影。
- 主窗体点击：`--path=<临时目录>\icon_catalog` 直接浏览 32/33 个资源；点击 bell/home 卡片后右侧预览与检查器即时切换（验证预览位图刷新修复）；复制路径写剪贴板并状态栏提示；`提取 ICO 图层` 打开目录选择框（标题「选择图层输出目录」）；`格式转换` 打开保存框（标题「转换格式另存为」）；`AI 生成图标` 打开 860×640 对话框并 ESC 关闭；`黑底转透明` 对 raw_black_icon.png 生成 4.1 KB 透明 PNG 并自动选中；`图像编辑器`/`编译 ICO` 往返正常。
- 图像编辑器：960×680 窄窗顶部 9 按钮自动两行且全部可见，底部按钮完整；1080×760 默认布局正常；左转 90° → 画布立即显示左向星形，右转恢复，垂直翻转朝下，灰度转灰，撤销回退，重置恢复原图，裁剪 64×64、缩放回 128×128、亮度 40/对比度 20 调色、1:1 原始与适应窗口切换均即时可见；`另存为` 打开原生保存框（初始目录为源图目录，ESC 取消）；`编译为 ICO` 进入 ICO 编译器并可回退；ESC 逐级关闭。
- 图像编辑器缺陷修复验证：`FUndo` 初始化后旋转/撤销/灰度/重置不再异常；`TBitmap` 复用缓存导致画布不刷新改为每次重绘新建位图后，所有操作画布即时更新（此前需点「1:1 原始」才刷新）。
- ICO 编译器：820×600 默认、760×520 最小、1000×700 放大与深色主题均无裁切；取消勾选 256×256 后摘要实时变为「16 / 24 / 32 / 48 / 64 / 128 px」；`编译并保存 ICO…` 经原生保存框写出 130,584 B 的 7 层 ICO；`关闭` 返回编辑器。

---

# 验证记录 · Z-IconStudio 2.2.0（2026-12-28）

## 构建

- 命令：`pmmake.exe pmmake.pms --build`（Release，FPC 3.2.2，Windows x64）
- 结果：`builds=4 buildfailed=0`，0 warnings。
- 产物：`bin/ziconstudio.exe`、`bin/ziconstudio-cli.exe`、`bin/ziconstudio-mcp.exe`、`bin/ziconstudio-shotcut-bridge.exe`，以及 `bin/` 下 LingoFuse 运行时 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`）。
- 新增/修改工程单元：`src/Z.IconStudio.SDStudio.pas`、`src/Z.IconStudio.AiIconDialog.pas/.lfm` 已加入 `pmmake.pms` 与 4 个 `.lpi`；UI 工程重新编译并加载新的 LFM 资源（含 12 按钮主窗与 AI 对话框）。

## 冒烟（scripts/smoke_test.ps1）

**57 项全部 PASS**（日志结尾 `ALL SMOKE TESTS PASS`）：

- CLI：selfcheck PASS（7 检查项）、capabilities v2.2.0（22 命令 / 22 MCP 工具）、integrations 状态契约（含 `sdstudio` 块）、内置 list 导航 SVG=3、search arrow=2、inspect home、scan examples/icons=3、scan sample-icons=31、scan sample-videos=2（kind=video）、inspect 外部 MP4/PNG。
- 图像与图标管线：info PNG 256×256、compile-ico 7 sizes、info ICO 7 layers、extract-ico 7 PNG、convert PNG→JPG、resize 64×64、crop 128×128、batch sample-icons→31 PNG、batch 自动跳过视频、export catalog 20。
- 集成：测试假程序 `fake_paintfe.exe` / `fake_mediastudio.exe` 由 `tests/*.lpr` 现场编译；`paintfe-edit` 成功/取消原图保留并拒绝视频输入；`play-video` 记录 `--play=<绝对路径>` 并拒绝图片输入；`shotcut-edit` 对图片返回 `not_video`。
- zSD Studio（`tests/fake_zsd_server.py` + `tests/fixtures/raw_black_icon.png`）：
  - 假服务默认模式：`sd-status` 可达、模型预设与 `z-image-turbo` 默认；`sd-generate-icon` 生成透明图标且像素满足透明通道。
  - 提示词契约：包含 `pure solid black background (#000000)`、`single centered icon`、`no text`、`no shadow`、`no outer glow`、`generous margin` 等；负向词包含白底/灰底/网格/多图标/光晕/投影等。
  - 请求体：`POST /v1/jobs` 携带 prompt/negative_prompt/model/steps/cfg/width/height/seed；默认模型 `z-image-turbo`、steps=8、cfg=1.0、width/height=512；默认色键模式 `edge`、容差 16、柔边 48、去黑边开启。
  - 鉴权与失败：服务返回 401 时结构化报错；`--api-token` 正确携带令牌成功；模拟 job failed 返回 `sd_job_failed`；服务不可达且禁用自动拉起时返回 `sd_service_unavailable`。
  - 色键：`chroma-key` 对 fixture 的 `global` 与 `edge` 两模式均输出透明 PNG；逐像素校验背景 corner alpha=0、主体不透明；拒绝非 `.png` 输出路径。
- MCP：initialize、tools/list=22、selfcheck PASS、search arrow=2、scan sample-icons=31、image_info PNG width=256、integration_status v2.2.0 且含 `sdstudio`、scan sample-videos=2（kind=video）、`iconstudio_sd_status`、`iconstudio_generate_icon`、`iconstudio_chroma_key` 全部通过。

> 注意：`scripts/smoke_test.ps1` 必须以 UTF-8 BOM 保存，Windows PowerShell 5.1 读取无 BOM 中文脚本会把中文参数乱码。

## 真实 GPU 端到端验证（GPU / CUDA）

- 真实 zSD Studio 服务：`zSDStudio.exe --api-only --backend=cuda --workers=1 --api-port=8795 --models=<模型根目录>`，健康检查 `workers.ready=1`、`backend=cuda`；模型根目录含 `sd`、`image`、`flux1`、`z-image` 等模型包。
- 真实 CLI 生图：`sd-generate-icon "friendly robot head with expressive cyan eyes and a small antenna" --style=flat --seed=4242 --outdir=output/sd_real --name=robot_zimage_edge --icon-size=256 --keep-raw --no-autostart` → `ok=true`，`model=z-image-turbo`，job completed，elapsed≈10.9–20.7 秒（首次加载模型约 60–76 秒）；输出 256×256 透明 PNG，`edge` 模式背景 corner alpha=0、深色面部 alpha=255；`*_raw.png` 为纯黑底居中彩色机器人图标。
- 模型对比：`sd-turbo` 忽略纯黑背景提示词（生成灰纹理面板+四角白点，色键失败）；`sdxl-turbo` 生成白底多图标拼版；`z-image-turbo` 能生成纯黑底居中单体图标且色彩/边缘质量良好 → 默认模型确定为 `z-image-turbo`。
- 色键模式修正：`global` 会把机器人深色面部（RGB≈25,26,32）误抠为透明；`edge` 保留面部 alpha=255 且背景透明 → 默认色键模式确定为 `edge`。
- 自动拉起验证：未运行服务时 `sd-generate-icon` 使用 `CreateProcessW` 脱离启动 `zSDStudio.exe --api-only`，自动解析模型目录并传入 `--models`；修复前子进程继承调用方 stdout 管道导致 CLI 挂住约 324 秒，修复后总耗时 33.9 秒正常返回（CPU 自动拉起流程）；`sd-status` 新增 `modelsDir` 字段返回解析结果。
- 真实 GUI 自动化（CUDA 8795）：Win32 枚举模态对话框、写入主题并点击「✨ 生成图标」→ 对话框约 11 秒完成，按钮变为「✨ 再生成一张」、关闭按钮变为「完成」，状态显示输出文件名、256×256、z-image-turbo、种子 -1、耗时 10.9 秒；透明图标成功落盘（52,655 B），点击「完成」返回主界面并选中新图标。

## 外部工具集成手工验证（沿用 v2.1）

- `ziconstudio-cli integrations`：PaintFE 自动解析可用；MediaStudio 自动解析可用；Shotcut 本机未安装（available=false）；桥接 `bin\ziconstudio-shotcut-bridge.exe` 存在且 LingoFuse 运行时目录 ready；`sdstudio` 块返回真实 exe/API/health 状态。
- `shotcut-edit` 经桥接调用真实路径（无 shotcut.exe）输出合法 JSON `error:"shotcut_not_found"`，已验证 LingoFuse stdout 日志前缀可被自动剥离。
- 样例视频由 ffmpeg 合成真实 MP4：`examples/sample-videos/app_demo.mp4`（67,399 B，320×180，3 秒，含 440Hz 音频）、`motion_preview.mp4`（3,317 B，smptebars 2 秒）。

## 独立端到端（开发过程实测）

- Pillow 解析自研 ICO：sizes=[16,24,32,48,64,128,256]，RGBA 像素正常；Pillow 生成的 3 层 PNG-ICO 可被解析并提取。
- BMP/GIF/TGA/TIFF/JPG info 与转换均正常。
- 真实生成机器人图标视觉检查：纯黑底母版主体居中、无文字/水印；`edge` 透明结果在浅色工作台预览中边缘干净、无黑框，深色面部细节保留。

## 截图（assets/screenshots）

14 张单窗口客户区截图：`01_main_light.png`、`02_main_dark.png`、`03_filter_dark.png`、`04_search_light.png`、`05_image_editor_light.png`、`06_ico_compiler_light.png`、`07_group_dark.png`、`08_empty_light.png`、`09_video_light.png`、`10_video_dark.png`、`11_ai_dialog_light.png`、`12_ai_dialog_dark.png`、`13_ai_success_light.png`、`14_ai_generated_main.png`。前 12 张由 `scripts/capture_screenshots.ps1` 生成（v2.2 主界面 12 按钮与 `--scenario=12/13` 对话框），13 为真实 GPU 生成成功态对话框截图，14 为以 `--file` 启动聚焦真实生成透明图标的预览截图；均用单窗口客户区抓取，无桌面/任务栏/其他窗口/鼠标/豆包/系统信息，逐张目检通过 P0。

## 已知边界

- 仅 Windows x64 编译与运行；Linux/macOS 未实测。
- SVG 仅元数据浏览，不渲染、不编辑。
- 单目录扫描上限 2000 个（递归 8 层），超出截断并提示。
- 本机未安装 shotcut.exe，真实 Z-Shotcut-LF 剪辑未端到端验证；真实 PaintFE 交互未自动化，仅验证宿主返回协议成功/取消。
- Z-MediaStudio 3.1.0 官方发布版尚无 `--play` 参数；本地 Z-MediaStudio 源码已增加 `PlayFile` 与 `--play` 并构建，但桌面自动化会话内其 GUI 启动出现 `FPImageException`，真实播放器窗口未在该会话验证。
- zSD Studio（`zSDStudio.exe`）与模型权重是外部依赖，不随 IconStudio 发布包分发；默认自动拉起依赖本机已部署 zSD Studio 与模型目录（可用环境变量指定）。
- 仅 `z-image-turbo` 在真实测试中稳定遵循纯黑底提示词；`sd-turbo`/`sdxl-turbo` 等模型可能忽略背景约束，需更换模型或改用 `chroma-key`/全局色键后处理。

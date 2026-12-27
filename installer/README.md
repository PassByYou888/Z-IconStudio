# 安装与更新中心登记

## 安装到 Z 系工具套件目录

在解压后的发布包根目录执行：

```powershell
.\installer\install.ps1 -SuiteRoot <套件根目录>
```

脚本会把 `bin\ziconstudio*.exe`、文档与示例复制到 `<套件根目录>\tools\z-iconstudio`，并调用 `register_tool.ps1` 写入 `<套件根目录>\data\installed.json`，工具 ID 为 `z-iconstudio`。

## 直接登记（已有安装目录）

```powershell
.\installer\register_tool.ps1 -SuiteRoot <套件根目录> -Id z-iconstudio -Name Z-IconStudio -Version 1.0.0 -InstallDir tools\z-iconstudio
```

## 更新源

Z-UpdateCenter 索引片段为 `index/tools/z-iconstudio.json`，总索引 `index/index.json`。下载地址指向 GitHub/Gitee Release 的 `Z-IconStudio-1.0.0-win64.zip`，主地址与镜像地址使用同一个包与 SHA-256。
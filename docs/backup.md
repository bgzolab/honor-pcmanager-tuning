# 备份：生成、校验、恢复

## 为什么

卸载奇安信、替换杀软、改荣耀管家组件之前，先留一份本机的荣耀管家文件和配置。出问题时至少有文件、注册表和服务配置可对照。

## 本仓库不附带作者的备份

作者的 20.0.0.50/20.0.0.60 备份只在作者本机，**不会随仓库发布**；`backups/` 被 `.gitignore` 忽略，clone 后是空的。

所以不要照着 README 里的路径去找“现成备份”。请用下面的脚本生成自己的。

## 生成自己的备份

管理员 PowerShell，在仓库根目录执行：

```powershell
pwsh -NoProfile -File .\scripts\backup-honor-pcmanager.ps1

# 可选：同时生成 7z 和 SHA-256
pwsh -NoProfile -File .\scripts\backup-honor-pcmanager.ps1 -Archive
```

默认输出：

```
backups/HONOR-PCManager-<version>_<date>/
  files/
  registry/
  drivers/
  config/
  README.md
```

`backups/` 已被 Git 忽略。不要把它提交进 Git，也不要在这个仓库执行 `git clean -fdx`。

## 备份内容

- `C:\Program Files\HONOR`
- `C:\Program Files (x86)\qianxin\ifl`（如果存在）
- `C:\ProgramData\HONOR`、`C:\ProgramData\QI-ANXIN Tianqing`
- `%APPDATA%\PCManager`
- HKLM/HKCU HONOR、Run、卸载项、服务/驱动注册表
- 服务/驱动/进程/计划任务/启动项/电源配置清单
- INF 和可读的 DriverStore 驱动目录

## 限制

- 脚本**不会停止服务**；被进程占用的文件（例如奇安信的 LevelDB 日志）可能被跳过。
- 驱动只做部分复制；不是完整驱动包导出。
- 不创建系统还原点。建议另行创建还原点。
- 不包含 Windows 系统镜像，不包含备份的备份。

要更完整，先停相关服务再重新运行，或用荣耀管家自带的修复/安装包。

## 校验

```powershell
# 自动扫描 backups/
pwsh -NoProfile -File .\scripts\check-backup.ps1

# 指定一个备份
pwsh -NoProfile -File .\scripts\check-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>'
```

脚本检查 `files\Program Files\HONOR`、`registry`、`config` 是否存在，统计文件数；如果有 7z 和 `.sha256.txt`，会校验哈希。

## 恢复

```powershell
# 先看计划，不执行
pwsh -NoProfile -File .\scripts\restore-from-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>'

# 确认执行
pwsh -NoProfile -File .\scripts\restore-from-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>' `
  -Confirm
```

恢复脚本会停止 HONOR/QAX 服务、复制文件、导入注册表、尝试启动 `MBAMainService`，然后提示重启。

**不恢复**：完整驱动包、系统还原点、被跳过的锁定文件。恢复后可能需要荣耀管家修复/重装。

## Git 说明

- `backups/` 被忽略，不会进入公开仓库。
- 备份可能包含设备 ID、日志和账号相关配置，不要公开分享。
- 如果想让备份跟着 Git 历史走，请使用 Git LFS 或单独制品库，而不是直接提交 7GB+ 文件。

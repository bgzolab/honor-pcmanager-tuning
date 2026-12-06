# 备份记录

备份在仓库的 `backups/` 目录里；`backups/` 被 Git 忽略，避免把 7GB+ 二进制提交进历史。

## 1. 两个版本

| 版本 | 文件夹 | 7z | SHA-256 |
|---|---|---|---|
| 20.0.0.50 | `backups/HONOR-PCManager-20.0.0.50_2026-12-06` | `backups/HONOR-PCManager-20.0.0.50_2026-12-06.7z` | `0149034D3C5FDDE6ABB76C17AE47DEC9F268410BE01A73B5A33942202917A1F2` |
| 20.0.0.60 | `backups/HONOR-PCManager-20.0.0.60_2026-12-06` | `backups/HONOR-PCManager-20.0.0.60_2026-12-06.7z` | `595272F5282F3334A6077408A2211181A0DA8805F02068D08942D33E8C0DEDF9` |

校验：

```powershell
pwsh -NoProfile -File .\scripts\check-backup.ps1
```

## 2. 内容

每个备份包含：

```
files\Program Files\HONOR
files\Program Files (x86)\qianxin\ifl
files\ProgramData\HONOR
files\ProgramData\QI-ANXIN Tianqing
files\UserAppData\Roaming\PCManager
registry\*.reg
drivers\  (INF + 可读的 DriverStore 包)
config\   (services.csv, drivers.csv, processes.csv, sc-qc.txt, pnputil, manifest)
README.md
export-drivers-admin.cmd/.ps1
```

文件数量：

- 20.0.0.50：HONOR **27,570/27,570**，QAX 数据 **87/87**，QAX 引擎 **140/142**
- 20.0.0.60：HONOR **27,582/27,582**，QAX 数据 **92/92**，QAX 引擎 **140/142**

## 3. 已知缺口

QAX 的两个 LevelDB 文件在备份时被进程占用，没有复制：

```
C:\Program Files (x86)\qianxin\ifl\fcEng\defender\xddb\000086.log
C:\Program Files (x86)\qianxin\ifl\fcEng\defender\xddb\MANIFEST-000085
```

它们是 QAX 的本地数据库日志，不影响荣耀管家主体还原；如果要 100% 完整，先停 QAX 服务/关自保护再复制。

另一个缺口：备份时没有运行 `export-drivers-admin.cmd`，所以：

- `drivers\exported` 不存在；
- `config\restore-point.txt` 不存在；
- 没有系统还原点。

旧版本回滚时，驱动可能需要靠旧安装包/组件安装包，而不是这个备份。

## 4. 备份层级

回滚优先级：

1. **旧安装包 + 系统还原点**（最稳）
2. **备份文件 + 注册表 + 服务配置**（本目录）
3. **只有文件**（最后手段，可能需要手动修服务/驱动）

## 5. 恢复

见 `restore.md`。文件/注册表恢复脚本：

```powershell
pwsh -NoProfile -File .\scripts\restore-from-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-20.0.0.60_2026-12-06' `
  -Confirm
```

驱动不在脚本恢复范围内；脚本会在执行前提示。

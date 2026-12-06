# 荣耀电脑管家调优与火绒迁移记录

记录一台 HONOR MagicBook Pro 14（ZQC-P）在 Windows 11 26H2 上的维护过程：备份荣耀电脑管家、用火绒替换自带奇安信、通过可逆的 IFEO 关闭荣耀管家的可选后台组件。

这是个人维护记录，不是荣耀或微软官方支持。重复操作前先读 `docs/known-issues.md`。

## 机器

- 型号：HONOR MagicBook Pro 14（ZQC-P）
- CPU：Intel Core Ultra 5 338H
- 内存：32GB LPDDR5X（板载）
- GPU：Intel Arc B370
- 系统：Windows 11 专业版 26H2，build 26300.10075
- 存储：WD Blue SN580 2TB（C:）、KIOXIA 1TB（D:）

## 当前状态

- 荣耀电脑管家：**20.0.0.60**
- 火绒：**6.0.13.4**（已注册到 Windows 安全中心）
- Windows Defender：**Passive Mode**（实时保护关闭；火绒接管后的正常状态）
- 通过 IFEO 挡住的荣耀可选进程：
  - `HnTrustCircleService.exe`
  - `HnExScreen.exe`
  - `HnCloudService.exe`
  - `MBAMessageCenter.exe`
  - `MBAProcessWatcher.exe`
  - `MBAAntiVirus.exe`
- 保留的荣耀核心进程：
  - `PCManagerMainService.exe` / `MBAMainService`
  - `HnPerformanceCenter.exe`
  - `HnRSMService.exe`
  - `HnPerfPowerNexus.exe`
  - `osdservice.exe`
  - `ControlCenterTrayUI.exe`
- 调优后荣耀管家内存约 **265MB**（之前约 **629MB**）
- `Dokan2` 仍在运行，Mountain Duck 不受影响
- 虚拟显示器 `OrayIddDriver` 和 `Honor Virtual Display` 仍处于禁用状态
- `HnUpdateService`：**Manual**（当前仍在运行；下次开机不会自动启动）
- `QAXDefender.SDK`：**Disabled**（Stopped）；`qspublic` 约 0.4MB

## 做过什么

1. 诊断 Modern Standby（S0ix）睡死、WUDFHost 崩溃，以及奇安信/虚拟显示器这一套驱动。
2. 备份荣耀电脑管家 20.0.0.50 和 20.0.0.60（文件、注册表、服务、驱动、配置）。
3. 升级到 20.0.0.60。
4. 禁用两个虚拟显示器。
5. 通过 `qspublic` 卸载器卸载自带奇安信，安装火绒。
6. 用 IFEO 挡住荣耀管家的可选后台进程，保留硬件/性能核心。
7. 重启后验证 IFEO 仍生效、核心服务仍运行。
8. 将 `HnUpdateService` 设为 Manual，将 `QAXDefender.SDK` 设为 Disabled。

## 仓库结构

```
README.md
LICENSE
docs/
  components.md        # 组件清单：保留 / 关闭 / 恢复
  huorong.md           # 奇安信卸载、火绒安装、Defender Passive
  backup.md            # 备份位置、哈希、缺口
  restore.md           # 回滚与恢复手册
  known-issues.md      # 剩余风险和注意事项
scripts/
  check-state.ps1
  disable-honor-extras.ps1
  restore-honor-extras.ps1
  set-update-manual.ps1
  cleanup-qax.ps1
  check-backup.ps1
  restore-from-backup.ps1
  ifeo-backup.json    # 本机变更前的 IFEO 状态
```

个人分析记录 `docs/analysis.md` 仅在本地，已加入 `.gitignore`，不随仓库公开。

## 快速开始

先看当前状态：

```powershell
pwsh -NoProfile -File .\scripts\check-state.ps1
```

应用可选进程屏蔽（本机已经应用过）：

```powershell
pwsh -NoProfile -File .\scripts\disable-honor-extras.ps1
```

撤销屏蔽：

```powershell
pwsh -NoProfile -File .\scripts\restore-honor-extras.ps1
```

把荣耀更新服务改成 Manual：

```powershell
pwsh -NoProfile -File .\scripts\set-update-manual.ps1
```

校验备份：

```powershell
pwsh -NoProfile -File .\scripts\check-backup.ps1
```

## 备份

备份文件在仓库工作区的 `backups/` 目录里。`backups/` 被 Git 忽略，避免把 7GB+ 二进制提交进历史；文件只存在于当前工作区，不在 Git 历史中。

**不要在这个仓库执行 `git clean -fdx`**，否则 `backups/` 会被删掉。

| 版本 | 文件夹 | 7z | SHA-256 |
|---|---|---|---|
| 20.0.0.50 | `backups/HONOR-PCManager-20.0.0.50_2026-12-06` | `backups/HONOR-PCManager-20.0.0.50_2026-12-06.7z` | `0149034D3C5FDDE6ABB76C17AE47DEC9F268410BE01A73B5A33942202917A1F2` |
| 20.0.0.60 | `backups/HONOR-PCManager-20.0.0.60_2026-12-06` | `backups/HONOR-PCManager-20.0.0.60_2026-12-06.7z` | `595272F5282F3334A6077408A2211181A0DA8805F02068D08942D33E8C0DEDF9` |

内容、限制和 QAX 两个被占用 LevelDB 文件的说明见 `docs/backup.md`。

如果希望备份跟着 Git 历史走（clone 下来就有），需要 Git LFS 或单独的制品库；7.4GB 直接提交不推荐。

## IFEO 备份文件

`scripts/ifeo-backup.json` 记录本机**变更前**的 IFEO 状态（原本没有 Debugger 值）。`disable-honor-extras.ps1` 不会覆盖已存在的备份文件。如果在另一台机器使用这个仓库，先删除 `scripts/ifeo-backup.json`，让脚本重新捕获那台机器的原始状态。

## 免责声明

本项目是个人维护记录，与 HONOR、奇安信、火绒、Microsoft 均无关联。按本文操作可能影响保修、系统稳定性、安全防护；请先备份并自行评估风险。这不是安全建议，不要在生产机或他人设备上直接照搬。

## 注意事项

- IFEO 不是荣耀官方开关。荣耀电脑管家升级后可能报"组件缺失"，也可能改 exe 名字；升级后要复查。
- 不要挡 `PCManagerMainService.exe`、`HnPerformanceCenter.exe`、`HnRSMService.exe`、`HnPerfPowerNexus.exe`、`osdservice.exe` 或 `ControlCenterTrayUI.exe`。
- 不要为了去掉托盘/进程而卸载荣耀 TrustCircle 组件；`Dokan2` 可能被 Mountain Duck 使用。
- 不要关火绒实时防护，尤其 Defender 已经是 Passive。
- 睡眠/S0ix 风险是另一条线，见 `docs/known-issues.md`。
- 备份里可能包含设备 ID 和日志，不要公开分享。

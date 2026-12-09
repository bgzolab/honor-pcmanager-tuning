# 荣耀电脑管家调优与火绒迁移记录

记录一台 HONOR MagicBook Pro 14（ZQC-P）在 Windows 11 26H2 上的维护过程：备份荣耀电脑管家、用火绒替换自带奇安信、通过可逆的 IFEO 关闭荣耀管家的可选后台组件。

这是个人维护记录，不是荣耀或微软官方支持。重复操作前先读 `docs/known-issues.md`。

## 动机 (HoRong vs QiAnXin)

1. 自定义规则[^custom-rules]
2. 拦截弹窗

[^custom-rules]: [QQ 正在尝试读取你的浏览记录 - V2EX](https://www.v2ex.com/t/745030)

> 前奇安信员工，非产品线，天擎防护能力怎么样我不好说，但是监控能力我是说见识过的😀
> https://www.v2ex.com/t/1063399

## 适合谁

- **只想让荣耀管家轻量**：先看 `docs/components.md` 的“保留 / 关闭”表；不要直接跑脚本。
- **想换杀软**：先看 `docs/huorong.md`；不要同时开两个实时防护。
- **想加固火绒**：先看 `docs/huorong-rules.md`；规则是可选层，不导入也能正常用。
- **想回滚**：仓库**不附带作者的备份**；先运行 `scripts/backup-honor-pcmanager.ps1` 生成自己的备份。
- **脚本属于高级操作**：先运行只读的 `scripts/check-state.ps1`，确认输出后再执行会改系统的脚本。
- 作者的机器不是你的机器；下面的“当前状态”只是案例，不是通用默认值。

## 示例机器（作者机器）

- 型号：HONOR MagicBook Pro 14（ZQC-P）
- CPU：Intel Core Ultra 5 338H
- 内存：32GB LPDDR5X（板载）
- GPU：Intel Arc B370
- 系统：Windows 11 专业版 26H2，build 26300.10075
- 存储：WD Blue SN580 2TB（C:）、KIOXIA 1TB（D:）

## 当前状态（作者机器）

- 荣耀电脑管家：**20.0.0.60**
- 火绒：**6.0.13.4**（已注册到 Windows 安全中心）
- Windows Defender：**已禁用**（`WinDefend`/`WdFilter`/`WdNisDrv`/`WdNisSvc` 均 Stopped/Disabled，`DisableAntiSpyware=1`、`DisableAntiVirus=1`，`mpcmdrun.exe` 有 IFEO）；来源是 Sordum Defender Control v2.1，不是本仓库脚本，也不是 Passive 状态，详见 `docs/huorong.md`
- 通过 IFEO 挡住的荣耀可选进程：
  - `HnTrustCircleService.exe`
  - `HnExScreen.exe`
  - `HnCloudService.exe`
  - `MBAAntiVirus.exe`
  - `HiViewEngine.exe`
- 有意保留：`MBAMessageCenter.exe`、`MBAProcessWatcher.exe`——挡掉后"设置 → 电源安全管理"无法切换挡位；消息中心开机偶发 `0xc000000d` 崩溃，但看护进程会把它拉起来。
- 保留的荣耀核心进程：
  - `PCManagerMainService.exe` / `MBAMainService`
  - `HnPerformanceCenter.exe`
  - `HnRSMService.exe`
  - `HnPerfPowerNexus.exe`
  - `osdservice.exe`
  - `ControlCenterTrayUI.exe`
  - `CollabrativeDecision.exe` / `BrainDecision.exe` / `AwarenessDecision.exe`（自动电源挡位/场景决策，不要挡）
- 早期六项全挡时约 **265MB**（调优前约 **629MB**）；保留消息中心 + 新增决策组件后实测约 **620–640MB**，以 `check-state.ps1` 为准
- `Dokan2` 仍在运行，Mountain Duck 不受影响
- 虚拟显示器 `OrayIddDriver` 和 `Honor Virtual Display` 仍处于禁用状态
- `HnUpdateService`：**Manual**（当前仍在运行；下次开机不会自动启动）
- `QAXDefender.SDK`：**Disabled**（Stopped）；`qspublic` 约 0.4MB

## 做过什么（作者机器）

1. 诊断 Modern Standby（S0ix）睡死、WUDFHost 崩溃，以及奇安信/虚拟显示器这一套驱动。
2. 备份荣耀电脑管家 20.0.0.50 和 20.0.0.60（文件、注册表、服务、驱动、配置）。
3. 升级到 20.0.0.60。
4. 禁用两个虚拟显示器。
5. 通过 `qspublic` 卸载器卸载自带奇安信，运行 dControl 禁掉 Windows Defender，再安装火绒。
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
  huorong-rules.md     # 火绒 6.0 自定义 HIPS 规则说明
  backup.md            # 如何生成/校验/恢复自己的备份
  restore.md           # 回滚与恢复手册
  known-issues.md      # 剩余风险和注意事项
rules/
  huorong-hips-rules.json  # 可直接导入的火绒 6.x 规则
scripts/
  backup-honor-pcmanager.ps1  # 生成自己的备份
  backup-full-registry.ps1    # 全量注册表导出 + 可选每周定时任务
  check-state.ps1             # 只读状态检查
  disable-honor-extras.ps1    # 高级：应用 IFEO
  restore-honor-extras.ps1    # 高级：撤销 IFEO
  set-update-manual.ps1       # 高级：更新服务改 Manual
  cleanup-qax.ps1             # 高级：清理 QAX 残留
  check-backup.ps1            # 校验自己的备份
  restore-from-backup.ps1     # 高级：从自己的备份恢复
```

作者的个人分析记录 `docs/analysis.md` 仅在本地，已加入 `.gitignore`，不随仓库公开。

## 只读检查

```powershell
pwsh -NoProfile -File .\scripts\check-state.ps1
```

## 生成自己的备份

仓库不附带作者的备份；`backups/` 被 `.gitignore` 忽略，clone 后为空。

```powershell
# 管理员 PowerShell
pwsh -NoProfile -File .\scripts\backup-honor-pcmanager.ps1

# 可选：同时生成 7z 和 SHA-256
pwsh -NoProfile -File .\scripts\backup-honor-pcmanager.ps1 -Archive
```

默认写到 `backups/HONOR-PCManager-<version>_<date>`。详细说明和限制见 `docs/backup.md`。

**不要在这个仓库执行 `git clean -fdx`**，否则 `backups/` 会被删掉。

## 火绒自定义规则（可选）

`rules/huorong-hips-rules.json` 是 22 条火绒 6.x 自定义 HIPS 规则，补内置防护的空档；默认 19 条启用、3 条关闭（`[严格]` 和两条 PowerShell 服务规则）。导入步骤、规则表、误报处理见 `docs/huorong-rules.md`。

不导入也能正常用火绒；它只是可选的加固层，不替代实时防护。

## 高级操作（会修改系统）

确认已备份、已看懂脚本后再执行：

```powershell
# 应用可选进程屏蔽（IFEO）
pwsh -NoProfile -File .\scripts\disable-honor-extras.ps1

# 撤销屏蔽
pwsh -NoProfile -File .\scripts\restore-honor-extras.ps1

# 更新服务改 Manual
pwsh -NoProfile -File .\scripts\set-update-manual.ps1

# 清理 QAX 残留壳
pwsh -NoProfile -File .\scripts\cleanup-qax.ps1
```

`disable-honor-extras.ps1` 第一次运行会生成 `scripts/ifeo-backup.json`，记录本机变更前的 IFEO 状态。该文件已被 `.gitignore` 忽略；不要从别人那里复制，否则恢复时会按别人的原始状态处理。

## 备份与恢复

```powershell
# 校验自己的备份
pwsh -NoProfile -File .\scripts\check-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>'

# 先看恢复计划（不执行）
pwsh -NoProfile -File .\scripts\restore-from-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>'

# 确认执行
pwsh -NoProfile -File .\scripts\restore-from-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>' `
  -Confirm
```

`restore-from-backup.ps1` 只恢复文件和注册表，不恢复完整驱动包；恢复后可能需要荣耀管家修复/重装。

## 免责声明

本项目是个人维护记录，与 HONOR、奇安信、火绒、Microsoft 均无关联。按本文操作可能影响保修、系统稳定性、安全防护；请先备份并自行评估风险。这不是安全建议，不要在生产机或他人设备上直接照搬。

## 注意事项

- IFEO 不是荣耀官方开关。荣耀电脑管家升级后可能报"组件缺失"，也可能改 exe 名字；升级后要复查。
- 不要挡 `PCManagerMainService.exe`、`HnPerformanceCenter.exe`、`HnRSMService.exe`、`HnPerfPowerNexus.exe`、`osdservice.exe` 或 `ControlCenterTrayUI.exe`。
- 不要为了去掉托盘/进程而卸载荣耀 TrustCircle 组件；`Dokan2` 可能被 Mountain Duck 使用。
- 不要为了省内存再挡 `MBAMessageCenter.exe` / `MBAProcessWatcher.exe`：电源管理挡位会变成不可调，详见 `docs/components.md`。
- 同样不要挡 `*Decision.exe`：它们就是自动挡位和场景决策本体。
- `LinkTurbo.exe`（约 22MB）是智慧选网/应用优先插件，这台单 WiFi 机器用不上；未挡，可按需 IFEO，详见 `docs/components.md`。
- 不要关火绒实时防护，尤其 Defender 已经是 Passive。
- 睡眠/S0ix 风险是另一条线，见 `docs/known-issues.md`。
- 备份里可能包含设备 ID 和日志，不要公开分享。
- 仓库不附带作者的备份；别人的机器状态和你的不同，不要把作者的 20.0.0.50/60 备份当作通用恢复包。

## 友情链接

1. Honor 禁用 AI 组件相关 https://github.com/ZiyanZhuang/HONOR-AI-Service-Disable-Scripts
2. 火绒规则相关：
    1. https://github.com/tutugreen/Huorong-Rules
    2. https://github.com/JerryLinLinLin/Huorong-ATP-Rules
    3. https://github.com/12sdj/Huorong-Internet-Security-HIPSRules
    4. https://gist.github.com/pansila/981708b1fa0ec75b93ef5e7d4bef8a74
    5. https://github.com/tutugreen/Huorong-Rules
    6. https://github.com/Linzh7/Huorong-HIPS

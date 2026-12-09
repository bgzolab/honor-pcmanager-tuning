# 从奇安信迁移到火绒

## 1. 卸载奇安信

荣耀电脑管家把奇安信引擎放在：

```
C:\Program Files\HONOR\PCManager\qspublic
C:\Program Files (x86)\qianxin\ifl
C:\ProgramData\QI-ANXIN Tianqing
```

实际卸载用的是 `qspublic` 里的卸载程序，卸载后：

- `C:\Program Files (x86)\qianxin` 为空目录；
- `QaxEngManager` 服务已删除；
- `QAXDefender.SDK` 仍以 Stopped/Disabled 存在，指向 `qspublic\qaxdefender.exe`；
- `qspublic` 约 0.4MB；
- 没有 QAX 内核驱动残留。

`QAXDefender.SDK` 可以保留（不占资源），也可以：

```powershell
pwsh -NoProfile -File .\scripts\cleanup-qax.ps1
# 或者彻底删服务和文件（先确认备份）：
pwsh -NoProfile -File .\scripts\cleanup-qax.ps1 -DeleteService -DeleteFiles
```

不要先手动删目录，容易留下"服务在、文件不全"的半残状态。

## 2. 安装火绒

- 版本：火绒安全软件 6.0.13.4
- 安装后必须重启，让驱动和安全中心注册完成。
- 重启后 Windows 安全中心应显示火绒安全软件（active）；Defender 是否出现取决于它是 Passive 还是被禁用（见第 4 节）。

验证：

```powershell
Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct |
    Select-Object displayName,productState

Get-MpComputerStatus |
    Select-Object AMRunningMode,RealTimeProtectionEnabled

Get-CimInstance Win32_SystemDriver |
    Where-Object {$_.PathName -match 'Huorong|Hips|sysdiag'} |
    Select-Object Name,State,PathName
```

正常状态：

- `sysdiag` 驱动 Running/System；
- `HipsDaemon` Running/Auto；
- `HRWSCCtrl` Running/Manual；
- 火绒在安全中心注册为 active；
- Defender 的状态见第 4 节：作者机器上是 Disabled，`AMRunningMode = Not running`。

如果 Defender 是 Passive Mode，那是第三方 AV 接管后的正常状态，不是"两个杀软同时在实时扫描"；作者机器不是这个状态。

## 3. 火绒安装时的一次崩溃

安装当天出现过一次：

```
服务 Huorong Enterprise Security Endpoint Daemon 意外停止 (7034)
```

重启后没有复发；这是安装/驱动初始化阶段的单次事件。如果反复出现：

1. 更新火绒到最新版；
2. 卸载后重装；
3. 检查是否还有 QAX 驱动/服务残留；
4. 不要同时开火绒和 Defender 的实时防护。

## 4. 作者机器上的 Defender 是被工具禁用的

第三方 AV 接管后的常见状态是 Defender Passive 并常驻（`MsMpEng.exe` 空闲、保留定义更新和兜底）。但这台机器不是 Passive，而是被 Sordum 的 **Defender Control v2.1** 三重禁用：

- 工具目录：`C:\Users\bgzo\scoop\manually\00.sordum-windows-defender-block`
- `dControl.ini` 里有 `BlockMpcmdrun=1`，`[Service_List]` 把 `WinDefend`、`WdFilter`、`WdNisDrv`、`WdNisSvc` 都标为 `x,4`（`4` = Disabled）；
- 实测四个服务都是 `Stopped / Disabled`，`HKLM\SYSTEM\CurrentControlSet\Services\WinDefend\Start=4`；
- 策略键 `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender` 里 `DisableAntiSpyware=1`、`DisableAntiVirus=1`；
- `HKLM` 两个 base 的 IFEO 下都有 `mpcmdrun.exe → C:\Windows\System32\systray.exe`；
- `Get-MpComputerStatus` 显示 `AMRunningMode = Not running`、`RealTimeProtectionEnabled = False`。

`mpcmdrun.exe` 的 IFEO **不是本仓库脚本加的**——仓库脚本只处理荣耀管家的 exe。只删 IFEO 不会恢复 Defender，因为服务和策略仍然是禁用的；要恢复请用该工具的 Enable，或手动还原服务启动类型和策略。

风险：这种禁用不受官方支持，可能被 Tamper Protection / 系统更新还原成另一种状态，也会失去 Defender 兜底。本文不推荐照做；一般只需要让 Defender 待在 Passive。

## 5. 如果火绒没有注册

症状：安全中心只有 Defender，但 Defender 是 Passive/实时保护关闭。

处理：

1. 重启一次（最常见）。
2. 火绒设置里检查"Windows 安全中心接管/注册"。
3. 修复安装或重装火绒。
4. 在火绒注册成功前，临时打开 Defender 实时保护，别让系统裸奔。
5. 不要同时开两个实时防护。

## 6. 回滚到奇安信

1. 卸载火绒。
2. 用 `scripts/restore-from-backup.ps1` 恢复 20.0.0.60 备份的文件/注册表。
3. 重启。
4. 如果 QAX 服务/驱动不完整，运行荣耀电脑管家的修复，或重新安装对应版本。
5. QAX 的 2 个 LevelDB 日志没有备份，见 `backup.md`；它们不影响引擎恢复。

## 7. 自定义规则（可选）

火绒 6 的自定义 HIPS 规则见 `huorong-rules.md`，文件在 `rules/huorong-hips-rules.json`。不导入也能正常用；它补的是内置防护没覆盖的行为，导入前先导出旧规则。

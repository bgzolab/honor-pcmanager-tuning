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
- 重启后 Windows 安全中心应同时显示：
  - Windows Defender（Passive）
  - 火绒安全软件（active）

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
- `AMRunningMode = Passive Mode`；
- `RealTimeProtectionEnabled = False`。

Defender Passive 是第三方 AV 接管后的正常状态，不是"两个杀软同时在实时扫描"。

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

## 4. Defender 仍然常驻

即使火绒接管，Windows 仍会保留：

- `WinDefend` 服务（Running/Automatic）
- `MsMpEng.exe`（约 162MB，CPU 0）
- `MpDefenderCoreService` / `SecurityHealthService`

这是 Windows 的设计：第三方 AV 注册后 Defender 进入 Passive，保留定义更新、按需扫描和兜底，不会卸载。

不要：

- `sc.exe config WinDefend start= disabled`
- 删除 Defender 文件
- 关闭 Huorong 实时防护

如果只是想减少活动，在 Windows 安全中心关闭"定期扫描"，或：

```powershell
Set-MpPreference -ScanScheduleDay 8
```

彻底禁用 Defender 在 Windows 11 客户端不受支持，可能被 Tamper Protection/更新还原，也会失去兜底。详见 `known-issues.md`。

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

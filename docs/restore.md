# 恢复手册

## 1. 只恢复 IFEO（重新启用多屏协同/云/消息中心）

管理员 PowerShell：

```powershell
pwsh -NoProfile -File .\scripts\restore-honor-extras.ps1
```

然后重启，或重新打开荣耀电脑管家。

脚本会读取 `scripts/ifeo-backup.json`：

- 原来没有 Debugger 的键 → 删除；
- 原来有 Debugger 的键 → 恢复原值。

## 2. 恢复整个荣耀电脑管家版本

前提：你自己生成过备份；仓库不附带作者的备份。还没生成的话，先运行 `scripts/backup-honor-pcmanager.ps1`。下面在仓库根目录执行。

管理员 PowerShell：

```powershell
# 先看会做什么，不执行
pwsh -NoProfile -File .\scripts\restore-from-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>'

# 确认执行
pwsh -NoProfile -File .\scripts\restore-from-backup.ps1 `
  -BackupRoot '.\backups\HONOR-PCManager-<version>_<date>' `
  -Confirm
```

脚本会：

1. 检查备份目录；
2. 停止 HONOR/QAX 服务；
3. 把 `files\*` 复制回原路径；
4. 导入 `registry\*.reg`；
5. 尝试启动 `MBAMainService`；
6. 提示重启。

注意：IFEO 不会随备份恢复自动删除；想完全回到原版，先运行 `restore-honor-extras.ps1`。

**不包含**：

- 驱动包完整导出（备份时没跑管理员脚本）；
- QAX 的两个 LevelDB 日志；
- 系统还原点。

如果恢复后服务/驱动不完整：

- 运行 `RepairPCManager.exe`；
- 或重新安装对应版本的荣耀电脑管家；
- 或使用旧安装包。

## 3. 卸载火绒、恢复 QAX

1. 设置 → 应用 → 火绒安全软件 → 卸载。
2. 重启。
3. 按上面恢复 20.0.0.60 备份。
4. 重启。
5. 如果 QAX 服务/驱动缺失，运行荣耀电脑管家修复或重装。
6. 不要同时恢复 QAX 和火绒的实时防护。

## 4. 重新启用虚拟显示器

只有在你确实需要时才做：

- 设备管理器 → 显示适配器 → `Honor Virtual Display Device` → 启用。
- `OrayIddDriver Device` → 启用（仅当你要用向日葵的虚拟屏/无显示器远程）。

注意：

- 这两个是 UMDF/IDD 驱动，是之前 `WUDFHost` 崩溃和睡死排查的重点。
- 启用后观察 `WUDFHost` 和睡眠/唤醒。
- 不用向日葵就卸载向日葵，不要只启用驱动。

## 5. 恢复托盘图标

`ControlCenterTrayUI.exe` 通常是 `IsPromoted=0`，被折叠在 Windows 11 的隐藏图标里：

设置 → 个性化 → 任务栏 → 其他系统托盘图标 → 打开"荣耀控制中心"。

或：

```powershell
$ni = 'HKCU:\Control Panel\NotifyIconSettings'
Get-ChildItem $ni | ForEach-Object {
    $p = Get-ItemProperty $_.PSPath
    if ($p.ExecutablePath -match 'ControlCenterTrayUI.exe') {
        Set-ItemProperty $_.PSPath -Name IsPromoted -Value 1 -Type DWord
    }
}
Stop-Process -Name ControlCenterTrayUI -Force -ErrorAction SilentlyContinue
```

旧的 `PCManagerTray.exe` 设置是残留；20.0.0.60 实际用 `ControlCenterTrayUI.exe`。

## 6. 恢复服务启动类型

```powershell
Set-Service HnUpdateService -StartupType Automatic
Set-Service HnUpdateService -StartupType Manual   # 想保持手动
```

QAX 残留壳：

```powershell
sc.exe config QAXDefender.SDK start= demand
```

如果服务已删除，需要重装/修复 QAX。

## 7. 回滚后的检查

```powershell
pwsh -NoProfile -File .\scripts\check-state.ps1
```

重点看：

- 荣耀管家版本/服务；
- IFEO 是否已删除；
- 虚拟显示器是否仍 Disabled；
- 火绒/Defender 状态；
- `Dokan2` 是否 Running；
- 有没有新的 `WUDFHost` / `Kernel-Power 41`。

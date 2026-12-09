# 已知问题与注意事项

## 1. S0ix 睡死风险仍在

这台机器固件只支持 S0ix，不支持 S3。2026-12-05 和 11-28 的"意外关机"都发生在 Modern Standby 期间。

尚未最终确认完成的兜底：

- 合盖电池 = 休眠；
- 关闭快速启动；
- 页面文件从 4.5G 加到 16G（C: 清空间后，或 D: 加 16G）；
- BIOS/EC 和 Intel Arc 驱动更新。

相关命令/位置见 `restore.md` 和 `components.md`。这比管家瘦身更影响稳定性。

## 2. 托盘图标"消失"

`ControlCenterTrayUI.exe` 正常运行，但 Windows 11 把它的图标折叠在"隐藏的图标"里：

- `HKCU\Control Panel\NotifyIconSettings` 中 `ControlCenterTrayUI.exe` 的 `IsPromoted=0`。
- 旧的 `PCManagerTray.exe` 设置也在，但进程没在跑；20.0.0.60 实际用 `ControlCenterTrayUI.exe`。

处理：设置 → 个性化 → 任务栏 → 其他系统托盘图标 → 打开"荣耀控制中心"。

后台服务/风扇/性能模式不受影响。

## 3. Defender 仍是 Passive

火绒接管后：

- Windows 安全中心同时显示 Defender 和火绒；
- `AMRunningMode=Passive Mode`；
- `RealTimeProtectionEnabled=False`；
- `MsMpEng` 约 162MB / 0 CPU，空闲。

这是正常设计，不是双实时杀毒。Windows 11 客户端不能干净卸载 Defender；不要 `sc config WinDefend disabled`，不要删文件。

减少活动：

- Windows 安全中心 → 定期扫描 → 关；
- 或 `Set-MpPreference -ScanScheduleDay 8`。

彻底禁用不受支持，可能被 Tamper Protection/更新还原。

## 4. MBAMessageCenter 的 0xc000000d 与电源挡位

20.0.0.60 的 `MBAMessageCenter.exe` 开机崩一到两次：

```
0xc000000d (invalid parameter)  faulting module: ntdll.dll
```

这是管家消息中心自己的 bug，不是火绒冲突。它宿主了 `MBAMessageCenter.ControlCenter` 插件；挡掉后"设置 → 电源安全管理"无法切换挡位，只能固定一挡。`MBAProcessWatcher.exe` 是它的看护（`PCManagerMainService_component.xml` 把它列为保活进程），负责崩溃后重新拉起。

权衡：保留两个进程（当前做法）可以正常调电源挡位，代价是开机那两次崩溃；挡掉它们能省约 124MB 且不再崩，但电源管理会退化。不要只挡看护进程——那样崩溃后没人拉起，效果等同于挡掉消息中心。

要根治需要抓一次 WER dump 看 `ntdll.dll` 里的调用栈；目前没有 minidump。

## 5. QAX 残留壳

`QAXDefender.SDK` 仍 Stopped/Disabled，`qspublic` 0.4MB。没有性能影响。

想清理：

```powershell
pwsh -NoProfile -File .\scripts\cleanup-qax.ps1
# 彻底删除（先确认备份）
pwsh -NoProfile -File .\scripts\cleanup-qax.ps1 -DeleteService -DeleteFiles
```

## 6. 火绒安装时的一次 7034

安装当天有一次 `Huorong Enterprise Security Endpoint Daemon 意外停止`；重启后没有复发。若反复出现：

- 更新/重装火绒；
- 检查 QAX 残留；
- 不要同时开两个实时防护。

## 7. IFEO 不是官方开关

IFEO 通过 `Debugger=systray.exe` 让目标 exe 启动即退出。可能的后遗症：

- 荣耀管家 UI 报"组件缺失"；
- PC Manager 更新后 exe 名字变化，旧 IFEO 失效；
- 卸载/修复管家时，组件可能被重新安装，但 IFEO 仍会挡住同名 exe。

更新后复查 `scripts/check-state.ps1`。

## 8. C 盘空间

C: 曾经只有 5.9% 空闲。SN580 是 DRAM-less HMB 盘，>90% 满会明显掉速。

建议：

- 保持至少 15% 空闲；
- 清理回收站/Temp/`java_error_in_studio.hprof`；
- 把 games、Downloads、资源压缩包放到 D: 或外置盘；
- D: 有一套旧 Windows（约 84GB），确认不双启动后可以清理。

## 9. 26H2 很新

Windows 11 26H2 是较新的版本；OEM 驱动（Arc、Honor 虚拟显示器）可能滞后。

建议：

- 用荣耀电脑管家/官网更新 BIOS/EC；
- 用 Intel 官网/Arc Control 更新 GPU；
- 升级后复查 IFEO、虚拟显示器、Huorong 注册。

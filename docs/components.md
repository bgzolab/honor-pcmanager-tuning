# 组件清单：保留 / 关闭 / 恢复

内存数字来自 2026-12-06 与 2026-12-09 重启后的实测，会随版本和运行状态波动。

## 保留的核心

| 组件 | 类型 | 约内存 | 作用 | 处理 |
|---|---|---:|---|---|
| `MBAMainService` / `PCManagerMainService.exe` | Windows 服务 | 35MB | 管家核心、硬件交互、组件管理 | 保留 |
| `HnPerformanceCenter.exe` | 进程 | 36MB | 性能模式/风扇策略 | 保留 |
| `HnRSMService.exe` | 进程 | 52MB | 资源/硬件监控 | 保留 |
| `HnPerfPowerNexus.exe` | 进程 | 33MB | 功耗/性能调度 | 保留 |
| `osdservice.exe` (+ `OSDServer`) | 服务/进程 | 16MB | Fn 键 OSD | 保留 |
| `ControlCenterTrayUI.exe` | 进程 | 59MB | 新版托盘/控制中心 UI | 保留 |
| `HnUpdateService.exe` | Windows 服务 | 34MB | 更新检查/服务监控 | Manual |
| `GuardService.exe` | Windows 服务 | 0 | 自保护；`GuardConfig.xml` 里 `enable=0` | 保持现状 |
| `HNOs2ECx64.sys`、`MonProcessX64.sys`、`OS2SOC.sys` | 内核驱动 | — | EC/硬件访问 | 保留 |
| `Dokan2.sys` | 内核驱动 | — | TrustCircle 文件驱动；Mountain Duck 可能使用 | 保留 |

## IFEO 关闭的可选模块

| 组件 | 约内存 | 作用 | IFEO |
|---|---:|---|---|
| `HnTrustCircleService.exe` | 150MB | 多屏协同/信任环/投屏 | 已挡 |
| `HnExScreen.exe` | 37MB | 扩展屏（TrustCircle 子进程） | 已挡 |
| `HnCloudService.exe` | 40MB | 荣耀云/备份/同步 | 已挡 |
| `MBAAntiVirus.exe` | 0 | 管家 AV UI；QAX 卸载后可能不存在 | 预防性已挡 |
| `HiViewEngine.exe` | 31MB | HiView 日志/DFX 上报；文件在 TrustCircle，但由 `PCManagerMainService` 直接拉起 | 已挡 |

早期连消息中心一起挡时约 **265MB**；现在有意保留消息中心，实际数字以 `check-state.ps1` 为准。被挡的 exe 不会再启动，但文件、驱动、`Dokan2` 都保留。

## 有意保留的消息中心

| 组件 | 约内存 | 为什么不挡 |
|---|---:|---|
| `MBAMessageCenter.exe` | 99MB | 宿主了 `MBAMessageCenter.ControlCenter` 插件；挡掉后“设置 → 电源安全管理”无法切换挡位，只能固定一挡。开机偶发 `0xc000000d`（`ntdll.dll`）崩溃，但保留后仍能正常服务。 |
| `MBAProcessWatcher.exe` | 25MB | `PCManagerMainService_component.xml` 把它列为保活/停止服务时要结束的进程，是消息中心的看护；挡掉后崩溃不会被重新拉起。 |

## 其他组件

| 组件 | 状态 | 说明 |
|---|---|---|
| `QAXDefender.SDK` | Stopped / Disabled | QAX 残留壳，0.4MB `qspublic`；可禁用/删除 |
| `QaxEngManager` | 已删除 | 奇安信引擎服务 |
| `OrayIddDriver Device` | Disabled | 向日葵虚拟显示器；不用向日葵可卸载 |
| `Honor Virtual Display Device` | Disabled | 荣耀虚拟显示器；TrustCircle 被挡后不会重新启用 |
| `OrayUSBVHCI` / `OrayVGC` | Running | 向日葵虚拟 USB/手柄驱动；不用可随向日葵卸载 |
| `PCManagerTray.exe` | 未运行 | 旧版托盘；20.0.0.60 实际用 `ControlCenterTrayUI.exe` |
| `HnLcdEnhancement` | 未运行 | 显示增强组件，按需启动 |

## IFEO 的 exe 名单

```
HnTrustCircleService.exe
HnExScreen.exe
HnCloudService.exe
MBAAntiVirus.exe
HiViewEngine.exe
```

注册表位置：

```
HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\<exe>
HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\<exe>
Debugger = C:\Windows\System32\systray.exe
```

`systray.exe` 会让目标 exe 启动后立即退出；不是删除文件，也不是停掉 `PCManagerMainService`。

## 为什么不改配置文件

`C:\Program Files\HONOR\BasicService\config\plugincfg_trustcircleservice.xml`、`plugincfg_hncloudservice.xml` 里每个插件都是 `<open>1</open>`；理论上能减少加载，但这是程序文件，PC Manager 更新/修复会覆盖，且可能让管家报错。IFEO 更可逆，也更容易恢复。

## 已确认的注册表开关

`HKCU\SOFTWARE\HONOR\PCManager\Synergy` 里：

- `VirtualDeviceSwitch=0`
- `SuperTerminalCanRun=0`
- `SuperHandoffSwitch=0`
- `NetworkSharingSwitch=0`
- `SuperNotificationSwitch=0`

这些功能已经是关的，但 `HnTrustCircleService` 宿主仍会启动，所以设置里没有入口能停进程。IFEO 是针对宿主的补充。

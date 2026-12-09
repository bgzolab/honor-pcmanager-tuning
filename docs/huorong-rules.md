# 火绒 6.0 自定义 HIPS 规则

`rules/huorong-hips-rules.json` 是给火绒 6.x 用的一组自定义规则，共 22 条，默认启用 19 条、关闭 3 条。

它不替代火绒的病毒防护，也不是“万能防毒包”，只补内置防护没覆盖的行为：Office 拉起脚本宿主、脚本宿主偷浏览器数据、伪装文档、辅助功能后门、UAC 绕过等。内置防护已经覆盖的启动项、IFEO、hosts、MBR、certutil 下载等，这里不重复。

## 适用版本

- 火绒安全软件 6.x（作者机器：6.0.13.4）
- Windows 10 / 11
- 火绒 5.0 不保证能用；6.0 的规则文件多了 `cmdline`、`p_procname`、`p_cmdline`、`res_cmdline` 字段

## 导入前

先导出你现有的自定义规则：自定义规则 → 导出。导入是追加/合并，不是替换；已有规则多的话先留一份。

## 导入

1. 火绒主界面 → 防护中心 → 高级防护 → 自定义规则，打开开关。
2. 点“自定义规则”右侧的设置 → 导入 → 选 `rules/huorong-hips-rules.json`。
3. 导入后确认：19 条启用，3 条关闭：`[严格] 文档被追加扩展名`、`[脚本] PowerShell 改服务关键值`、`[脚本] PowerShell 7 改服务关键值`。
4. “自动处理”页不用导入；本仓库不带 `auto.json`，弹窗时选“允许并记住”即可。

更新已有规则时，导入只追加、不按 JSON 里的 `id` 覆盖。先导出备份，删掉旧的本仓库规则，再导入新文件，避免两套规则同时弹窗。

## 规则在做什么

| 规则 | 默认 | 触发条件 |
| --- | --- | --- |
| `[Office] Word / Excel / PowerPoint 拉起脚本宿主` | 询问 | Office 启动 PowerShell、cmd、mshta、wscript、cscript、regsvr32、rundll32、certutil、bitsadmin |
| `[Office] WPS 文字 / 表格 / 演示 拉起脚本宿主` | 询问 | 同上，针对 WPS |
| `[隐私] PowerShell / PowerShell 7 / WScript / CScript 读取浏览器数据` | 询问 | 读取 Chrome/Edge 的 Login Data、Cookies、Web Data、Local State，或 Firefox 的 logins.json、key4.db、cookies.sqlite（标准路径和 scoop persist 都算） |
| `[隐私] 保护 SSH 密钥与 psws 口令` | 询问 | 创建/修改/删除 `~\.ssh` 或 `dotfiles\psws` 下的内容；只保护写入，不监控读取 |
| `[勒索] 伪装文档双扩展名` | 询问 | 创建/改名/删除 `*.pdf.exe`、`*.docx.exe` 等；不监控 `.lnk`，见下 |
| `[严格] 文档被追加扩展名` | **关闭** | 创建/改名/删除 `*.docx.xxx` 等；备份软件也会触发，确认能接受再开 |
| `[系统] 辅助功能程序被替换` | 询问 | 修改/删除 sethc、utilman、osk、magnify、AtBroker、DisplaySwitch、Narrator |
| `[系统] Defender 排除项被修改` | 询问 | 写 Defender 的 Exclusions 或 Policies |
| `[系统] UAC 绕过注册表` | 询问 | 写 HKCU 下的 ms-settings、mscfile、exefile、Folder shell open command |
| `[脚本] mshta/wscript/cscript 启动` | 询问 | 任何程序启动 mshta 或 wscript；cscript 只在命令行含 `\Users\` 时询问，见下 |
| `[脚本] regsvr32 / rundll32 从下载目录加载 DLL` | 询问 | 从 Downloads 或 Desktop 读 dll/ocx |
| `[脚本] 阻止从回收站/卷影执行` | **阻止** | 从 `$Recycle.Bin`、`RECYCLER`、`System Volume Information` 启动程序 |
| `[脚本] PowerShell / PowerShell 7 改服务关键值` | **关闭** | 直接写 `Services` 下的 `ImagePath`、`ServiceDll`、`Parameters\ServiceDll`，不再管 `Start` 等普通值 |

完整路径见 `rules/huorong-hips-rules.json`。规则按程序拆开，实际名字是 `[Office] Word 拉起脚本宿主` 这种；表里把同类合并展示。

默认关闭的三条都在作者机器上误报/弹窗太频繁，规则内容仍保留在文件里；觉得能接受的话，单独把对应规则的 `power` 改成 `1` 即可，不用关整组自定义防护。

### 为什么不监控 `.lnk`

Windows 的「最近使用的文件」和跳转列表会为打开过的图片、文档自动生成 `photo.jpg.lnk` 这类快捷方式，看一次就建一次。原规则的 `*.jpg.lnk`、`*.pdf.lnk`、`*.docx.lnk` 会把这种正常行为当成双扩展名勒索，弹窗没完。真正的伪装是 `photo.jpg.exe`，所以这三条 policy 已删，其余 `*.exe` 模式照常询问。

### 为什么 cscript 只问用户目录

荣耀电脑管家的 `SystemDetectPlugin.dll` 会调用 `cscript.exe` 跑 `C:\Windows\SysWOW64\slmgr.vbs -dlv` 和 Office 的 `OSPP.VBS /dstatus`，只是查 Windows/Office 激活状态。全局拦 cscript 会周期性误报，所以只保留命令行里带 `\Users\` 的 cscript（Downloads、桌面、AppData 里的脚本）；系统目录和 Office 目录的脚本不触发。Office/WPS 文档拉起 cscript 仍由各自的规则询问。

### 为什么 PowerShell 服务规则关掉了

原来的 `HKLM\SYSTEM\CurrentControlSet\Services\*` 连 `Start`、`Tcpip\Parameters` 这类普通值都算，安装器和自己的调优都会弹；后来已经收窄到 `ImagePath`、`ServiceDll`、`Parameters\ServiceDll` 三个可持久化的值。即便这样还是嫌吵，现在默认关闭，想恢复就把 `9020`、`9021` 的 `power` 改回 `1`。

### 保护 .ssh 和 psws

`[隐私] 保护 SSH 密钥与 psws 口令` 用 `*\Users\*\.ssh\*` 和 `*\dotfiles\psws\*`，不写死用户名。它只监控创建/修改/删除；读取监控会让 `ssh.exe` 连接新主机、编辑器、备份和 PowerShell 每次读取都弹窗，所以没加。

第一次生成密钥、改 ssh 配置或编辑 psws 时会弹窗。确认发起程序是自己用的 ssh、编辑器或 git 后再选“允许并记住”；不认识就阻止。

## scoop 用户看这里

规则匹配的是进程路径和文件/注册表路径，不区分软件是 exe 安装还是 scoop 安装。用实际目录验证过：

| 位置 | 是否覆盖 |
| --- | --- |
| Chrome/Edge 标准 `User Data` | 是 |
| `scoop\persist\chromium\User Data`、`ungoogled-chromium\User Data` | 是，`*\User Data\*` 不要求固定父目录 |
| `scoop\persist\firefox-*\...\logins.json`、`key4.db`、`cookies.sqlite` | 是，按文件名匹配 |
| `scoop\apps\<app>\current\...` 里的程序启动 | 不按安装位置判断信任，没有目录白名单/黑名单 |
| scoop 里的 Python / Node / Bun 读浏览器数据 | 不拦；只把 PowerShell、pwsh、wscript、cscript 当脚本宿主 |
| regsvr32 / rundll32 从 `scoop\apps`、`scoop\persist` 加载 DLL | 不拦；只限 Downloads 和 Desktop，避免安装器误报 |

`scoop\apps\<app>\current` 在升级时会指向新版本，`persist` 不会；规则在运行时按实际路径匹配，所以升级不影响，也不用改规则。

## 处理方式

- **询问**（默认）：弹窗，等你选允许/阻止。适合可能误报的行为。
- **阻止**：直接拦，不弹窗。只有 `[脚本] 阻止从回收站/卷影执行` 用这个。

想更严：把某条规则的“询问”改成“阻止”。想少弹窗：关掉对应规则，不要关整个自定义防护。

## 弹窗了怎么办

1. 先看“发起程序”是不是你刚打开的东西。
2. 是你自己运行的安装器/脚本 → 允许，可勾选“记住”。
3. 不是你启动的，尤其是 Office 文档、下载的 PDF、陌生脚本 → 阻止，然后全盘扫描。
4. 同一条规则一天弹很多次 → 说明它不适合你的用法，关掉这一条，别把整组关掉。

## 为什么没有照搬现成规则包

- 火绒 6 的“系统防护 → 基础防护”已经覆盖大部分经典规则：Run/RunOnce、IFEO Debugger、AppInit_DLLs、Winlogon、hosts、MBR、certutil/bitsadmin 下载、mshta/PowerShell 可疑命令行、vssadmin 删除等。再抄一遍只会双弹窗。
- 老规则包的路径停在 Windows 7/10 和 Office 2016：`*\Windows\Sys?????\*.exe`、旧版浏览器目录、`EQNEDT32.EXE` 等，在 11 上不是不触发，就是误报。
- 大量“禁止 XX 安装”是按品牌列路径，软件改名/换目录就失效，还会挡住正常安装。本仓库不维护品牌黑名单。
- 许可证：JerryLinLinLin 和 XPancc 的规则是 GPL-3.0，tutugreen 和 pansila gist 没有许可证，直接复制会有许可证问题（本仓库是 MIT）。这里的规则是重写的，只参考行为思路和 6.0 字段格式（Linzh7 是 MIT）。

## 自己加一条：保护目录

比如保护 `D:\work` 不被随便改：

```json
{
  "id": 9101,
  "power": 1,
  "name": "[自定义] 保护工作目录",
  "procname": "*",
  "cmdline": "*",
  "p_procname": "*",
  "p_cmdline": "*",
  "treatment": 1,
  "policies": [
    {
      "montype": 1,
      "action_type": 13,
      "res_path": "D:\\work\\*",
      "res_cmdline": "*"
    }
  ]
}
```

- `id` 不能和现有规则重复。
- `montype`：0 程序执行，1 文件，2 注册表。
- `action_type`：1 创建，2 读取，4 修改，8 删除，16 执行；可以相加，13 = 创建+修改+删除。
- `treatment`：1 询问，3 阻止。
- 改完先用 JSON 校验工具检查，再重新导入。

## 回滚

- 删除规则：自定义规则 → 选中 → 删除。
- 恢复导入前的状态：把导入前导出的规则文件再导入。
- 规则只存在火绒的 `hips.db` 里，不改系统文件；卸载火绒会一起清掉。

## 来源

- [JerryLinLinLin/Huorong-ATP-Rules](https://github.com/JerryLinLinLin/Huorong-ATP-Rules)（GPL-3.0）
- [Linzh7/Huorong-HIPS](https://github.com/Linzh7/Huorong-HIPS)（MIT）
- [XPancc/Huorong-Rules](https://github.com/XPancc/Huorong-Rules)（GPL-3.0）
- [12sdj/Huorong-Internet-Security-HIPSRules](https://github.com/12sdj/Huorong-Internet-Security-HIPSRules)（MIT）
- [tutugreen/Huorong-Rules](https://github.com/tutugreen/Huorong-Rules)
- [pansila 的 gist](https://gist.github.com/pansila/981708b1fa0ec75b93ef5e7d4bef8a74)

## 风险

- HIPS 只按进程路径和文件/注册表路径判断，不看代码签名、哈希或行为链；判断错就会放行或误拦。
- 阻止 Windows Update、驱动安装、安装器时，可能让更新或安装失败；不确定就选允许。
- 不要把自定义规则当唯一防护，火绒的实时防护和病毒库仍然要开。

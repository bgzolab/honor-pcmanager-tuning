# AGENTS.md

本仓库是公开的个人维护记录：HONOR MagicBook Pro 14 的电脑管家调优、奇安信 → 火绒迁移、可选的火绒 6.x HIPS 规则。不是官方支持，也不是通用恢复包。

- 公开地址：https://github.com/bgzolab/honor-pcmanager-tuning
- 默认分支：`main`
- 入口：`README.md`；动手前先读 `docs/known-issues.md`
- 没有 build/test/CI；验证方式见文末

## 语言

- 文档、README、`docs/`、规则说明用中文。
- commit message、代码注释、脚本输出用英文。
- 标识符、路径、注册表键、命令行参数保持原样，不要翻译。

## 仓库结构

```
README.md              入口和当前状态
docs/                  组件、火绒、备份、恢复、规则说明
rules/                 可直接导入的火绒 6.x 规则
scripts/               备份、只读检查、改系统的脚本
backups/               本地备份，已忽略，不公开
```

README 的“当前状态”和实测内存数字是作者机器的一次快照，不是通用默认值；不要凭空更新实测值。

## 不要碰

- 不要提交 `backups/`、`docs/analysis.md`、`scripts/ifeo-backup.json`；它们被 `.gitignore` 忽略，只留在本机。
- 不要在仓库执行 `git clean -fdx`，否则本地 `backups/` 会被删掉。
- 不要把作者机器的用户名、设备 ID、序列号、备份哈希写进公开文件；示例路径用 `<version>`、`<date>` 这类占位符。
- 不要运行会改系统的脚本，除非用户明确要求：`disable-honor-extras.ps1`、`restore-honor-extras.ps1`、`restore-from-backup.ps1`、`cleanup-qax.ps1`、`set-update-manual.ps1`。
- 不要把 GPL-3.0 或无许可证的规则包内容直接复制进 `rules/`；只参考行为思路，规则要重写。

## 脚本

- 用 PowerShell 7（`pwsh`），不要用 Windows PowerShell 5.1 写中文。
- 只读：`check-state.ps1`、`check-backup.ps1`。先跑 `pwsh -NoProfile -File .\scripts\check-state.ps1`。
- `backup-honor-pcmanager.ps1` 写 `backups/`；`-Archive` 额外生成 7z 和 SHA-256。
- 其余脚本运行即改系统，没有 dry-run：`disable-honor-extras.ps1`、`restore-honor-extras.ps1`、`set-update-manual.ps1`、`cleanup-qax.ps1`。不要在“先看看”时运行。
- `restore-from-backup.ps1` 是唯一支持 `-Confirm` 的：不加只打印计划；它只恢复文件和注册表，不恢复驱动。
- 新脚本：管理员权限显式检查；会改系统的默认只打印计划，加 `-Confirm` 才执行；输出、日志、注释用英文。

## 火绒规则

`rules/huorong-hips-rules.json` 是 `{ver, tag, data:[...]}`，规则在 `data`：

- `ver` 固定 `6.0`，`tag` 固定 `hipsuser`。
- 每条规则只放一个 `procname`；必须带 `cmdline`、`p_procname`、`p_cmdline`，每个 policy 带 `res_cmdline`，没用到的写 `"*"`。
- `id` 唯一，从 `9001` 起递增，不要复用现有编号。
- `power`：`1` 启用，`0` 关闭；默认只有 `[严格] 文档被追加扩展名` 是 `0`。
- `treatment`：`1` 询问，`3` 阻止。
- `montype`：`0` 程序执行，`1` 文件，`2` 注册表。
- `action_type`：`1` 创建，`2` 读取，`4` 修改，`8` 删除，`16` 执行；可以相加，`13` = 创建+修改+删除。
- 默认低噪音：只有“正常软件几乎不会做”的行为用 `treatment: 3`，其余用 `1`。
- 改完同步更新 `docs/huorong-rules.md` 的规则表和条数，以及 `README.md` 的规则条数；确认 `id` 唯一。

## 验证

没有 build/test/CI。改完至少跑：

```powershell
python -m json.tool .\rules\huorong-hips-rules.json > $null
git diff --check
```

作者机器大量软件用 scoop；规则路径要考虑 `scoop\persist`，但不要把 `scoop\apps`、`scoop\persist` 当成可信白名单。

## 提交

- 格式：`type(scope): subject`，例如 `fix(rules): cover scoop Firefox profiles`。
- 一次提交只做一件事，不要 squash 已有历史。
- 推送前确认 `git status` 干净、`git diff --check` 通过；不要提交 CRLF/BOM。

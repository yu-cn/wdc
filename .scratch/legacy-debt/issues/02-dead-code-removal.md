# 02 死代码清除——骨架期守卫、无人调用参数、孤儿规则、占位阶段

Status: done
Type: task

## 问题

2026-12-05 历史包袱分析逐项做了全仓引用核验，下列代码无任何调用方或不可达，属零行为影响的死代码：

- `bootstrap-main.ps1`：Stage 7「install-dotfiles.ps1 尚未创建（工单 02）」守卫——骨架期残留，该文件自 ef83bbb 起始终存在；Stage 3 域文件「尚未创建（后续工单）」守卫——`Get-WdcDomains` 已在域文件缺失时抛错，此分支不可达；Stage 4 单元素 `foreach`。
- `bootstrap.ps1`：`-ElevatedPass` 参数——48f2217 拆出入口层后提权重启直指 `bootstrap-main.ps1`（`$PSCommandPath`），全仓无带此参调用 `bootstrap.ps1` 之处。
- `scripts/lib/common.ps1`：`Invoke-Subscript` 的 `-ArgumentList`、`Test-WingetExitCode` 的 `upgrade` 枚举值、`Export-WdcPreInstallSnapshot` 的 `-Fresh` / `-Dir` / `-DomainFile`——全仓无调用方传入；其中 `-Fresh` 会把已应用值误存为 pre-install，是无人使用的危险开关。
- `.gitattributes`：`configs/vp-version text eol=lf` 规则——6578fef 删除该文件时提交说明写「.gitattributes 行退役」，diff 里实际只删了注释行。
- `scripts/install-dotfiles.ps1`：「3/3 WSL 侧」只打印一行 SKIP 的占位阶段。

## 内容

逐项删除；install-dotfiles 阶段重编号为 1/2、2/2；`.gitattributes` 首行理由同步改真（规则本身必要，勿删）。

## 验收

- [x] 删除后 `git grep` 复核无残留引用
- [x] `bootstrap-main.ps1 -ValidateOnly` 跑通；validate 全绿

## Comments

- 2026-12-05 实施完毕（入口参数 ce4449a、其余 c116e52）。删除：`-ElevatedPass` 参数与透传、Stage 3 / Stage 7 守卫、Stage 4 单元素 foreach、`Invoke-Subscript -ArgumentList`、`Test-WingetExitCode` 的 `upgrade` 枚举、`Export-WdcPreInstallSnapshot` 的 `-Fresh` / `-Dir` / `-DomainFile`、`.gitattributes` 的 `configs/vp-version` 规则（首行理由改真）、install-dotfiles「3/3 WSL 侧」占位阶段（重编号 1/2、2/2）。
- 验证：`git grep` 复核无残留引用；快照函数无参调用 5/5，且显式空 `param()` 拒绝旧参（`[CmdletBinding()]` 单独并不拒绝未知参数，实测后补）；Stage 各段体抽取执行 8/8（只验编排体，未触发真实安装）；`bootstrap.ps1` / `bootstrap-main.ps1 -ValidateOnly` 跑通（机器状态文件 mtime 前后一致）；validate 全绿。

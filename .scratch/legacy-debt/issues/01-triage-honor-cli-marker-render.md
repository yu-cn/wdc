# 01 triage 还原/吸收遵循 CLI 标记渲染

Status: ready-for-agent
Type: task

## 问题

v1-program 工单07（b35cced）给 bashrc 与 pwsh profile 加了 `wdc-cli:begin/end` 标记段：用户选择「不装」时渲染期剥除（`Get-DotfileRenderContent`）。但 `scripts/triage-dotfiles-drift.ps1` 的两个写动作仍是裸 `Copy-Item`，没有跟上这层变换——「六方共读同一变换」对写路径不成立。

2026-12-05 隔离沙箱实验（`LOCALAPPDATA` 重定向到临时目录，不触碰真实机器状态；两个模板均复现）：

| 场景 | install-dotfiles 渲染后 | triage 还原(r) 后 | triage 吸收(a) 后 |
| --- | --- | --- | --- |
| 不装 CLI（cli.json install=false） | ok | **drift**（被拒绝的 wdc-cli 段被装回） | **模板丢失 wdc-cli 标记** |
| 默认装 CLI（对照） | ok | ok | — |

工单07 只在默认路径上做过真机回归，「不装」路径从未实测。

## 内容

- `scripts/lib/dotfiles-map.ps1` 增 `Write-DotfileRender`（渲染写路径单一来源：标记模板写渲染内容、其余字节拷贝）与 `Test-DotfileAbsorbSafe`（吸收安全判定）；install-dotfiles 与 triage 还原同走此面。
- triage 还原：改走 `Write-DotfileRender` 并同步渲染账本。
- triage 吸收：标记模板在「不装 CLI」下拒绝回写并指路（手改模板后 commit）。
- 顺手：`bootstrap.ps1` 改选提示失实（「重跑 bootstrap 可改选」——实际只在 cli.json 缺失时才问）改为指向真实改选路径。

## 验收

- [ ] 隔离沙箱复跑：不装 CLI 路径下还原后状态回到 ok、落点不含 CLI 段；吸收被拒绝且模板标记完好；默认路径行为不变
- [ ] install-dotfiles 本机重跑幂等（写路径重构回归）；validate 全绿

## Comments

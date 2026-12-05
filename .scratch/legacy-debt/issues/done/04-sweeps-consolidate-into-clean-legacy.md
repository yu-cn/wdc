# 04 fragments / vp 随航清扫并入 clean-legacy（Stage 5 只剩 VSCode 商店版）

Status: done
Type: task

## 问题

`scripts/remove-leftovers.ps1` 的 1/3（WT fragments：ComfortShell/DevConfig 与本仓 ADR-0006 退役片段）与 2/3（vp 退役迁移：三布局目录 + 用户 PATH）对象已基本消失：

- 本仓片段机制 10-22 退役（ADR-0006），早于首个 tag v0.1.0；ComfortShell/DevConfig 是上游项目在主人机上的残留，按 ADR-0007 自己的划分属机器史；
- vp 换轨清理，主人两机 2026-11-01 终局收口（工单39）。

同一份路径清单在 `scripts/clean-legacy.ps1` 的 2/8、3/8 另有一份实现（注释互指「同清单」），靠手工同步。exit-mechanism spec 把前者定位「随航清理」、后者「显式全量扫」，并存是有意的——但随航两段的对象已过期。更要紧的是 vp 段从未进入披露面：README、GLOSSARY、ADR-0007 均称清单「只含两类」，自行使用 vp 的 fork 用户会在不知情下被删目录，与 ADR-0007「清单外一概不碰」相悖。

## 内容

fragments 与 vp 两段撤出 bootstrap 常驻路径（Stage 5），只留在 `clean-legacy`——按签名清扫历史残留本就是它的设计归宿（默认只报告，`-Fix` 才清 SafeToFix 项）。Stage 5 只剩 VSCode 商店 MSIX（新机器上真实存在的迁移冲突）。同步：`clean-legacy` 两节注释（不再互指同清单）、`bootstrap-main.ps1` Stage 5 注释与标签、README 三处披露、GLOSSARY「移除清单」词条、ADR-0007 修订标注。

**存量机影响**：≤v0.8.0 升级用户的 vp / fragment 清理不再随 bootstrap 自动发生——`docs/upgrade-v1.md` 既有步骤「扫一遍 `wdc clean-legacy`，确认后 `-Fix` 清安全项」正是这条路径；`wdc exit` T2 仍自动跑 `clean-legacy -Fix`，不受影响。

## 验收

- [x] `remove-leftovers.ps1` 本机实跑：仅 VSCode 节、零变更
- [x] `clean-legacy.ps1` 报告模式本机实跑：八节照常、零变更
- [x] fresh-machine 幂等腿的 `[CHANGED]` 判定面不受影响（两段此前在全新 runner 上恒为 OK 行）
- [x] validate 全绿

## Comments

- 2026-12-05 实施完毕（c52217a）。`scripts/remove-leftovers.ps1` 只剩 VSCode 商店 MSIX 一节（「移除清单 1/1」）；`clean-legacy` 2/8、3/8 成为唯一清扫面；bootstrap-main Stage 5 标签与注释、README 三处披露、GLOSSARY「移除清单」词条、ADR-0007 修订标注同批。
- 验证：`remove-leftovers.ps1` 本机实跑仅 VSCode 节、零变更；`clean-legacy.ps1` 报告模式八节零发现；validate 全绿。
- fresh-machine 幂等腿：按代码走查成立——两段在全新 runner 上无对象可清、恒为 OK 行，移出常驻路径不改变 `[CHANGED]` 判定面；CI 实证待下次 fresh-machine 跑（手动触发，本批未跑）后回填 run id。

# 07 口径清尾续批：活文档契约兑现与史档推翻标注

Status: done
Type: task

## 问题

`onboarding-simplification/工单01–05` 收口后复核，剩余三类可安全推进的尾巴（均不涉及同源拷贝、ADR 本体立场、P2 结构性决策）：

1. **活文档与现行事实不符**：`README.md` 常用命令表只列 9 个词（缺 `audit`/`upgrade-git`/`version`），未兑现 `.scratch/cli-ux-batch/spec.md:26`「门面（README 命令表）随收口同步」；`docs/upgrade-v1.md` 的「新能力速览」把 `wdc exit` 写成 `[-KeepTools] [-Yes]`，漏 `-WithWsl`（ADR-0010 修订标注已随 1.0.0 补入）；`GLOSSARY.md`「双边最优化」词条说契约最小面 2 项，`docs/wsl-and-ldc.md:31` 说 3 项（+ cli-parity UX 约定层，后者为现行）。
2. **史档正文与现行状态并存但无标注**：`docs/upstream-ledger.md:3` 封卷段仍写「check-upstream 留作历史工具」（12-05 已删，`:5` 才说明）；`.scratch/git-free-quickstart/spec.md:16` 与 `issues/done/01:10` 的「get.ps1 保持 UTF-8 BOM」旧验收项已被坑16 终局（纯 ASCII 无 BOM）推翻；`.scratch/pwsh-startup/spec.md:43-47`「漂移检查延后…动它是产品决策」已被 `2673ba6`（ADR-0009 修订标注）推翻；`docs/research/v1-comparison.md` 的「吸收中（W-A）/纲领已批」是 11-21 Phase 1 快照，v1.0.0 已发；`.scratch/dev-env/issues/done/33-...` 末条仍记「Chrome 假阳性仍未解、状态维持 ready-for-human」，而 10-26 已自愈、11-21 chrome 域已除名。
3. **票面卫生**：`.scratch/dev-env/issues/done/43-...` 有重复的 `## Comments` 标题与首条子弹；`docs/agents/collaboration.md` 坑档缺一句总括的史档阅读提示。

另：本批模板注释变更造成 LETH 本机 `wdc status -Json` 显示 1 项落点漂移（`windows/pwsh-profile.ps1`），需按 README 官方入口 `pwsh scripts/install-dotfiles.ps1` 局部重渲染收口（不跑全量 `wdc sync`——会弹 UAC 且触发工具链收敛）。

## 内容

1. README 命令表补齐 12 命令；`docs/upgrade-v1.md` 速览补 `-WithWsl`；`GLOSSARY.md` 词条补第三项契约最小面并注明日期。
2. 史档**只加注记不改正文**：封卷段/旧验收项/「明确不动」段/对照表/归档票各加「已不现行」或「现状」注记，指向正典（ADR 修订标注、坑档根治标注、CHANGELOG 版本节）。
3. `docs/agents/collaboration.md` 已知坑节开头加史档阅读总注；`dev-env/43` 删重复 `## Comments` 段。
4. 本机局部重渲染，复核 `wdc status -Json` 漂移归零、`wdc verify -Quick` 全绿。

## 边界

- 不动 `docs/dev-standard.md` / `docs/changelog-standard.md` / `docs/cli-parity.md`（LDC 主作者位同源拷贝）。
- 不动 ADR 本体立场与「拒绝的替代」段落；不改 `.scratch/` 归档票正文（仅追加 Comments 注记）。
- 不裁定 `onboarding-simplification/工单06`（P2 结构性/跨仓改动仍 `ready-for-human`）。
- 归档票中 21 张未勾选验收框（84 个）属史档现状，不代主人勾箱。

## 验收

- [x] 三处活文档口径与现行代码/契约一致
- [x] 史档注记齐备且正文零删改（git diff 复核）
- [x] 本机 `wdc status -Json` 漂移归零、`wdc verify -Quick` 全绿
- [x] `pwsh validate.ps1` 全绿、全仓 markdown 断链 0、CI 绿

## Comments

- 2026-12-19（会话开票）：依据 `onboarding-simplification` 考古报告 §4 口径漂移清单的剩余项与 `wdc-archive-governance-trap`（档案型治理：真相在修订/根治标注）的口径；本票是续批，不新立决策。
- 2026-12-19（实施会话收口）：`958f50e`（README 12 命令 / upgrade-v1 -WithWsl / GLOSSARY 第三项）、`99dc64b`（5 处史档注记 + 坑档总注 + 工单43 重复段清理）落地；史档正文零删改经 `git diff --numstat` 复核（删行仅工单43 的 3 行重复段）。本机 `pwsh scripts/install-dotfiles.ps1` 局部重渲染：仅 `Microsoft.PowerShell_profile.ps1` 判 `template-update` 直接覆盖、无 `.bak`，其余落点全幂等跳过；`wdc status -Json` 漂移归零、`wdc verify -Quick` 全绿。未实测项：其他机器（ASUS）的落点重渲染仍待各自 `wdc sync`（ADR-0009 漂移合法，不代跑）；`wdc sync` 锁占用分支、MSI 形态分支、发版前 full-loop 全环腿仍属既有未实测项。
- 2026-12-19（锚点订正）：本票与 spec 中三笔哈希随「未推送本地提交重放到 `32adad6` 之上」更新（原哈希未进入过远端，不构成已推送历史回改）；merge commit 仍为 0。

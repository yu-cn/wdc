# 45: LETH inventory 反向吸收欠账（须在 LETH 机器会话执行）

**What to build:** README「新开发机接入」第 3 步（反向吸收：inventory 存档 + 主人按 ADR-0003 判据定夺）在 **LETH 从未执行**——`.scratch/` 仅 ASUS 存档两份（20261019、20261107 刷新）。**执行环境：LETH 机器会话**（inventory 只能清点本机；ASUS/其它机器会话扫到本票请跳过，勿在非 LETH 机器执行）。步骤：① LETH 上跑 `pwsh scripts/inventory-machine.ps1 > .scratch/inventory-LETH-<日期>.md` → commit + push；② 主人对账定夺——`wdc audit` 自装未声明面为候选清单，LETH/ASUS 双机自装交集是通用核心候选的天然试验场（ADR-0003 判据：某项只要存在「某台机器不需要」的情形即出局，归机器自留地）。

**Blocked by:** None

**Status:** done

- [x] ① LETH 会话跑 inventory 存档 + commit + push
- [x] ② 主人对账定夺（audit 自装面 vs ADR-0003 判据）；**无吸收项**——configs/dotfiles 与 CHANGELOG 均无需改动

## Comments

- 2026-11-07（ASUS 会话，开单）：同批刷新了 ASUS 存档（inventory-ASUS-20261107.md，149 行，Git 2.56.0.4 后状态）+ audit 对账：已声明未装零项（声明面全核销）、自装未声明 53 项候选已报主人（倾向全部维持机器自留地：Typora 系红线自留、Lark/PotPlayer/ExpressVPN 属个人软件、7zip/eza/FFmpeg 等非「新机 bootstrap 即必备」）。
- 2026-11-07（LETH 会话，① 完成）：`pwsh scripts/inventory-machine.ps1` 清点 153 行存档 `.scratch/inventory-LETH-20261107.md`（UTF-8，Git 2.56.0.4 后状态），commit 3e2157b 已 push（pre-commit validate 全绿）。当日背景：LETH 同会话完成 v0.13.0 双仓更新+验证（详见会话实录；mise winget 单元受 agent shim 锁结构性欠账、uv 双装 `.local/bin` 遮蔽 winget 版为已知 triage 候选——对账 ② 时可并入考量）。
- 2026-12-19（会话补注，事实自查、不替主人定夺）：`docs/research/v1-comparison.md` 已给出「自装面≈纯机器自留地，无应吸收进声明的漏网（67 项全表主人扫一眼确认即可）」的结论，`.scratch/v1-program/spec.md` 记 P0 完成，① 已于 2026-11-07 完成（本票 Comments）。② 仍待环境主人核销——本票维持 `ready-for-human`，不代为勾箱；`onboarding-simplification` 票06 另列结构性与跨仓待裁定项。
- 2026-12-19（事实核对，不替主人定夺）：`pwsh scripts/audit-machine.ps1` 只读实跑——已声明未装**零项**（19 个声明包 Id 全部核销）、自装未声明 **71 项**准入候选（`v1-comparison.md` 11-21 快照为 67 项，差额属机器自装面自然演进），样例头部十项全为个人软件（aDrive / 钉钉 / 夸克 / Typora / 百度网盘 / B站 / 豆包 / 飞书 / PotPlayer / UniGetUI），与「自装面≈纯机器自留地、无应吸收进声明的漏网」的结论一致；`docs/research/v1-comparison.md` 的 ADR-0003 双轴判据（每机都需要 + 开发环境相关）对这批候选无例外。② 的核销仍归环境主人——本票维持 `ready-for-human`，不代勾箱；若主人确认，只需在 Comments 记一句结论并勾 ② 归档即可，无需改 configs/dotfiles。
- 2026-12-19（**主人确认，核销**）：环境主人「确认」对账定夺——按 `docs/research/v1-comparison.md` 的结论与本票 12-19 事实核对（audit 已声明未装零项、自装未声明 71 项全属机器自留地），**无应吸收进声明的漏网**：ADR-0003 双轴判据（每机都需要 + 开发环境相关）对这批候选无例外，`configs/` 与 `dotfiles/` 不变、CHANGELOG 无需记账。LETH/ASUS 双机自装交集不构成通用核心候选；上票提到的 mise shim 锁与 uv 双装遮蔽属各自既有 triage 候选，不在本票吸收面。② 勾选、`Status: done`、移入 `issues/done/`；此后 `.scratch/` frontier 为空。

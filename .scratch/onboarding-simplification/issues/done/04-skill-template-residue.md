# 04 技能模板零实例段清尾与标签词表口径

Status: done
Type: task

## 问题

`docs/agents/issue-tracker.md` 的 Wayfinding 段（`map.md`、`claimed`/`resolved`、`Frontier`、工单 `Type:` 行）在仓内零实例；`docs/agents/domain.md` 描述多上下文 `GLOSSARY-MAP.md` 结构与 `ADR-0007（事件溯源订单）` 示例，与 `AGENTS.md`「单一上下文」相反；`docs/agents/triage-labels.md` 五标签词表与 102 张票面实况（`done`×100 / `wontfix`×1 / `ready-for-human`×1）不一致。

## 内容

1. 删零实例的 Wayfinding 段与多上下文结构段，把 `domain.md` 收窄到本仓单一上下文；「标记 ADR 冲突」示例换成真实 ADR。
2. `triage-labels.md` 补注：五标签是技能沟通的角色词表，票面终态用 `done` / `wontfix`；`issue-tracker.md` 补「`Status:` 行」与 `**Status:**` 两种既存形态的说明。
3. 保留「技能说『发布到 issue tracker』时」等仍在用的适配段。

## 验收

- [x] 模板占位文（事件溯源订单、map.md、claimed/resolved）零残留
- [x] 五标签表与票面终态不再互相打架
- [x] `pwsh validate.ps1` 全绿

## Comments

- 2026-12-19（会话开票）：只删零实例段，不动 AGENTS 指向的四条契约与协作规矩。
- 2026-12-19（实施会话收口）：`2ee8125` 删 Wayfinding 段、多上下文结构与「事件溯源订单」示例；`domain.md` 收窄单一上下文（`ae3176d`）；五标签补注 `done`/`wontfix` 终态。验证：模板占位文 grep 零命中，`pwsh validate.ps1` 全绿。

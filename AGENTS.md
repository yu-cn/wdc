# Agent 技能

## 现行事实入口

[`docs/state-of-the-union.md`](docs/state-of-the-union.md) 是「现在是什么」的唯一入口（现行声明面 / 阶段 / 命令 / 状态面 / ADR 现状 / 双仓边界）；ADR 与 `.scratch/` 是历史档案，遇冲突以该文 + 现行代码为准。在任何机器上驱动 WDC 工作前先读它。

## 工单跟踪（issue tracker）

工单以本地 markdown 文件记录在本仓库 `.scratch/<feature>/` 下。见 `docs/agents/issue-tracker.md`。

## 分诊标签（triage labels）

默认五标签词表：`needs-triage`、`needs-info`、`ready-for-agent`、`ready-for-human`、`wontfix`。见 `docs/agents/triage-labels.md`。

## 领域文档（domain docs）

单一上下文：仓库根一个 `GLOSSARY.md` 与 `docs/adr/`。见 `docs/agents/domain.md`。

## 开发规范（dev standard）

内部开发规范：`docs/dev-standard.md`（双仓同源拷贝，主作者位在 LDC，LDC 侧 ADR-0012）——分支提交 / 工单 / ADR / 质量关卡 / 版本发布 / 双仓统筹 / 供应链以它为准。CHANGELOG 格式规范：`docs/changelog-standard.md`（Keep a Changelog 2.0.0 中文化改造版，双仓同源拷贝，同批守护）。

## 协作规矩与已知坑

协作规矩（一次一问、事实自查、决策归环境主人）与已知机器坑都在 `docs/agents/collaboration.md`——在任何机器上驱动 WDC 工作前先读它。机器对等（GLOSSARY「机器对等」词条）：规则属于仓库，绝不存单机 agent 记忆。

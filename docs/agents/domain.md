# 领域文档（Domain Docs）

工程技能在探索代码库时应如何消费本仓库的领域文档。**本仓是单一上下文**：仓库根一个 `GLOSSARY.md` + `docs/adr/`，无 `GLOSSARY-MAP.md`、无上下文级 ADR 目录。

## 探索前先读

- **`docs/state-of-the-union.md`**：现行事实唯一入口（现行声明面 / 7 阶段 / 12 命令 / 机器状态面 / ADR 现状 / 双仓边界）。先读它再读任何 ADR——ADR 正文记立项立场，现行结论在「现行摘要」头与「修订标注」里。
- **`GLOSSARY.md`**：术语与 `Avoid` 反义约束。
- **`docs/adr/`**：读涉及你将工作区域的 ADR，连同其修订标注。

这些文件若不存在，**静默继续**。不要提示缺失，也不要建议先行创建——`/domain-modeling` 技能（经 `/grill-with-docs`、`/improve-codebase-architecture` 触达）会在术语或决策真正落定时惰性创建。

## 文件结构

```
/
├── GLOSSARY.md
├── docs/
│   ├── state-of-the-union.md           ← 现行事实
│   ├── adr/                            ← 决策史（含修订标注）
│   └── agents/                         ← 技能适配与协作规矩
└── .scratch/                           ← 工单与规格（史档）
```

## 使用词汇表的用语

产出物命名领域概念时（工单标题、重构提案、假设、测试名），使用 `GLOSSARY.md` 定义的术语，不漂移到词汇表明确 Avoid 的同义词。

若所需概念尚不在词汇表中，这是一个信号：要么你在发明项目不用的语言（重新考虑），要么存在真实缺口（记给 `/domain-modeling`）。

## 标记 ADR 冲突

产出与既有 ADR 矛盾时，显式指出而非静默覆盖：

> _与 [ADR-0003 通用核心判据](../adr/0003-universal-core-only.md) 矛盾，但值得重启，因为……_

冲突判定以 `docs/state-of-the-union.md` 的 ADR 现状表与 ADR 的「现行摘要」头为准——别把已被修订标注推翻的正文当现行立场。

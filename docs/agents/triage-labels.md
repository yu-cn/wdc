# 分诊标签（Triage Labels）

各技能以五个规范分诊角色沟通。本文件把角色映射为本仓库工单实际使用的标签字符串。

| mattpocock/skills 的角色 | 本仓库标签 | 含义 |
| --- | --- | --- |
| `needs-triage` | `needs-triage` | 待维护者评估 |
| `needs-info` | `needs-info` | 等待报告者补充信息 |
| `ready-for-agent` | `ready-for-agent` | 规格完整，可交给 AFK agent 执行 |
| `ready-for-human` | `ready-for-human` | 需要人来实现 |
| `wontfix` | `wontfix` | 不予处理 |

技能提到某角色时（如「打上 AFK-ready 分诊标签」），使用本表对应的标签字符串。

「本仓库标签」列按实际使用的词表维护。

> **口径说明**：五标签是技能沟通的**角色词表**；工单收口后的终态用 `done`（归档）或 `wontfix`（不予处理），两者不属五标签、不在分诊流转面。票面 `Status:` 行与 `**Status:**` 两种写法均既存，见 `issue-tracker.md`。

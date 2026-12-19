# 01 现行事实入口、ADR 现状头与契约指针

Status: done
Type: task

## 问题

认知成本评估：接手者要读 21 份文件 / 约 1.9 万汉字（AGENTS 指向的契约集 + GLOSSARY + README + 11 份 ADR）才知道「哪些设计仍现行」。ADR 用「修订标注」记录演化而不改本体，正文里已失效的表述仍完整保留（`docs/adr/0010-*:7` 还写「VSCode 扩展逐个卸载」，`docs/adr/0002-*:6` 还写「nvm/uv 具体版本安装」）——最大风险是把错的那一版当现行。

## 内容

1. 新增 `docs/state-of-the-union.md`：一页现行事实（3 域 / 7 阶段 / 12 命令 / 机器状态面 / 双仓边界 / ADR 现状清单），开头写明「ADR 正文 + 修订标注 = 历史，本文 = 现状」。
2. 11 份 ADR 各加「现行摘要」头：`Status: current / amended` + 现行结论 + 修订标注索引；已失效段落就地标 `（已不现行，见修订标注）`。
3. `AGENTS.md` 加现行事实入口指针；`docs/agents/domain.md` 的「探索前先读」纳入该入口；README「文档」节加链。

## 验收

- [x] `docs/state-of-the-union.md` 落仓，与现行脚本/配置/ADR 逐项核对无第二份冲突事实
- [x] 11 份 ADR 状态头齐备，本体立场与「拒绝的替代」段落零删改
- [x] AGENTS / domain / README 指针到位
- [x] `pwsh validate.ps1` 全绿

## Comments

- 2026-12-19（会话开票）：依据架构考古报告 P0-1/P0-2；ADR 不是双仓同源拷贝，可单方面改。
- 2026-12-19（实施会话收口）：`ae3176d` 落仓；11 份 ADR 状态头与失效段落标注同批，`AGENTS.md`/`domain.md`/README 指针到位。验证：`pwsh validate.ps1` 全绿。未实测：新文档在双仓 guard 周检中的表现（本仓文档非同源拷贝，guard 只核三份）。

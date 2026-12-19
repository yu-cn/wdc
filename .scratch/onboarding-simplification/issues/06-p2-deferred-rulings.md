# 06 P2 结构性与跨仓改动——待环境主人裁定

**What to build:** 考古报告 P2 四项，本次会话按「决策归环境主人」只开票不动，逐项附事实与倾向供一次性裁定：

1. `.scratch` 归档分层：122 份 md / 约 6 万汉字，其中 `issues/done/` 占 75% 字节、4 份 inventory 快照占 11%，当前会话真正要消费的不足 3%。倾向＝移到 `archive/` 分支或 `docs/archive/` + `ARCHIVE.md` 索引，默认工作树只留 frontier 与活 spec；前提＝`dev-standard.md:24`「工单即档案，不删除」语义不变、`validate.yml` 的 paths 过滤与 README fork 清单同步、75 次 `git mv` 历史引用不回改。
2. `clean-legacy` 老签名分档：8 类签名中 5 类只报告，WT fragments（10-22 退役）/ vp（10-31）/ Cascadia per-user 字体属存量机残留。倾向＝先分 `-Legacy` 档，两台机器 + CI runner 全零发现后再退役；前提＝`wdc exit` T2 的 `-Fix` 调用语义复核。
3. 命令面职责收敛（`status` / `plan` / `audit` / `verify` 四个只读诊断有重叠）：牵动 12 命令表、3 个补全解析器、`docs/cli-parity.md` 契约、Tab 解析、README 与 LDC 侧。倾向＝维持现状；若要做须按 dev-standard §3 先写 ADR、LDC 先行、双仓按序推进绝不并行。
4. 双仓同源拷贝治理（三份文档主作者位在 LDC、周检 guard、两仓 validate 断言）：若 LDC 会话不再活跃，可改成 WDC 单仓正典 + 生成式同步。倾向＝不动，属 dev-standard §6 治理决策，需 ADR + 环境主人定夺。

**Blocked by:** None

**Status:** ready-for-human

- [ ] 主人逐项裁定（做 / 不做 / 另议），结论记入本票 Comments
- [ ] 裁定为「做」的项按 dev-standard §3 先写 ADR 再动代码，跨仓改动按序推进

## Comments

- 2026-12-19（会话开票）：依据架构考古报告 P2 与 `.scratch/legacy-debt/spec.md` 的边界口径；本票是唯一留在 frontier 的待裁定项，不参与实施会话的收口归档。
- 2026-12-19（事实补注，不代主人定夺）：LDC 侧接手成本评估落地批（`ldc eaa34a8`，WDC 同源同步 `32adad6`）已随 LDC ADR-0026 退役 ldc 的收敛账本快速路径、ADR-0028 定义 apt 只卸 root 记账包，`docs/cli-parity.md` 的 sync/exit 行按各自表述更新；本票 #3（命令面职责收敛）与 #4（同源拷贝治理）的跨仓前提因此有变化，供裁定时参考。WDC 侧命令面与快速路径未变，现行口径见 `docs/state-of-the-union.md`。本票维持 `ready-for-human`。

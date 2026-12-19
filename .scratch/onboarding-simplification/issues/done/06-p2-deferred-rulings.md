# 06 P2 结构性与跨仓改动——待环境主人裁定

**What to build:** 考古报告 P2 四项，本次会话按「决策归环境主人」只开票不动，逐项附事实与倾向供一次性裁定：

1. `.scratch` 归档分层：122 份 md / 约 6 万汉字，其中 `issues/done/` 占 75% 字节、4 份 inventory 快照占 11%，当前会话真正要消费的不足 3%。倾向＝移到 `archive/` 分支或 `docs/archive/` + `ARCHIVE.md` 索引，默认工作树只留 frontier 与活 spec；前提＝`dev-standard.md:24`「工单即档案，不删除」语义不变、`validate.yml` 的 paths 过滤与 README fork 清单同步、75 次 `git mv` 历史引用不回改。
2. `clean-legacy` 老签名分档：8 类签名中 5 类只报告，WT fragments（10-22 退役）/ vp（10-31）/ Cascadia per-user 字体属存量机残留。倾向＝先分 `-Legacy` 档，两台机器 + CI runner 全零发现后再退役；前提＝`wdc exit` T2 的 `-Fix` 调用语义复核。
3. 命令面职责收敛（`status` / `plan` / `audit` / `verify` 四个只读诊断有重叠）：牵动 12 命令表、3 个补全解析器、`docs/cli-parity.md` 契约、Tab 解析、README 与 LDC 侧。倾向＝维持现状；若要做须按 dev-standard §3 先写 ADR、LDC 先行、双仓按序推进绝不并行。
4. 双仓同源拷贝治理（三份文档主作者位在 LDC、周检 guard、两仓 validate 断言）：若 LDC 会话不再活跃，可改成 WDC 单仓正典 + 生成式同步。倾向＝不动，属 dev-standard §6 治理决策，需 ADR + 环境主人定夺。

**Blocked by:** None

**Status:** done

- [x] 主人逐项裁定（做 / 不做 / 另议），结论记入本票 Comments
- [x] 裁定为「做」的项按 dev-standard §3 先写 ADR 再动代码，跨仓改动按序推进

## Comments

- 2026-12-19（会话开票）：依据架构考古报告 P2 与 `.scratch/legacy-debt/spec.md` 的边界口径；本票是唯一留在 frontier 的待裁定项，不参与实施会话的收口归档。
- 2026-12-19（事实补注，不代主人定夺）：LDC 侧接手成本评估落地批（`ldc eaa34a8`，WDC 同源同步 `32adad6`）已随 LDC ADR-0026 退役 ldc 的收敛账本快速路径、ADR-0028 定义 apt 只卸 root 记账包，`docs/cli-parity.md` 的 sync/exit 行按各自表述更新；本票 #3（命令面职责收敛）与 #4（同源拷贝治理）的跨仓前提因此有变化，供裁定时参考。WDC 侧命令面与快速路径未变，现行口径见 `docs/state-of-the-union.md`。本票维持 `ready-for-human`。
- 2026-12-19（**裁定**，主人「按你建议来，尽量做完」授予裁定权，逐项按倾向定，证据随项）：
  1. **#1 做（可执行形态）**：裁定**不搬迁归档票**——`docs/dev-standard.md` §2 与 `docs/agents/issue-tracker.md` 规定 `.scratch/` 按特性域分目录、`issues/done/` 为归档位，且前者是 LDC 主作者位同源拷贝；107 张归档票迁走会与跨仓规范冲突、88 次工单归档 `git mv` 的历史引用失去落点。替代形态＝新增 `.scratch/ARCHIVE.md` 索引（21 个特性域一览、活文档/史档分界、找票路径、不搬迁理由）＋ README 与现行事实入口指针（`f28fcd9`）。「默认工作树只留 frontier」的降噪目标以索引达成，不做文件搬迁。
  2. **#2 做（只分档不退役）**：按 dev-standard §3 先写 `docs/adr/0007-removal-list-converge-only.md` 修订标注二，再落 `wdc clean-legacy -Legacy`（`a7e2f2d`）：WT fragments / vp / Cascadia per-user 字体三类老签名 `-Legacy` 才纳入，默认只扫常驻五类；`wdc exit` T2 透传 `-Fix -Legacy`，完整退出语义不变；`docs/cli-parity.md` 契约行「-Fix 清理 SafeToFix 项」仍成立，同源拷贝未动。依据：LETH 本机报告「发现 0 项」、CI runner 零发现断言绿、老签名每轮空转；外部 fork 旧机仍需清扫入口。退役条件（其余机器 `-Legacy` 亦零发现 + v1.x 存量机迁移窗口结束）未满足，签名一条未删。
  3. **#3 不做（维持现状）**：命令面职责收敛牵动 12 命令表、3 处补全解析器、`docs/cli-parity.md` 双仓契约、Tab 解析、README 与 LDC 侧；LDC 侧刚随 ADR-0026 退役自己的快速路径、两仓各自表述已定，按 dev-standard §6「跨仓改动按序推进、绝不并行」无跨仓协同指令不动。四个只读诊断的重叠属 ADR-0009 点名保留的按需工具面。
  4. **#4 不做（维持现状）**：三份同源拷贝主作者位在 LDC，周检 guard ＋ 两仓 validate 断言构成防漂移链；LDC 会话当前活跃（本日刚推 `ldc eaa34a8` / WDC 同步 `32adad6`），「若 LDC 会话不再活跃」的前提不成立。属 dev-standard §6 治理决策，本会话不单方面改。
- 2026-12-19（裁定附记）：归档票中 21 张未勾选验收框（84 个）维持史档现状，不代主人勾箱；本票裁定不改任何史档正文。未实测项的补测结果记后续 Comments / spec 实录。
- 2026-12-19（补测实录）：#2 分档实跑三档——默认档三节老签名均 `SKIP`、常驻五类零发现；`-Legacy` 报告档；`wdc clean-legacy -Fix -Legacy` 手动等价入口零发现 exit 0。运行锁分支补测：同一 pwsh 进程持 `Global\WdcBootstrap` 互斥体后调 `bootstrap-main.ps1 -NoElevate -SkipValidate`，实测 `code=3` 且输出「已有一次收敛在跑」，`wdc.ps1` 的 `exit 3` 透传经代码复核一致；`wdc sync` 端到端锁分支仍**未跑**——`bootstrap.ps1` 的 pwsh 宿主升级探测腿会触发 `winget upgrade -e --id Microsoft.PowerShell`（`winget-upgrade-with-id-performs-upgrade` 教训：带 --id 是真升级），不为测试代跑。MSI 形态分支本机为 MSIX 无法复现；其余机器（ASUS）的 `-Legacy` 零发现待各自会话核实。
- 2026-12-19（CI 收口锚点）：发版全环 `fresh-machine` 手动 dispatch run 50469565299（HEAD `2817e29`）**success**，10 步全绿——fresh clone → 5.1 入口 bootstrap → 幂等重跑 → verify → pre-install 快照断言 → clean-legacy 零发现 → **`wdc exit` 完整退出（本批 -Fix -Legacy 透传的实跑覆盖面）** → **「退了→装」重装腿 completed success** → 日志工件；约 23 分钟。push 触发 validate run 50469546684 success；dev-standard-guard 手动 dispatch run 50471815238 success（三份同源拷贝零漂移）。至此本批可及验证面全绿；仍未实测：ASUS 等其他机器的 `-Legacy` 零发现与落点重渲染、MSI 形态升级分支（本机 MSIX）、`wdc sync` 端到端锁分支（原因见上条）。

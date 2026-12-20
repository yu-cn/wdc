# `.scratch/` 档案索引

> **这是档案区，不是活文档。**「现在是什么」看 [`docs/state-of-the-union.md`](../docs/state-of-the-union.md)；本目录只回答「怎么走到这里」。规矩见 [`docs/agents/issue-tracker.md`](../docs/agents/issue-tracker.md) 与 `docs/dev-standard.md` §2（双仓同源拷贝，主作者位 LDC）。
> **史档阅读提示**：正文按「工单即档案，不删除」保留事故当时的配方、勾选框与判据；现行结论在 ADR 的「修订标注」、坑档的「根治标注」、票面 `## Comments` 与 CHANGELOG 版本节里。别把归档票正文或 ADR 正文的旧立场当现行指引。
> **不搬迁的理由**（`onboarding-simplification/工单06` 裁定 #1）：`dev-standard.md` §2 与 `issue-tracker.md` 规定本目录按特性域分目录、`issues/done/` 为归档位；把 107 张归档票移到 `archive/` 分支或 `docs/archive/` 会与 LDC 主作者位规范冲突，并让 88 次工单归档 `git mv` 的历史引用失去落点。故不搬文件，改以本索引降低噪声：默认工作树不变，找票从本页起。

## 常查入口

> **当前待办票（frontier，2 张）**——均为 2026-12-20 ASUS `wdc sync` 失败汇总（Stage 3 / Stage 6 未通过）的开单，待主人裁定：
>
> | 文件 | 主题 | Status |
> | --- | --- | --- |
> | `dev-env/issues/46-winget-130-admin-context-portable.md` | winget 1.30 提权守卫 vs 全程提权——cli-tools 的 portable 单元一有新版即必红（五选项，建议 A 过渡期通道化） | `needs-triage` |
> | `wsl-tuning/issues/05-wsl-mirrored-network-after-standby.md` | WSL mirrored 网络在宿主待机后断链——Stage 6 的 apt 假象「Release 文件丢失」 | `needs-triage` |
>
> 其余工单已全部收口置终态并移入 `issues/done/`。下表是按需查的入口与结论，不是待办清单。

| 文件 | 用途 |
| --- | --- |
| `dev-env/issues/done/45-leth-inventory-backlog.md` | 反向吸收对账已核销（2026-12-19 主人确认，无吸收项）；依据与结论见 Comments |
| `onboarding-simplification/issues/done/06-p2-deferred-rulings.md` | P2 四项已逐项裁定归档（#1/#2 做、#3/#4 维持现状），结论见 Comments |
| `onboarding-simplification/spec.md`、`legacy-debt/spec.md` | 最近两批的纲领与发版/验证实录 |
| `v1-program/spec.md`、`exit-mechanism/spec.md`、`oneshot-positioning/spec.md` | v1.0.0 定位、退出面与一次性姿态的纲领（结论已回写 ADR/CHANGELOG） |

其余 `spec.md` 与全部 `issues/done/` 票均为史档：需要时按主题查，不必通读。

## 特性域一览

编号在各域内独立从 `01` 递增——**引用一律写 `<feature>/工单NN`**（规矩见 `docs/agents/collaboration.md`）；史档里的裸 `工单NN` 不回填，读时按所在目录判域。

| 特性域 | 文件 | 字节 | 主题 |
| --- | ---: | ---: | --- |
| `dev-env` | 48 | 166,273 | 通用开发环境主战场（工单 01–46：45 张归档票 + 待办 46），另含自标「历史快照」的 spec |
| `legacy-debt` | 12 | 40,568 | 历史包袱清偿批（v1.1.0）：退役漏清引用、根因已消失的守卫、跨仓同源文档 |
| `v1-program` | 9 | 25,279 | WDC 1.0.0 产品化改造纲领（试验场 = LETH） |
| `onboarding-simplification` | 8 | 22,639 | 新人认知成本简化批：现行事实入口、ADR 状态头、工单号全限定、机器断言 |
| `architecture-deepening` | 8 | 13,713 | 架构深挖七票（单一事实源、wsl 调用适配、winget 退出码等） |
| `v070-parity` | 3 | 15,730 | 对齐 LDC v0.7.0 + 验证瘦身专项 |
| `cli-ux-batch` | 8 | 12,162 | CLI 体验优化批（v0.13.0，七票） |
| `copy-render` | 2 | 11,704 | dotfiles 渲染拷贝对等实施（对齐 LDC ADR-0015） |
| `pwsh-startup` | 3 | 10,870 | pwsh 启动慢的诊断定案与优化批 |
| `exit-mechanism` | 4 | 10,081 | 退出机制 + 版本残留清扫（ADR-0009 退出面） |
| `open-source` | 5 | 9,594 | 开源化与 README 门面 |
| `wsl-tuning` | 5 | 12,920 | WSL 平台配置调优（`.wslconfig` 声明、`.bak` 语义、inventory 补录）+ 待办 05（mirrored 网络待机断链） |
| `win-utf8` | 1 | 6,267 | Windows UTF-8 声明化（ADR-0011，v1.2.0） |
| `verify-drift-elevation` | 1 | 4,689 | verify 漂移段未提权会话整域假警报 |
| `cascadia-font-source` | 1 | 4,163 | CascadiaCode 被 winget 目录除名后的字体来源处置 |
| `bootstrap-resume` | 2 | 3,958 | bootstrap 重启自动续跑 |
| `git-free-quickstart` | 2 | 3,765 | 零前置快速开始（get.ps1 远程一键引导） |
| `oneshot-positioning` | 2 | 3,602 | 定位改一次性配置 + 显式更新/回归（ADR-0009） |
| `json-semantic-sync` | 2 | 3,187 | JSON 落点语义比对 |
| `bootstrap-run-lock` | 2 | 2,890 | bootstrap 运行锁 |
| `inventory-*.md` 与 `ARCHIVE.md`（5 份，根目录） | 5 | 49,248 | LETH / ASUS 两机的机器盘点快照（2026-10-19 起） |

合计 **133 份 md / 438,961 字节**（2026-12-20 快照）；`issues/done/` 归档票约占 3/4 字节，4 份 inventory 快照约占 1/10。

## 怎么找

1. **找当前待办**：只看 `issues/` 根下的票（`done/` 不参与 frontier 扫描）；票面 `Status:` 行按分诊词表（五标签为角色词表，终态用 `done` / `wontfix`）。
2. **找某个决策的来龙去脉**：先 `docs/state-of-the-union.md` 的 ADR 现状表 → 对应 ADR 的「现行摘要」头与修订标注 → 该 ADR 提到的 `<feature>/工单NN` → 本表定位目录。
3. **找事故配方**：`docs/agents/collaboration.md` 的 21 条坑（先看「根治标注」是否已退役），再按坑号找对应归档票的 Comments 实录。
4. **跨仓**：LDC 侧的票与 ADR 不在此目录；引用写 `ldc <hash>` 或 `LDC ADR-NNNN`，按 `docs/wsl-and-ldc.md` 的边界判归属。

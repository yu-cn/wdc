# spec · onboarding-simplification：新人认知成本简化批

## 背景

2026-12-19 会话对全仓做架构考古与认知成本评估：342 提交、11 份 ADR、152 份 markdown（约 9.6 万汉字）、4,911 行代码。结论——架构主干干净、初看多余的设计几乎都有 ADR 背书；2026-12-05 的 `legacy-debt` 批已把「为解决已不存在的问题而引入的机制」系统清偿（五处守卫、启动横幅、常驻清扫、上游工具），并加机器关卡防复发。剩余认知成本集中在档案层与隐式契约：ADR 正文与「修订标注」并存、`工单NN` 无命名空间、命令面 1 份定义 + 4 份副本 + 3 个解析器、状态面白名单靠手工同步、`validate.ps1` 编号与职责混编。

主人 2026-12-19「按你建议来，尽量都做」。

## 定夺

- **P0 全做**：现行事实入口、ADR 状态头、口径清尾、工单号全限定规矩与回填、技能模板零实例段清尾。
- **P1 做不需跨仓契约变更的项**：plan/sync 快速路径共读、命令面隐式契约断言、`validate` guard 拆库与编号重排、状态面登记表与白名单单一来源。
- **P2 只开票不动**：`.scratch` 归档分层、`clean-legacy` 老签名分档、命令面职责收敛、双仓同源拷贝治理——属结构性/跨仓改动，按 dev-standard §3「新决策先写 ADR 再动代码」与「决策归环境主人」交由环境主人定夺（票 06）。

## 范围

| # | 工单 | 性质 | 状态 |
| --- | --- | --- | --- |
| 01 | 现行事实入口 + ADR 现状头 + 契约指针 | 新增文档 | done |
| 02 | 口径清尾（过期注释 / 失效链接 / 编号 / 退出码 / 票面） | 零行为变更 + 一处契约对齐 | done |
| 03 | 工单引用全限定规矩与存量回填 | 纯文本，规矩入仓 | done |
| 04 | 技能模板零实例段清尾 + 标签词表口径 | 纯文档 | done |
| 05 | P1 四项重构（共读函数 / 契约断言 / guard 拆库 / 状态面登记） | 需 CI 兜底的小重构 | done |
| 06 | P2 结构性与跨仓改动逐项裁定 | #1/#2 按倾向落地、#3/#4 维持现状 | done |
| 07 | 口径清尾续批（活文档契约兑现 + 史档推翻标注 + 本机漂移收口） | 纯文档 / 档案 | done |

## 边界

- **不动三份双仓同源拷贝**（`docs/dev-standard.md`、`docs/changelog-standard.md`、`docs/cli-parity.md`）——主作者位在 LDC，WDC 侧不单方面改；新规矩写 `docs/agents/collaboration.md` 与 `AGENTS.md`。
- **不动 ADR 本体立场**：只加「现行摘要」头与失效段落标注，保留「修订标注」治理风格。
- **不动命令表本身**（12 个子命令）与 `docs/cli-parity.md` 契约注释行；新断言只读核对。
- 不动 `legacy-debt/spec.md` 点名保留的机制：三层模型、渲染拷贝、有界 WSL 调用、无副作用校验/CI 兜底、退出三段、`.gitattributes` 的 LF 钉定、机器自留地红线。
- 产出物不写本地真实路径（占位形态 `%USERPROFILE%` / `%LOCALAPPDATA%` / `<repo>` / `~`）；脚本运行时解析。
- 模板注释变更会改变模板 hash：存量机下次 `wdc sync` 重渲染一次（纯文本更新免 `.bak`）。

## 验收

- `pwsh validate.ps1` 全绿（含新增断言）；`git status` 核对无漂移、禁 `git add -A`。
- 改动按显式 pathspec 分笔提交，Conventional Commits 中文描述、scope 取自 WDC 词表。
- `[Unreleased]` 由实施会话记账（changelog 正典，发布由主人定夺）。
- 未实测项如实记在票面 Comments：CI runner 上的全环冒烟、模板重渲染后的存量机落点。

## 实录

- 2026-12-19 会话：开票（`290716e`）与实施同会话；P0 四笔 `ae3176d`/`2ee8125`/`d479fe6`/`5c636c3`，P1 三笔 `ccbec17`/`d9932e0`/`8a187d9`。验证：`pwsh validate.ps1` 8 节全绿（含两道新断言）、全仓 markdown 断链 0、`wdc plan`/`plan -Full` 只读实跑、`clean-legacy` 报告 exit 0；未实测项与 P2 裁定归票 06 与各票 Comments。
- 2026-12-19 续（CI 验证锚点）：push 触发的 validate run 50453912768 全绿；dev-standard-guard 手动 dispatch run 50454835465 全绿（三份同源拷贝零漂移）；fresh-machine 例行腿手动 dispatch run 50454018790 全绿（fresh clone → 5.1 入口 bootstrap → 幂等重跑 → verify → **改动过的 pre-install 快照断言** → clean-legacy 零发现 → exit 全退；「退了→装」按例行腿设计 skipped，全环腿归发版前）。真机未实测项仍以各票 Comments 为准。
- 2026-12-19 续批（工单07）：`db495cb` 开票、`958f50e` 活文档三处、`99dc64b` 史档注记与票面卫生；LETH 本机经 `pwsh scripts/install-dotfiles.ps1` 局部重渲染收掉上一批模板注释变更的 1 项落点漂移（`status -Json` 漂移归零、`verify -Quick` 全绿）。跨仓：`32adad6`（LDC 会话同步同源拷贝）先落远端，本地未推送提交重放其上保持线性历史（4 笔均未推送过，哈希随重放更新）。验证锚点与未实测项见票 07 Comments。
- 2026-12-19 裁定批（工单06，主人「按你建议来，尽量做完」授予裁定权）：#1 不搬迁归档票、以 `.scratch/ARCHIVE.md` 索引降噪（`f28fcd9`）；#2 先写 ADR-0007 修订标注二再落 `clean-legacy -Legacy` 分档、`wdc exit` 透传（`a7e2f2d`）；#3 命令面职责收敛与 #4 同源拷贝治理均维持现状（跨仓规范约束 + LDC 会话活跃）。票面逐项证据与依据见 `issues/done/06-*.md` Comments。同源拷贝三份零改动。
- 2026-12-19 续批验证锚点（工单06 裁定批）：push validate 50469546684 绿；发版全环 fresh-machine run 50469565299 绿（10 步含 exit 透传与「退了→装」重装腿）；dev-standard-guard 50471815238 绿；本机持锁实测 `bootstrap-main.ps1` 退出码 3、`clean-legacy` 三档实跑零发现、`wdc clean-legacy -Fix -Legacy` 手动等价入口 exit 0。跨仓三份同源拷贝零改动。
- 2026-12-19（**发版实录**）：v1.3.0 已发（annotated tag `v1.3.0` → 收节提交 `fa57eaa`，同会话 release 收口，Latest、非 draft / 非 prerelease / 无附件）。门槛按 dev-standard §5：代码终态 `48857cb` 的 push validate `50473039558` 绿 → 发版前全环 `fresh-machine` run 50473133040 十步全绿（含 exit 透传与「退了→装」重装腿，约 23 分钟）→ dev-standard-guard `50471815238` 绿 → CHANGELOG 收节（`[Unreleased]` 空、compare 链 v1.2.0...v1.3.0、Unreleased 链续指 HEAD）→ tag + release 同会话。`wdc version` 回 `wdc v1.3.0`；单仓独发，与 LDC 无契约联动。

# 03 工单引用全限定规矩与存量回填

Status: done
Type: task

## 问题

`.scratch/` 有 19 个 feature 目录，编号各自从 `01` 起；代码注释里 153 处 `工单NN` 仅 58 处带 feature 前缀。「工单07」同时存在于 `cli-ux-batch`（parity 契约）、`v1-program`（CLI 选择）、`legacy-debt`（守卫裁定）、`architecture-deepening`（keys 维度），`bootstrap.ps1:13`、`scripts/lib/dotfiles-map.ps1:40`、`validate.ps1:92`、`scripts/wdc.ps1:283` 四处指四件事。

## 内容

1. 规矩写入 `docs/agents/collaboration.md`（避开 LDC 主作者位的 `dev-standard.md`）：代码注释、文档、commit 正文一律 `<feature>/工单NN`，跨仓写 `wdc <feature>/工单NN`；存量裸号按引入提交（`git blame` + commit message 主题）回填，判不准的保留原样不猜。
2. 全仓回填，覆盖活代码注释与活文档；`.scratch/` 归档票与 ADR 正文属史档，不强改。

## 验收

- [x] 规矩入仓且措辞含「判不准不猜」的 fail-safe 口径
- [x] 活代码裸号回填后 `pwsh validate.ps1` 全绿（仓内路径断言一并守护）
- [x] 回填映射可追溯（引入提交哈希或票面主题）

## Comments

- 2026-12-19（会话开票）：纯注释/文档文本，零行为变更；回填错标会比裸号更有害，故从严。
- 2026-12-19（实施会话收口）：规矩入 `2ee8125`；`5c636c3`/`d479fe6` 回填活代码与活文档共 101 处（引入提交 `git blame` + commit subject 判定，异常表逐项核对）。2 处判不准归属的裸号按 fail-safe 保留：`dotfiles/windows/pwsh-profile.ps1:22`（工单15 族）、`scripts/exit-wdc.ps1:219`（工单03 CI 死因）。`CHANGELOG.md` 既定格式、ADR 正文与归档票不回填。

# 10 顺带发现与词表漂移——待主人裁定

Status: needs-triage
Type: task

## 问题

2026-12-05 历史包袱分析的核验过程中顺带暴露下列事项，不属于历史包袱、分析报告也未给处置建议，开票待定夺：

1. **漂移判定依赖中文输出**：`scripts/verify-machine.ps1` 三域漂移段用「未处于」计数判定——非中文系统上计数恒为 0，漂移不会被检出。仓库在坑①与 `clean-legacy`（schtasks CSV 表头按首列取值）里都强调「只看退出码 / 输出随语言变」，这里没做到。
2. **validate 的「无副作用」承诺有一处出入**：`validate.ps1` 首跑会 `Install-Module PSScriptAnalyzer -Scope CurrentUser`；dev-standard §4 的口径是「缺失时降级放行 + CI 兜底」。现状是先装、装不上才降级。
3. **身份带过路径写死 C 盘**：`scripts/install-wsl-env.ps1` 用 `/mnt/c/Users/$env:USERNAME/.gitidentity` 拼身份文件路径，Windows 用户目录不在 C 盘时身份带不过去。运行时解析姿势可参照仓库红线「脚本需要本机路径时运行时解析，不写字面量」。
4. **dev-standard scope 词表漂移**：§1 登记的 WDC 词表含已退役的 `upstream` / `fonts`；实际用过的 21 个 scope 未登记（含第二常用的 `scratch`，33 次；`exit` 6 次）。`docs/dev-standard.md` 主作者位在 LDC，须先改 LDC 侧再同步拷贝。
5. **check-upstream 去留**：工单03 按 ADR-0001 既定决策保留并修复了基线路径。该工具自 2026-11-07 退役以来零使用（迁址后即失效、四周无人发现），是否连同 `scripts/adhoc/upstream-baseline.json` 一并删除（吸收账本 `docs/upstream-ledger.md` 作为血统档案保留），归主人定夺。

## 验收

- [ ] 主人逐项裁定（修 / 不修 / 另开票），结论记入 Comments

## Comments

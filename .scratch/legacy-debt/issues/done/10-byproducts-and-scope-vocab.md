# 10 顺带发现与词表漂移——待主人裁定

Status: done
Type: task

## 问题

2026-12-05 历史包袱分析的核验过程中顺带暴露下列事项，不属于历史包袱、分析报告也未给处置建议，开票待定夺：

1. **漂移判定依赖中文输出**：`scripts/verify-machine.ps1` 三域漂移段用「未处于」计数判定——非中文系统上计数恒为 0，漂移不会被检出。仓库在坑①与 `clean-legacy`（schtasks CSV 表头按首列取值）里都强调「只看退出码 / 输出随语言变」，这里没做到。
2. **validate 的「无副作用」承诺有一处出入**：`validate.ps1` 首跑会 `Install-Module PSScriptAnalyzer -Scope CurrentUser`；dev-standard §4 的口径是「缺失时降级放行 + CI 兜底」。现状是先装、装不上才降级。
3. **身份带过路径写死 C 盘**：`scripts/install-wsl-env.ps1` 用 `/mnt/c/Users/$env:USERNAME/.gitidentity` 拼身份文件路径，Windows 用户目录不在 C 盘时身份带不过去。运行时解析姿势可参照仓库红线「脚本需要本机路径时运行时解析，不写字面量」。
4. **dev-standard scope 词表漂移**：§1 登记的 WDC 词表含已退役的 `upstream` / `fonts`；实际用过的 21 个 scope 未登记（含第二常用的 `scratch`，33 次；`exit` 6 次）。`docs/dev-standard.md` 主作者位在 LDC，须先改 LDC 侧再同步拷贝。
5. **check-upstream 去留**：工单03 按 ADR-0001 既定决策保留并修复了基线路径。该工具自 2026-11-07 退役以来零使用（迁址后即失效、四周无人发现），是否连同 `scripts/adhoc/upstream-baseline.json` 一并删除（吸收账本 `docs/upstream-ledger.md` 作为血统档案保留），归主人定夺。

## 验收

- [x] 主人逐项裁定（修 / 不修 / 另开票），结论记入 Comments

## Comments

- 2026-12-05（裁定，主人「按你建议帮我全部搞定」）：
  1. **修**——`22fba3d`。判定收敛为只看退出码，非 0 时打一行 INFO 判读（1=有漂移、15=配置单元评估失败，其余附十六进制错误码）。**开票表述订正**：原文「非中文系统上漂移不会被检出」不成立——原判定是「计数=0 且退出码=0」，计数在非中文系统恒为 0 即恒真，结论仍由退出码决定，漂移照常检出；要修的是误导（读代码的人以为在判读文本），不是漏检。
  2. **修**——`45f94b3`。validate 缺模块即降级并打 `[SKIP]`；CI 工作流自备模块（缺失才装）。
  3. **修**——`16476ef`。改 `ConvertTo-WslPath (Join-Path $HOME '.gitidentity')`。
  4. **跨仓**——工单11（当批已落地：LDC 27aa90e + WDC 拷贝同步 331a502）。
  5. **删**——`c969ee0`。连同基线删除；账本保留为血统档案；ADR-0001 补修订标注。
- 验证（LETH）：① 以直接调 winget 的退出码为 oracle，五份临时配置（在位 0 / 漂移 1 / HKLM 在位 0 / HKLM 漂移 1 / 缺处理器元数据 0x8A2EC00F）断言「函数布尔结果 + INFO 文案」全部一致，10/10；② 把含 PSScriptAnalyzer 的模块目录从 PSModulePath 摘掉后实跑 validate.ps1——`[SKIP] PSScriptAnalyzer` + 逐文件「（语法级）」，退出码 0；③ 解析结果与原字面量逐字符一致（存量机零变化），D 盘 / 带空格目录形态正确；四次提交 pre-commit validate 全绿。

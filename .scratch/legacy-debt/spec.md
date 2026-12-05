# spec · legacy-debt：历史包袱清偿批

## 背景

2026-12-05 主人指令对全仓做历史包袱分析：通读 307 条提交、10 份 ADR、全部脚本与模板、三个 CI 工作流与工单档案，逐条做引用核验。结论——架构主干干净，初看多余的设计几乎都有 ADR 背书；包袱集中在一个模式上：六周里十余次机制退役，每次留一条尾巴（退役靠人脑做引用清扫，没有机器关卡拦截）。同批坐实两个现行缺陷（其一在 1.0.0 已发布路径上）、一个自迁址日起即失效的「历史工具」、三处同一事实多份副本。

## 定夺

主人 2026-12-05「按建议执行」：分析报告里有明确建议的项直接落地（工单 01–06）；报告标注「请你裁定」而未给具体建议的项只开票不动（工单 07–10）。同日随后「按你建议帮我全部搞定」：工单 07–10 的裁定权授予实施会话——逐项按倾向定，结论与证据记各票 Comments。

## 范围

| # | 工单 | 性质 | 状态 |
| --- | --- | --- | --- |
| 01 | triage 还原/吸收遵循 CLI 标记渲染 | 现行缺陷（v1-program 工单07 漏改） | done（21aed47） |
| 02 | 死代码清除（骨架期守卫、无人调用参数、vp-version 孤儿规则、占位阶段） | 零行为变化 | done（c116e52） |
| 03 | check-upstream 基线路径随迁址对齐 | 现行缺陷（「历史工具」自退役日即失效） | done（02c9850） |
| 04 | fragments / vp 随航清扫并入 clean-legacy（Stage 5 只剩 VSCode 商店版） | 行为变更，ADR-0007 修订标注 | done（c52217a） |
| 05 | 文档与注释对齐（README / ADR 修订标注 / 模板注释 / 工单终态 / handoff 史档横幅） | 只改文字 | done（1add883） |
| 06 | validate 增仓内路径引用断言 | 机器关卡（防退役漏清） | done（732e3bc） |
| 07 | 根因已消失的守卫与姿态张力——去留清单 | 按倾向裁定：①–⑤ 删/摘、⑥ 移出启动路径、⑦ 按形态分流、⑧ 留 | done（efa76aa / 2673ba6 / 327e795） |
| 08 | wsl.conf 声明键退出面缺口（ldc exit 不碰 wsl.conf） | 裁定 a：`-WithWsl` 保护摘除 | done（373cc37） |
| 09 | inventory-machine 裸 wsl.exe 调用收敛到有界调用纪律 | 既有纪律落地 | done（9f8f86e） |
| 10 | 顺带发现三项与 dev-standard scope 词表漂移 | ①②③ 修、④ 跨仓、⑤ 删 | done（22fba3d / 45f94b3 / 16476ef / c969ee0） |
| 11 | 跨仓同源文档对齐（dev-standard 的 WDC 词表 / cli-parity 的 exit 行） | LDC 主作者位，顺序接手 | done（ldc 27aa90e + 331a502） |

## 边界

- 不动：ADR-0009 点名保留的全部机制、`dotfiles/** text eol=lf` 规则（理由过时但规则必要）、符号链接迁移护栏。
- 同源拷贝（`docs/dev-standard.md`、`docs/cli-parity.md`）主作者位在 LDC，本仓不单方面改。
- 模板注释变更会改变模板 hash：存量机下次 sync 重渲染一次（纯模板更新免 `.bak`；落点有机器侧改动的照常先轮转备份）。

## 实录

- 2026-12-05 实施批完成：工单 01–06 各一个实现提交 + CHANGELOG 记账（49dd93f），验证锚点见各票 Comments。工单 07–10 保持待裁定，留在 `issues/` 根。
- 2026-12-05 裁定批完成（同日，主人授权按建议裁定）：工单 07–11 全部落地，实现提交九笔 + LDC 侧一笔 + 同源同步一笔，CHANGELOG 同批记账；验证锚点与未实测项见各票 Comments（工单07 ⑦ 的 MSI 分支、工单08 的真机完整退出均未实测）。本批后 `issues/` 根清空，十一票全在 `done/`。
- 2026-12-05 冒烟锚点：新 HEAD（0c3b45c）手动 dispatch fresh-machine 例行腿，run 47508491711 全绿——fresh clone → 5.1 入口 bootstrap → 幂等重跑零变更 → verify → 快照断言 → clean-legacy 零发现 → exit 完整退出，约 15 分钟。**不在覆盖面内**的三处仍以各票所记为准：`-WithWsl` 摘键（CI 的 exit 腿不带该开关、runner 无发行版）、三域漂移判定（CI 跑 verify -Quick）、pwsh 升级的 MSI 分支；「退了→装」重装腿按例未跑（发版前全环时再跑）。
- 2026-12-05 发版：**v1.1.0**（tag `6d202a6`，指向 CHANGELOG 收节提交；主人「把剩下的事情做完」——此前消息把「发版指令 + 最终 HEAD 全环」列为剩余项；版本号按 Conventional Commits，本批含 feat、无破坏性变更 → MINOR）。全环 CI run 47534229312（code-final 35dc58b，含「退了→装」重装腿，约 28 分钟）全绿；validate run 47534225368。只发 WDC：与 LDC 的联动仅为同源文档（dev-standard 两仓 scope 词表、cli-parity exit 行描述），无委托契约变更，LDC 侧 `[Unreleased]` 是否随发由其自定。发版前同批带上两件：wsl-tuning 工单04（`.wslconfig` 重渲染覆盖 `.bak` 原件的缺陷修复 + 单测接入 validate，35dc58b）与 LDC 会话推送的同源词表补核同步（25c5fe7 / 712b422）。release notes 三段 + 锚点（效果优先，未实测项进已知事项）：https://github.com/yu-cn/wdc/releases/tag/v1.1.0

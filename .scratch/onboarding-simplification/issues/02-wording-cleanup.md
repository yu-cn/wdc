# 02 口径清尾：过期注释、失效链接、编号、退出码、票面

Status: done
Type: task

## 问题

考古报告列出 15 类口径漂移，其中零风险的文本残留与一处契约不一致：`scripts/verify-machine.ps1:53` 的「Stage 6」（接线实为 Stage 7/7）、`docs/agents/collaboration.md` 坑4 落后于 `22fba3d` 的退出码判定、`docs/adr/0007-*:24` 两处失效陈述、5 条 `done/` 归档后的失效 md 链接、`README.md:91` 裸 `ADR-0015`、`validate.ps1` 的 `1/3, 2/3, 2.5, 2.6, 2.7, 3/3` 混编、`wdc.ps1` 把 bootstrap 的退出码 3 吞成 1 与帮助文本/契约宣称的「sync 3 = 锁占用」不符、唯一 frontier 票与事实不同步。

## 内容

1. 过期注释与 ADR 失效陈述订正；坑4 口径改「只看退出码」。
2. 5 条失效 md 链接改指归档后路径（`validate.ps1` 的仓内路径断言按设计排除 `.md`，机器拦不到）。
3. `validate.ps1` 节号重排；`README.md` 裸号加 LDC 限定。
4. `scripts/wdc.ps1` 锁占用分支改 `exit 3` 兑现既有契约（帮助文本与 `docs/cli-parity.md` 均宣称 3 = 锁占用），不动契约文件。
5. `.scratch/dev-env/issues/45-*.md` ② 的实况与结论对齐（不改变「主人对账定夺」归属）。

## 验收

- [x] 全仓 `grep` 复核过期表述零残留
- [x] 5 条链接逐条 `Test-Path` 成立
- [x] `pwsh validate.ps1` 全绿；`wdc sync` 非锁占用失败仍为 1

## Comments

- 2026-12-19（会话开票）：`docs/cli-parity.md` 是 LDC 主作者位同源拷贝，本票只改 WDC 实现侧令其兑现契约，不改契约文本。
- 2026-12-19（实施会话收口）：`2ee8125`（坑4 口径）、`d479fe6`（exit 3）、`5c636c3`（过期注释/5 条链接/票面补注）分笔落地；全仓 markdown 链接扫描 0 断链，`pwsh validate.ps1` 全绿。未实测：`wdc sync` 锁占用真机分支（需并发收敛会话才能触发），退出码改动按契约文本核对。

# 03 check-upstream 基线路径随迁址对齐

Status: done
Type: task

## 问题

ADR-0001 修订标注（2026-11-07）定夺 check-upstream「移 `scripts/adhoc/` 留作历史工具」。实际迁址两步出错：9095cc9 先把基线路径预调成 `..\..\docs\upstream-baseline.json`（为脚本迁入 `scripts/adhoc/` 做准备），紧接着的「纯改名」提交 2f7c51f 把基线 JSON 也一并挪进了 `scripts/adhoc/`。脚本从此指向不存在的 `docs/upstream-baseline.json`：

- `-not (Test-Path $baselineFile)` 恒真 → 把当前上游状态写成新基线，在 `docs/` 留下一个未跟踪文件；
- 随后拿刚写的基线与自己比对，永远报「无变化」。

也就是说这个「历史工具」自退役日起就不可用，四周无人发现——反证其零使用面。

## 内容

基线路径对齐同目录（一行）。**保留而非删除**：ADR-0001 的既定决策是保留历史工具，本票只恢复其可用；是否连同基线一并删除归主人另裁（并入工单10 一并定夺）。

## 验收

- [x] 实跑脚本出差异报告（命中既有基线、`docs/` 无新文件）
- [x] validate 全绿

## Comments

- 2026-12-05 实施完毕（02c9850）。基线路径改 `Join-Path $PSScriptRoot 'upstream-baseline.json'`，头注补迁址失实说明。
- 验证：本机实跑出差异报告——命中既有基线（22 包），报上游新增 `PHP.PHP.8.5`；运行后 `docs/` 无新文件。validate 全绿。
- 是否连同基线删除仍归工单10（本票只恢复可用，ADR-0001 口径不动）。
- 2026-12-05：工单10 ⑤ 裁定连工具一并删除（`c969ee0`）——ADR-0001「留作历史工具」收回，取回路径 `8217b61:scripts/adhoc/`。本票的修复只存在于未发版批次内。

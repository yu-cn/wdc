# 11 跨仓同源文档对齐——dev-standard 的 WDC scope 词表与 cli-parity 的 exit 行

Status: done
Type: task

## 背景

工单08（`wdc exit -WithWsl` 改为保护摘除 wsl.conf 声明键）与工单10 ④（dev-standard §1 的 WDC scope 词表漂移）各有一处落点在双仓同源文档里。`docs/dev-standard.md` 与 `docs/cli-parity.md` 主作者位在 LDC（本仓不单方面改），开票时 LDC 仓归另一会话（工作树里有该会话未提交的改动）——按 dev-standard §6「跨仓改动按序推进、绝不并行」登记本票顺延。

## 内容

1. dev-standard §1 的 WDC scope 词表对齐实际用法：除名已退役的 `upstream`（机制 2026-11-07 退役，工具 2026-12-05 随工单10 删除）与 `fonts`；补登记实际在用的 `get` / `verify` / `exit` / `clean-legacy` / `changelog` / `scratch`；括注补「退役组件同批除名」。LDC 词表未动。
2. cli-parity `exit` 行 wdc 侧：`-WithWsl` 对 wsl.conf 两声明键自 373cc37 起保护摘除，不再「只指路」；「平台层半档」改「平台层还原」。
3. 顺带同步 LDC 侧已有、WDC 拷贝未跟上的一处订正：dev-standard §2 跨仓引用示例的哈希（LDC 96049c9 把 438f77c 更正为 368f74d，其 CHANGELOG 注明「WDC 拷贝待同批同步」）。

## 验收

- [x] LDC 侧先改并提交（主作者位）
- [x] WDC 拷贝同步，三份同源文档（dev-standard / cli-parity / changelog-standard）与 LDC HEAD 逐字一致（去 CR）
- [x] 两仓 validate 全绿

## Comments

- 2026-12-05（开票，wdc 会话）：由工单08 的 373cc37 与工单10 ④ 引出，当时 LDC 仓不可接手，只登记。
- 2026-12-05（落地，wdc 会话顺序接手）：只读核对发现 LDC 侧会话已收工——工作树干净、`main` 与 `origin/main` 同步、最后一笔 16:41（6bfacfe），且其 CHANGELOG 留有「WDC 拷贝待同批同步」的交接。按 §6 顺序推进：
  - LDC 27aa90e：发行版内改三文件（dev-standard / cli-parity / CHANGELOG `[Unreleased]` 记一条），锚点式替换（三处锚点全部唯一才落盘），`git diff` 无 mode 行，validate 全绿。推送时 WSL 登录 shell 的 `https_proxy`（127.0.0.1:26561）路径报证书链不受信，改用不带代理环境变量的直连一次过——未关证书校验、未改任何配置；远端分支头经 API 核对为 27aa90e。
  - WDC 331a502：两份拷贝同步后与 LDC HEAD 逐字一致（去 CR 后 diff 为空；`docs/dev-standard.md` LF 钉定 CR=0）。
  - 裁定依据（词表以「实际在用」为准）：327 条提交里 `scratch` 36 次（第二常用）、`changelog` 12、`exit` 7、`verify` 4、`get` 3（写作 `get.ps1`）、`clean-legacy` 1 且脚本在位；其余 16 个一次性 / 特定批次的 scope（`v1`、`vp`、`demo` 等）不追认，历史不回改。`upstream` / `fonts` 已无对应组件。LDC 自己的词表是否同有漂移未核（非本票范围）。
- 2026-12-05（LDC 侧补核，ldc 会话）：上条「LDC 自己的词表是否同有漂移未核」已核——有漂移。截至 ldc 27aa90e 的 133 条提交，17 个已登记 scope 均在用、无退役残留，5 个在用的未登记。ldc aff94bc 补登记 `scratch`（9 次）/ `changelog`（9 次）/ `cli-parity`（4 次）/ `exit`（2 次，`scripts/exit-ldc.sh` 在位）/ `demo`（2 次，`docs/demo.*`，跨两轮重录）；一次性与特定批次的 9 个不追认。本仓 25c5fe7 同步拷贝（与 LDC HEAD 字节级一致）。验证：双仓 dev-standard-guard 手动触发均绿（ldc run 47532930560 / wdc run 47532969875），三份同源文档两仓 main 逐字节一致。两笔同步提交的口径说明：自 Linux 发行版内的浅克隆做出（pre-commit 需 pwsh、该机无，走 §1「CI 兜底」）；纯文档不在 validate 路径过滤面内，不触发属设计（331a502 同款）。

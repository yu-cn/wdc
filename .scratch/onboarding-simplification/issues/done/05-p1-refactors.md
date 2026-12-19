# 05 P1 四项小重构：共读函数、契约断言、guard 拆库、状态面登记

Status: done
Type: task

## 问题

- `scripts/wdc.ps1` 的 `plan`（367–383 行）与 `sync`（470–482 行）各写一遍「账本 == HEAD 且工作区干净」的快速路径判定，正是本仓反复强调要避免的单一来源漂移点。
- 命令面 1 份定义（`$wdcCommands`）被 3 处正则各解析一遍（`validate.ps1`、`pwsh-profile.ps1`、`bashrc`），唯独没有断言「三个解析姿势产出同一词表」。
- `validate.ps1` 内 70 行 `Get-WdcDanglingRepoPathRef`（防「机制退役漏清引用」的流程关卡）与「配置 schema + 脚本静态检查」职责混编，节号 `1/3…2.7…3/3`。
- 状态面 6 项已知物白名单（`clean-legacy.ps1`）靠手工与生产者同步（漏加 `cli.json` 曾被 CI 抓到），`fresh-machine.yml` 硬编码 `15` 对应声明文件唯一 keyPath 数。

## 内容

1. 抽 `Get-WdcSyncPlan`（或同义共读函数）返回 `Fast` / `Reasons`，`plan` 与 `sync` 共用；`sync` 全量分支顺带如实报原因。
2. `validate.ps1` 增断言：三种解析姿势从 `wdc.ps1` 取出的命令词表一致（零变更、只读核对）。
3. `Get-WdcDanglingRepoPathRef` 移入 `scripts/lib/repo-ref-guard.ps1`，`validate.ps1` dot-source 之；节号重排为顺序编号。
4. 新增 `docs/machine-state.md` 登记表（文件 → 生产者 → 消费者 → 回收者）；白名单改为共读单一来源；`fresh-machine.yml` 的 `15` 改为运行时从声明文件算唯一 keyPath 数。

## 验收

- [x] `pwsh validate.ps1` 全绿（含新断言）
- [x] `pwsh -NoProfile -File scripts/clean-legacy.ps1` 报告模式恒 exit 0
- [x] `plan` 与 `sync` 判定同源，`-Full` 语义不变
- [x] CI 断言腿无假红（未实测项如实记 Comments）

## Comments

- 2026-12-19（会话开票）：不动 `docs/cli-parity.md` 契约注释行与 12 命令表；新增断言只读，不生成文件、不写机器状态。
- 2026-12-19（实施会话收口）：`ccbec17`（共读函数）、`d9932e0`（两道新断言 + guard 拆库 + 节号重排）、`8a187d9`（状态面登记表 + 白名单单一来源 + CI 去硬编码）。验证：`pwsh validate.ps1` 8 节全绿（命令面解析一致性 12 词、状态面登记 6 项双向一致、仓内路径引用 42 文件）；`wdc plan` 与 `wdc plan -Full` 只读实跑正常；`clean-legacy` 报告模式「发现 0 项」exit 0。未实测：CI runner 上的全环冒烟（`fresh-machine.yml` 快照断言改动）、存量机模板重渲染后的落点断言恢复。
- 2026-12-19 续（CI 补验）：`fresh-machine.yml` 快照断言改动经 run 50454018790 例行腿实测通过（该腿 report success）；push 触发 validate run 50453912768、同源守护 run 50454835465 亦全绿。上条「未实测：CI runner 上的全环冒烟」中例行四腿已补验，「退了→装」重装腿按设计仅 full-loop dispatch 才跑，仍归发版前全环。

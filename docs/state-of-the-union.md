# 现行事实（state of the union）

> **本文是「现在是什么」的唯一入口；[`docs/adr/`](adr/) 与 [`.scratch/`](../.scratch/) 是「怎么走到这里」的历史。**
> ADR 用「修订标注」记录演化而不改本体，正文里已失效的表述仍完整保留；工单与坑档同理保留事故配方。**遇冲突以本文 + 现行代码 + `configs/` 为准**，不要只凭某份 ADR 正文或某张归档票下判断。本文不立新决策——新决策仍须按 `docs/dev-standard.md` §3 先写 ADR。
> 定位与承诺面见 [ADR-0009](adr/0009-oneshot-manual-update-reconverge.md)：一次性配置、显式更新/回归、完整退出、漂移合法。改动前先读 [`docs/agents/collaboration.md`](agents/collaboration.md) 的协作规矩与已知坑。

## 一、运行面（机器实际执行的东西）

| 面 | 现行事实 | 单一来源 |
| --- | --- | --- |
| 声明面 | 3 个 winget 域，应用序 `base-windows` → `cli-tools` → `editors`；27 个 `Microsoft.Windows/Registry` 单元 + 19 个 `Microsoft.WinGet/Package` 单元 | `configs/*.winget`，顺序由 `Get-WdcDomains` 声明并校验目录一致性 |
| 编排面 | `get.ps1`（5.1 远程引导，纯 ASCII 无 BOM）→ `bootstrap.ps1`（5.1 引导层/自举 PS7/CLI 选择）→ `bootstrap-main.ps1`（PS7 本体、7 阶段） | 根三个脚本 + `scripts/` |
| 7 阶段 | 1 预检 / 2 无副作用校验 / 3 应用声明 / 4 用户级安装（mise、uv、`PYTHONUTF8`） / 5 移除清单 / 6 WSL 侧 / 7 dotfiles 安装 | `bootstrap-main.ps1` 的 `Invoke-Stage` 调用序 |
| 命令面 | 12 个子命令，裸 `wdc` = 只读 `status`；改命令表须同批对 `docs/cli-parity.md` 契约注释行（双仓同源，主作者位 LDC） | `scripts/wdc.ps1` 的 `$wdcCommands` |
| dotfiles | **渲染拷贝**（不是符号链接）；模板入仓、落点为实体文件，覆盖前轮转 `.bak`/`.bak.N`；`Test-DotfileInSync` 三态、`Write-DotfileRender` 单一写路径 | `scripts/lib/dotfiles-map.ps1`、`scripts/install-dotfiles.ps1` |
| 语言与平台 | Node 归 mise、Python 归 uv；`.wslconfig` 按机器事实公式渲染、`/etc/wsl.conf` 保护合并；发行版内环境委托姊妹仓 LDC | `scripts/install-languages.ps1`、`scripts/lib/wslconfig.ps1`、`scripts/wsl/` |
| 退出面 | `wdc exit` 默认 T2（声明面全退、数据面不动）、`-KeepTools` 为 T1、`-WithWsl` 为 T3a；pre-install 快照优先还原、无快照降级 undo 表 | `scripts/exit-wdc.ps1`、`docs/undo-table.md` |

## 二、机器状态面（不入仓库，运行时按占位解析）

| 位置（占位形态） | 谁写 | 谁读 / 谁回收 |
| --- | --- | --- |
| `~/.wdc`（仓库路径指针） | bootstrap dotfiles 阶段 | `wdc.ps1` 定位仓库；`wdc exit` 回收 |
| `~/.gitidentity`（git 身份） | bootstrap 生成占位、用户填 | gitconfig 模板 include；**红线：内容不进任何产出物** |
| `%LOCALAPPDATA%\wdc\converged.json` | 全量收敛成功尾部 | `wdc sync` 快速路径、`wdc plan`；`wdc exit` 回收 |
| `%LOCALAPPDATA%\wdc\rendered.sha256` | 渲染写路径 | 落点漂移方向、`.wslconfig` 备份语义 |
| `%LOCALAPPDATA%\wdc\cli.json` | 首跑 CLI 注入选择 | 标记模板 `wdc-cli:begin/end` 剥段；`wdc exit` 回收 |
| `%LOCALAPPDATA%\wdc\pre-install\`、`cache\`、`ubuntu.ico` | 快照 / 启动提速 / 图标资产 | `wdc exit` 还原与回收 |
| 全局互斥体 `Global\WdcBootstrap`、任务 `WdcBootstrapResume` / `WDC-GitUpgrade-*` | bootstrap / 升级通道 | 自清；`wdc clean-legacy` 按签名扫死任务 |
| `logs/bootstrap-*.log`、`logs/elevated-*.log` | bootstrap 主回合 / 提权子回合 | `wdc log`、status 判定行；被 `.gitignore` 盲吞，不入仓 |

新增状态文件须同批更新 `scripts/lib/state-registry.ps1` 的已知物清单、[`docs/machine-state.md`](machine-state.md) 登记表与本文（`validate.ps1` 有双向一致性断言）；`clean-legacy.ps1` 只共读该清单。

## 三、决策面（11 份 ADR 的现行状态）

| ADR | 现行立场 | 修订标注 |
| --- | --- | --- |
| [0001](adr/0001-own-tree-not-fork-upstream.md) | 自建树、不 fork、无上游跟随义务 | 2（11-07 收回养料源框架、12-05 删历史工具） |
| [0002](adr/0002-layered-application-model.md) | 三层模型不变；编排层不装运行时、WSL 内部委托 LDC、dotfiles 渲染拷贝 | 1（12-05 边界回写） |
| [0003](adr/0003-universal-core-only.md) | 通用核心**双轴**判据（每机都需要 + 开发环境相关）；机器自留地红线 | 2（Chrome 除名、VSCode 账号态让位） |
| [0004](adr/0004-machine-adaptive-rendering.md) | 机器派生值不入库、安装期公式渲染；WT fragment 首例已退役 | 2（10-22 退役补注、12-05 现行落地） |
| [0005](adr/0005-fonts-declarative-winget.md) | 字体走 winget 声明式 | 0 |
| [0006](adr/0006-wt-profile-static-in-template.md) | WT 的 Ubuntu profile 静态声明进模板 | 0 |
| [0007](adr/0007-removal-list-converge-only.md) | 移除清单只剩迁移冲突（VSCode 商店 MSIX），清单外一概不碰；老签名清扫分 `-Legacy` 档 | 2（12-05 再收一刀、12-19 老签名分档） |
| [0008](adr/0008-wsl-platform-config-declared.md) | WSL 平台配置归 WDC；`.wslconfig` 公式 + `wsl.conf` 保护合并/保护摘除 | 3（内存公式、摘键、`.bak` 语义） |
| [0009](adr/0009-oneshot-manual-update-reconverge.md) | 定位正典：一次性 + 显式更新/回归，漂移合法 | 1（12-05 横幅撤出启动路径） |
| [0010](adr/0010-wdc-exit.md) | 默认 T2 完整退出；T2 不卸 VSCode 扩展；wsl.conf 两键由 WDC 自己摘 | 2（11-21、12-05） |
| [0011](adr/0011-windows-utf8-declared.md) | 用户级 `PYTHONUTF8=1` + profile 自设 UTF-8，系统 ACP 936 不动 | 0 |

跨仓引用一律带仓别：`[LDC ADR-0015](https://github.com/yu-cn/ldc/blob/main/docs/adr/0015-copy-render-not-symlink.md)`（渲染拷贝）、LDC ADR-0007（委托契约）、LDC ADR-0021（wsl.conf 收编）、LDC ADR-0024（`ldc exit`）。**WDC 的 `docs/adr/0007` 与 LDC 的 ADR-0007 同号不同物。**
> 2026-12-19 跨仓同步（`32adad6`）：`docs/cli-parity.md` 的 sync / exit 行现另引 LDC ADR-0026（ldc 的收敛账本快速路径已退役、sync 恒全量）与 ADR-0028（ldc 的 apt 面只卸 root 阶段记账里的包）。**这两项是 LDC 侧的自述，不改 WDC 命令面**——WDC 仍走 `dev-env/工单42` 的收敛账本快速路径、`wdc exit` 仍按 pre-install 快照优先还原；表格里左右两列按各自表述读，勿横向套用。

## 四、治理面

- **质量关卡**：pre-commit 硬关跑 `validate.ps1`（配置 schema + 脚本静态检查 + 契约断言 + 仓内路径引用断言 + 单测）；`validate.yml` 在 push/PR 兜底（纯文档提交按 paths 过滤不触发）；`fresh-machine.yml` 冒烟；`dev-standard-guard.yml` 周检三份同源拷贝。
- **退出码**：`0` 成功 / `1` 失败 / `2` 待办手工步骤（verify 口径）/ `3` 收敛锁占用（`wdc sync`）。
- **同源拷贝**：`docs/dev-standard.md`、`docs/changelog-standard.md`、`docs/cli-parity.md` 主作者位在 LDC，WDC 侧只同步拷贝，不一致以 LDC 为准；跨仓改动按序推进绝不并行。
- **工单**：`.scratch/<feature>/spec.md` + `issues/NN-*.md`，收口置终态并移入 `issues/done/`；引用写 `<feature>/工单NN`（见 `collaboration.md` 规矩）。工单即档案，不删除。
- **版本**：SemVer 1.0.0 起完整生效；`CHANGELOG.md` 为正典，release notes 由它派生；打 tag 与发 release 同一会话收口，发布由环境主人触发。

## 五、去哪找什么

| 想做的事 | 入口 |
| --- | --- |
| 改软件/系统设置清单 | `configs/*.winget` + `Get-WdcDomains`（新域须同步清单与提权需求表） |
| 改 shell/终端偏好 | `dotfiles/windows/` 模板（改模板须下次 `wdc sync` 重渲染才生效） |
| 改命令/帮助/补全 | `scripts/wdc.ps1`（并同步 `docs/cli-parity.md` 契约注释行） |
| 改验收断言 | `scripts/verify-machine.ps1` + `validate.ps1` |
| 查事故史与机器坑 | `docs/agents/collaboration.md`（21 条，含「根治标注」）+ [`.scratch/ARCHIVE.md`](../.scratch/ARCHIVE.md) 索引的归档票 |
| 查术语 | `GLOSSARY.md`（含 `Avoid` 反义约束） |
| 查版本主题 | `CHANGELOG.md` 与 GitHub Releases |

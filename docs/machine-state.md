# 机器状态面登记表

> 本表是 `%LOCALAPPDATA%\wdc`（及 `~` 下 WDC 相关状态）的**说明面**；「哪些名字属状态目录已知物」的声明面是 [`scripts/lib/state-registry.ps1`](../scripts/lib/state-registry.ps1) 的 `Get-WdcKnownStateNames`。`validate.ps1` 的状态面登记断言核对两者一致——新增状态文件须同批改那张清单、补本表一行，并接入安装/验收/回收三段。
> 精简视图见 [`docs/state-of-the-union.md`](state-of-the-union.md) 第二节。所有位置用占位形态，脚本运行时解析（协作规矩「产出物不写本地真实路径」）。

## 状态文件

| 名称 / 位置（占位） | 生产者 | 消费者 | 回收者 |
| --- | --- | --- | --- |
| `~/.wdc`（仓库路径指针文件） | bootstrap dotfiles 阶段 | `scripts/wdc.ps1` 定位仓库 | `wdc exit`（T1/T2） |
| `~/.gitidentity`（git 身份） | bootstrap 生成占位、用户填 | gitconfig 模板 include（`--includes` 展开） | 不回收（机器数据；红线：内容不入产出物） |
| `converged.json` | `bootstrap-main.ps1` 全量收敛成功尾部（`Set-WdcConvergenceLedger`，tmp+mv 原子落盘） | `wdc sync` 快速路径、`wdc plan` 投影（`Get-WdcConvergenceLedger`） | `wdc exit` 状态删除 |
| `rendered.sha256` | `scripts/lib/dotfiles-map.ps1` 的 `Set-RenderedState` | 落点漂移方向判定、`scripts/lib/wslconfig.ps1` 的 `.bak` 语义 | `wdc exit` 状态删除 |
| `cli.json` | `bootstrap.ps1` 首跑 CLI 注入选择 | `dotfiles-map.ps1` 的 `Test-WdcCliChosen`（`wdc-cli:begin/end` 标记段剥除） | `wdc exit` 状态删除 |
| `pre-install` | `common.ps1` 的 `Export-WdcPreInstallSnapshot`（首次 apply 前 reg export，`manifest.json` 幂等 marker） | `scripts/exit-wdc.ps1` 逐值还原优先基准 | `wdc exit` 状态删除 |
| `cache` | `lib/pwsh-init-cache.ps1`（pwsh init 产物缓存） | pwsh profile 模板惰性读取 | `wdc exit` 状态删除 |
| `ubuntu.ico` | `scripts/install-dotfiles.ps1`（从 `dotfiles/windows/ubuntu.ico` 渲染拷贝） | Windows Terminal settings.json 模板按 `%LOCALAPPDATA%` 展开引用 | `wdc exit` 状态删除 |
| `*.bak` / `*.bak.N`（落点旁备份） | 渲染写路径与 `.wslconfig` 重渲染（本体 = 首次渲染前原文件，编号轮转上限 2） | `wdc exit` 还原原文件、`wdc triage` | `wdc exit` 备份链清理 |

## 进程/任务/日志面（不在状态目录）

| 名称 | 生产者 | 消费者 | 回收者 |
| --- | --- | --- | --- |
| 互斥体 `Global\WdcBootstrap` | `Enter-WdcRunLock`（bootstrap 真收敛进程） | 后来者退出码 3 让路 | 内核语义自动转交；无陈旧锁 |
| 任务 `WdcBootstrapResume` | `Register-WdcResumeTask`（需重启分支） | 下次登录自动重跑 bootstrap | `bootstrap-main.ps1` 的 `Remove-WdcResumeTask` 启动时自清 |
| 任务 `WDC-GitUpgrade-*` | `scripts/adhoc/git-upgrade-task-creator.ps1` | 脱离会话进程树升 Git | 剧本自清；`wdc clean-legacy -Fix` 扫死任务 |
| `logs/bootstrap-*.log`、`logs/elevated-*.log` | bootstrap 主回合 transcript / 提权子回合 Tee 包装 | `wdc log`、status 判定行 | 日志轮转（最近 20 份）；`.gitignore` 盲吞，不入仓 |
| `scripts/adhoc/git-upgrade-schtasks.log` | 升级通道登记脚本 | 排障取证 | 手工；`*.log` 忽略规则覆盖 |

## 维护规矩

1. 新增状态文件 → 同批更新 `scripts/lib/state-registry.ps1` 清单、本表一行、`docs/state-of-the-union.md` 第二节；`validate.ps1` 状态面登记断言会核对前两者。
2. 状态文件必须接入完整生命周期：安装/声明面写入、验收断言（如适用）、`wdc exit` 回收；只删仍等于声明值的项，机器侧改过值的保留并报告。
3. `wdc clean-legacy` 的「状态目录陈旧物」按本清单反查，永远只报告——处置需核对内容后手删（坑18 教训）。

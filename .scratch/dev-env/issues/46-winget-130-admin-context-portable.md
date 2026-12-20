# 46: winget 1.30 提权守卫 vs 全程提权——cli-tools 的 portable 单元一有新版即必红

**What to build:** 待主人裁定方向（见「内容」五选项；建议 A 过渡期通道化、winget 1.31 落地后复验）。问题本体：winget 1.30 起，**完整管理员令牌的进程被禁止对 user 作用域的 portable 包做安装/升级/卸载**（`APPINSTALLER_CLI_ERROR_ADMIN_CONTEXT_ACTION_PROHIBITED` = `0x8A15007D`），而 dev-env/工单30 全程提权重构后 Stage 3 的 `winget configure` 恒在提权子回合执行、`Microsoft.WinGet/Package` 资源又不暴露 `scope`——cli-tools 域里 9 个 portable 单元只要有待升级版本就逐个被终止，Stage 3 必红。

**Blocked by:** None

**Status:** needs-triage

## 背景（事实）

- **现象**（ASUS 2026-12-20 `wdc sync`，`<repo>/logs/elevated-20261220-210617.log`）：Stage 3 cli-tools 域 FAIL（`winget configure` 退出码 -1978286075 = `0x8A15C005`）。失败单元恰为域内全部 portable 包：Fzf / Fd / Ripgrep / Zoxide / Bat / Delta / Lazygit / Uv / Mise，每个都是同一行——`Terminating context: 0x8a15007d at …\Workflows\PortableFlow.cpp:38`，发生在 manifest 加载之后、下载之前（winget 子进程日志 `dscv3 package --set`：`Found installed package, converting to upgrade flow` → 直接终止）。非 portable 单元（Git / VCRedist / 字体 / GitHubCLI / Starship / Jq / Make / Everything / PowerToys）与 editors 域全过。
- **触发条件核对**：失败的 9 个恰是「portable 且有新版待升级」的 9 个（`winget upgrade` 清单逐一对应：bat 0.26.1→0.27.0、delta 0.21.2→0.25.0、fd 10.5.0→10.5.2、fzf 0.75.0→0.76.0、lazygit 0.66.3→0.68.0、mise 2026.11.12→2026.12.10、ripgrep 15.2.0→16.0.0、uv 0.13.9→0.14.0、zoxide 0.10.0→0.11.0）；同为 portable 形态的 Jq / Make 已是最新、无需动作，单元 OK。
- **时间线**：ASUS 11-22 提权回合升级 portable 可成（winget 1.29，当日 delta/lazygit/uv/mise 均在该回合升档）→ winget 1.30 于 12-10 晚随商店更新落地（AppX 部署日志：1.29.380 旧包 12-10 23:02 起清理；现 v1.30.320）→ 12-12 同症 8 单元（Bat/Delta/Fd/Lazygit/Mise/Ripgrep/Uv/Zoxide）→ 12-20 同症 9 单元。**portable 包自 11-22 起实质冻结**，每次 sync 必红。
- **根因**（上游核对）：`0x8A15007D` = `APPINSTALLER_CLI_ERROR_ADMIN_CONTEXT_ACTION_PROHIBITED`。winget 1.30 加宽的「提权进程限制」（上游 PR #6634 *Broaden elevated process limitations*，讨论见 #6363）：`EnsureNotRunningWithNonDefaultFullToken` 拦截完整令牌下的 user 作用域动作——维护者口径是**有意的安全边界**（防提权进程被非提权可写的数据驱动），不是回归。DSC 路径上 `Microsoft.WinGet/Package` 不暴露 `scope`（源码 `DscPackageResource.cpp` 两条 TODO 未做），`PortableFlow::GetPortableInstallScope` 回落到用户设置 `installBehavior.preferences.scope`（默认 user）→ 提权 DSC 文档里 portable 包一有动作即被终止。上游 issue [#6757](https://github.com/microsoft/winget-cli/issues/6757)（2026-12-10 开、12-16 分诊 Issue-Bug / DSC-ResourceIssue，Backlog、无里程碑）即此；维护者在 [#6701](https://github.com/microsoft/winget-cli/issues/6701) 称解决方案希望进 1.31（2026-11-25，「要几个月」）。
- **与现行设计的冲突点**：Stage 3 在提权子回合恒为完整令牌（dev-env/工单30：一次 UAC、七阶段全程），`-NoElevate` 与「管理员终端直跑」两条路径同理（后者本就是提权）。`scripts/lib/common.ps1` 的 `Test-WdcDomainNeedsElevation` 注释写「cli-tools 包单元机器级安装（winget 默认 machine scope）」与事实不符——portable 包在 DSC 无 `scope` 时落 **user** 作用域，该域实为混合作用域域。
- **同单元的另一失败因（仍然成立）**：11-21 LETH / 11-22 ASUS 的 Mise 单元 `remove_all: Access is denied`（`%LOCALAPPDATA%\Microsoft\WinGet\Packages\jdx.mise_…\mise`）——agent 会话的 MCP 服务进程占用 mise shim，升级在「卸旧」阶段被文件锁拦。两因的处置方向一致：**非提权上下文 + 无占位进程**；1.30 守卫拦在更早处（文件锁阶段还没到）。

## 内容（方向待裁定）

- **A 过渡期通道化（建议）**：Stage 3 域 FAIL 且输出含 `0x8a15007d` 时定向提示——同 dev-env/工单43 对 `[Git]` 单元的提示模式（INFO 性质、不改退出码）：列出失败单元 id 与处置配方「**非提权**终端逐个 `winget upgrade -e --id <id>`，已最新的无害跳过；Mise 须在无 agent 会话的终端做（shim 锁）」。可选加 `wdc upgrade-portable` 子命令（仿 `wdc upgrade-git`：在当前非提权上下文对 cli-tools 域包逐个升级，Git 排除走既有通道）。配套：`docs/agents/collaboration.md` 增坑条、`Test-WdcDomainNeedsElevation` 注释订正为混合作用域。winget 1.31 落地后复验，守卫对提权 DSC 解除即撤提示。
- **B 结构性拆分**：新域（如 `cli-portable`，user 作用域 portable 单元）改在**非提权父回合**应用（UAC 交接之前），提权子回合只跑 base-windows / cli-tools（机器级）/ editors。代价：`Get-WdcDomains` 顺序清单与提权需求表、bootstrap 三条路径重排（管理员终端直跑仍需降权手段）、收敛账本口径（两回合都成功才记账）、verify 的域评估、ADR-0002 与 dev-env/工单30 的修订标注。
- **C 提权回合内降权跑 portable 域**：提权子回合以受限令牌拉起非提权子进程应用该域（`runas /trustlevel:0x20000` 或交互用户计划任务），输出走临时文件（坑①纪律）。依赖拆域，机制脆。
- **D 改 winget 全局作用域偏好为 machine**：portable 落 `%ProgramFiles%\WinGet\Packages`，存量 user 作用域包要先在非提权下卸净、PATH 变迁波及两机。不建议。
- **E 仅等 1.31**：零改动，但 1.31 前 portable 有版的每次 sync 都红、账本不记账。不建议单独采用。

## 验收清单（裁定后细化）

- [ ] 主人裁定方向（A / B / C / D / E 或组合）
- [ ] 按裁定落地；A 的话：定向提示 + 坑条 + 注释订正 + CHANGELOG [Unreleased] 记账
- [ ] ASUS 实证：处置后 cli-tools 域回绿、收敛账本恢复记账
- [ ] winget 1.31 落地后复验并在本票记录结果（解除则按 A 收尾撤提示 / 未解除则重估 B）

## 顺带发现（诊断面小缺口，随本单或单开）

- 提权子回合 Summary 的「日志」行打印的是 `$logFile`（`bootstrap-<子回合时间戳>.log`），但子回合按 dev-env/工单19 不自建 transcript、实际落盘是父回合 Tee 出的 `elevated-*.log`——**失败汇总指向一个不存在的文件**（12-20 实录：汇总写 `bootstrap-20261220-210640.log`，实际是 `elevated-20261220-210617.log`）。`bootstrap-main.ps1` 尾部应在 `-ElevatedPass` 下改指 `elevated-*.log`。

## Comments

- 2026-12-20（ASUS 会话，开单）：主人贴入 `wdc sync` 失败汇总（Stage 3 / Stage 6 两阶段未通过）。Stage 3 取证链：`<repo>/logs/elevated-*.log` → winget 子进程日志（`%LOCALAPPDATA%\Packages\Microsoft.DesktopAppInstaller_8wekyb3d8bbwe\LocalState\DiagOutputDir`）定位 `PortableFlow.cpp:38` → 码表对照 `0x8a15007d` → 上游 #6757 / #6701 交叉核对 → `winget upgrade` 清单与失败单元逐一对应 → AppX 部署日志钉 winget 1.30 落地时点（12-10）。12-12 那次红票未开单（当时未取证），本单补档。**既有的「agent 停手、主人换普通终端重跑 `wdc sync`」协议对此失效**——bootstrap 恒提权，重跑仍撞守卫；过渡期处置只能是 A 的非提权逐包升级。Stage 6 另见 wsl-tuning/工单05。

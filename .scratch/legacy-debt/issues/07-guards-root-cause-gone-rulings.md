# 07 根因已消失的守卫与姿态张力——去留清单（8 项，待主人裁定）

Status: ready-for-human
Type: task

## 问题

2026-12-05 历史包袱分析识别出下列机制：它们各自解决的问题已不存在或已变，但分析报告未对其给出确定的处置建议，主人定夺「只开票不动」。每项附事实与倾向，供一次性裁定。

## 清单

| # | 位置 | 当初解决的问题 | 现状 | 倾向 |
| --- | --- | --- | --- | --- |
| 1 | `scripts/verify-machine.ps1`「.NET Desktop 运行时保留」断言 | 防移除清单卸 .NET SDK 时误伤运行时 | .NET 卸载在同一批（ADR-0007）撤除；`configs/` 无任何 dotnet 包，断言与声明面无关。ADR-0007 标为「保护性」保留 | 删——未装 .NET Desktop 运行时的机器会无条件 FAIL |
| 2 | `scripts/adhoc/git-upgrade-task.ps1` ③ etc\gitconfig 校验/还原 | 提权安装器读符号链接形态的 `~/.gitconfig` 报错、清空系统配置（坑14③） | 渲染拷贝后 `~/.gitconfig` 是实体文件；坑6、坑15 已加根治标注，坑14③ 没有 | 删，坑14③ 补根治标注 |
| 3 | `scripts/wdc.ps1` status 的 `skipped-elevated` | 坑①：提权上下文调 wsl.exe 挂死 | `Invoke-WslBounded` 已根除；同一会话 `wdc verify` 照常探测，只有 status 保守跳过 | 摘——与 verify 口径对齐 |
| 4 | `scripts/wsl/setup-ubuntu.sh` `ensure_ldc` 死链预清 | 仓库缺席时 `~/.gitconfig` 死链挡住 clone | LDC 侧 dotfiles 已是渲染拷贝（唯一保留的链接是 `~/.local/bin/ldc`）；注释「ln -sfn 重链」已失真。死链只在「LDC ≤v0.5 装过且仓库先被删」的角落出现 | 删，注释改真 |
| 5 | `dotfiles/windows/bashrc` 的 `$HOME/.local/share/mise/shims` PATH 行 | 与 LDC 侧 bashrc 同款 | 是 Linux 路径；LETH 实测该目录不存在，Windows 实际在 `%LOCALAPPDATA%\mise\shims`（已由 install-languages 写入用户 PATH）。GLOSSARY「双边最优化」Avoid「原样移植」 | 删该行（死 PATH 项） |
| 6 | 开终端漂移横幅（工单24） | 抓符号链接写穿（两次 sync 之间的盲区） | 写穿自 10-26 起不可能发生，现改报落点漂移；ADR-0009 定漂移合法，横幅仍在每次开终端提醒。代价有实测：pwsh 冷启约 0.9s、交互式 Git Bash 每次约 350ms。ADR-0009 归「机制原样」 | 复核姿态：保留 / 只留「未提交模板编辑」信号 / 移出启动路径 |
| 7 | `bootstrap.ps1` pwsh 宿主升级探测 | MSI 时代不能在 pwsh 宿主内升级 | MSI 机上 `winget upgrade` 跨形态被拒却退出码 0（坑19），探测据此提示「有新版」并指向 5.1 入口，而那条路同样不升级。LETH 已是 MSIX 7.7.0 不触发；**未在 MSI 机复现** | 先在 MSI 机实测确认，再定：探测腿只对 MSIX 机有意义，MSI 机应直接给 `upgrade-v1.md` 的手动两步 |
| 8 | `ezwinports.make`、`JesseDuffield.lazygit` 声明 | 与 LDC 清单对齐 | 主人 2026-11-01 工单41 Comments 已识别 make 为「无 Makefile 场景即残留，无害可留」，lazygit「去留等实测」，此后无定夺记录 | 按主人既有判断，或补一次定夺 |

## 验收

- [ ] 主人逐项裁定（删 / 留 / 另议），结论记入本票 Comments
- [ ] 裁定为「删 / 改」的项另开执行票或直接小修 commit main

## Comments

- 2026-12-05（LETH 会话，开票）：分析报告把 1–5、7 列为「低风险的行为变更，请你裁定」、6 列为「值得复核的边界项」、8 列为「悬而未决的候选」——均未给确定处置建议，故只开票。

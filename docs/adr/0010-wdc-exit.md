# wdc exit——一次性配置的退出面（声明面全退、数据面不动）
> **现行摘要**（2026-12-19 补，导航用，不构成立场变更）：`Status: amended` · 默认 T2 完整退出、数据面不动；T2 不卸 VSCode 扩展，wsl.conf 两键由 WDC 自己摘 · 修订标注 2 处（2026-11-21、12-05）。
> 本文正文记立项时的立场与取舍，已失效表述由修订标注回写；[现行事实入口](../state-of-the-union.md) 是「现在是什么」的唯一入口。

ADR-0009 把 WDC 定位为「一次性配置 + 显式更新/回归」后，退出路径成为产品缺口的最后一块（对照上游 microsoft/WindowsDeveloperConfig：有 uninstall 一键 + 每项 undo 文档，但明说 "previous settings are not restored"）。主人 2026-11-21 定夺三定夺点：T2 语言栈分界=**声明面全退、数据面不动**；默认档=**T2 完整退出**；无快照降级=**恢复 Windows 默认值并明示**（存量机拿不出 pre-install 原值，宁诚实不冒充）。前置件已落：pre-install 快照（工单01）、undo 表（docs/undo-table.md）、签名清扫（工单02 `wdc clean-legacy`）。

## 决策

- **`wdc exit [-KeepTools] [-Yes]`**，执行体 `scripts/exit-wdc.ps1`。T2 完整退出（默认）：VSCode 扩展逐个卸载（已不现行，见紧随修订标注） → 声明包逐 Id 卸载（同 ID 多版本 0x8A150016 逐版本显式，坑7）→ 注册表还原 → dotfiles 落点处置 → `clean-legacy -Fix` 清扫 → 机器状态删除。T1 状态退出（`-KeepTools`）：只删机器状态（`%LOCALAPPDATA%\wdc`、`~/.wdc`、死计划任务），环境原样。

  **修订标注（2026-11-21，v1-program 工单03 / ADR-0003 修订标注二）**：T2 **不再卸载 VSCode 扩展**——扩展/设置/键位属账号态（Settings Sync 跟人走），数据面不动原则的延伸；上文「VSCode 扩展逐个卸载 →」为让位前口径，已不现行。
- **还原基准优先级**：pre-install 快照 > undo 表 Windows 默认值。快照还原**逐值**进行——绝不 `reg delete` 整键（Explorer\Advanced 等共享键上会连坐非 WDC 值）；快照值类型不可自动还原（hex 二进制类）时降级 undo 表。存量机（快照缺席）在输出明示「恢复默认值而非原始值」。
- **交互安全**：默认打印全计划后确认；非交互（stdin 重定向，如 CI/管道）且无 `-Yes` 自动降级为**预演零变更**；T2 确认后自重启提权子回合（bootstrap 同款 `Start-Process -Verb RunAs`）。
- **红线**：机器自留地不碰（ADR-0003）；**语言数据面不动**（mise/uv 本体随声明面卸载，其 runtime/venvs/cache 留在原位）；除名≠卸载（Chrome 等已除名软件不在退出面）；`~/.gitidentity` 与仓库 clone 不删（机器数据/用户自处置）；**基础设施共享资源不卸**（VCRedist 公共运行库 + NF 字体——系统级共享，卸之即伤及无关软件与终端渲染；CI 三轮恒死于字体包卸载的字体变更广播，2026-11-22 补入）。
- **收尾断言**（verify-exit，坑11 断效果）：状态目录/指针/备份链已清——退出自身幂等，失败重跑收尾。
- **T3a（`-WithWsl`，v1 收官批 2026-11-22 补）**：WSL 平台层还原——`.wslconfig` 自动（.bak 还原/无则删）；wsl.conf 声明键与 LDC 侧**只打印指引不代跑**（发行版内 root 编辑的失败模式多且贴近 LDC 领地，摘键归未来的 `ldc exit`）；`wsl --unregister` **永不代跑**——发行版内有用户数据。边界详见 docs/wsl-and-ldc.md。

## 取舍

拒绝的替代：**reg delete 整键 + reg import 整键还原**（连坐共享键上的非 WDC 值——其他软件同期写入一并回滚，比不还原更糟）；**退出时再做注册表差分快照**（工单01 已在首次 apply 前落快照，退出时现场差分只能拿到 WDC 自己的值）；**连运行时数据一起退**（工单03 定夺 B，误伤 venv/cache，主人否决）；**T3 WSL 档本期做**（LDC 侧卸载器未备，Phase 3 联动另议——已不现行：`ldc exit` 已发布且 `-WithWsl` 由 WDC 自己摘键，见修订标注）；**独立 verify-exit 子命令**（退出自带断言足够，不扩命令面）。

**修订标注（2026-12-05，legacy-debt 工单05 / 工单08）**：T3a 的「摘键归未来的 `ldc exit`」校正——LDC 侧 `ldc exit` 已随 LDC v1.0.0 发布（LDC ADR-0024，执行体 `scripts/exit-ldc.sh`），退出面是 LDC 自己的声明面与安装面，**不含 wsl.conf**（平台配置归 WDC，ADR-0008）——两键的回收只能由 WDC 自己做。主人同日就工单08 定夺（「按你建议」→ 选 a）：`-WithWsl` 对 `[boot]` systemd 与 `[user]` default 两键做**保护摘除**（保护合并的逆操作，同库同测：`wslconf-lib.sh` 的 `remove_wslconf_key`）——只摘仍等于声明值的键，机器侧改过值的保留并如实报告；摘空的段连段头摘、摘空的文件删除；执行体是 `setup-ubuntu.sh` 的 `__wslconf_undeclare` 角色（发行版内 root，经 `Invoke-WslScript` 有界调用），退出断言复核两键确已不在。上文 T3a 的 wsl.conf「只打印指引不代跑」与「发行版内 root 编辑的失败模式多」的顾虑，由有界调用纪律承接（与 bootstrap 提权回合的 WSL 阶段同姿势），不再是豁免理由；LDC 侧与 `wsl --unregister` 仍只指路。

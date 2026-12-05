# 05 文档与注释对齐——退役机制的残留表述

Status: done
Type: task

## 问题

2026-12-05 历史包袱分析发现十余次机制退役各自留有表述尾巴。对外门面（README）四处最要紧：

- 「一条命令得到什么」的 dotfiles 清单仍列「VS Code settings / keybindings」——让位批 bef1b63 同步 12 处、事后补扫又修六处，仍漏这行；
- starship「一份 toml 三 shell 共用」——WSL 侧 10-24 起归 LDC，LDC 有自己的 `dotfiles/shared/starship.toml`；
- 「WSL 终端配置按你本机发行版渲染（ADR-0004）」——该机制 10-22 退役（ADR-0006）；这行 11-21 刚被编辑过，陈旧表述被原样保留；
- 「wsl 已冻结」——实际 10-24 已删除。

其余：五份 ADR 正文缺修订标注（0002 / 0004 / 0007 / 0008 / 0010）；模板注释仍写「符号链接」（gitconfig、starship.toml、`.gitattributes` 首行理由）；脚本注释引用已不存在的符号（`Get-VpWinExe`、「扩展另有 verify 断言」）或过时数字（「7 个小文件」「机器形态三件」）；`exit-wdc.ps1` 的 `ldc exit`「落地后」指引是过时的将来时（LDC v1.0.0 已落地）；`docs/wsl-and-ldc.md` 退出面一句与 ADR-0010 不符（`-WithWsl` 不摘 wsl.conf 声明键）。

档案面：88 张归档工单里 43 张 `Status` 仍是 ready-for-agent / ready-for-human / needs-triage（含「收口即时置终态」纪律 2026-11-01 立下之后归档的 6 张），违背 dev-standard §2；`.scratch/dev-env/handoff-machine2.md` 是 10-19 的一次性交接文档，含多处已失真陈述，仍在 `dev-env/` 根。

## 内容

- README 四处修正；五份 ADR 追加修订标注（对齐既成事实，零新决策；ADR-0007 的标注另载工单04 的决策）。
- 模板注释改真：`gitconfig`、`starship.toml`、`bashrc` 首行、`pwsh-profile.ps1`、`wslconfig` 内存公式注释、`.gitattributes` 首行理由。
- 脚本注释与运行时文案改真：`install-languages.ps1`、`audit-machine.ps1`、`triage-dotfiles-drift.ps1` 头注、`install-wsl-env.ps1`、`setup-ubuntu.sh` 头注、`exit-wdc.ps1` 指引、`wsl-and-ldc.md`。
- 43 张归档工单 `Status` 置 `done`；`verify-drift-elevation/01`（原无 Status 行）补 `Status: done`；handoff 文档顶部加史档横幅。

## 验收

- [x] README 不再出现「VS Code settings / keybindings」「三 shell」「按你本机发行版渲染」「已冻结」
- [x] 归档工单 `Status` 全部终态（脚本复核零残留）
- [x] 改后的 LF 钉定文件（`dotfiles/**`、`*.sh`）字节级复核仍为 LF
- [x] validate 全绿

## Comments

- 2026-12-05 实施完毕（1add883）。README 五处；ADR-0002 / 0004 / 0008 / 0010 修订标注（0007 已随工单04）；模板注释五份（gitconfig / starship.toml / bashrc / pwsh-profile / wslconfig；`.gitattributes` 首行与 triage 头注已随工单02 / 01）；脚本注释与运行时文案六处；docs/wsl-and-ldc.md 退出面一句。
- 归档面：43 张置 done（按字节改值，粗体/裸形态与 EOL 原样）；`verify-drift-elevation/01` 补 `Status: done`；`v1-program/07` 票面零收口（实现已随 v1.0.0 发布）补归档实录；`handoff-machine2.md` 加史档横幅。`v1-program/06`（wontfix）本就是终态不动。
- 取证更正两处：① `ldc exit` 已随 LDC v1.0.0 发布（a016193 含于 tag），对 LDC tag 复核 `exit-ldc.sh` 与 ADR-0024 零处提及 wsl.conf——「落地后」确为过时将来时。② LDC 的 `bootstrap.sh` 在仓库根（非 `scripts/`），`setup-ubuntu.sh`「委托 bootstrap.sh」口径属实，不改。
- 验证：README 四个陈旧短语零残留；LF 钉定文件字节级复核 CR=0；归档工单 87 done + 1 wontfix；validate 全绿。

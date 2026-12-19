# 01 Windows 语言环境 UTF-8 声明化——PowerShell 跨进程捕获与 Python 默认编码根治

Status: done
Type: task

## 问题

2026-12-12 主人问「本机 Windows 下的语言环境适配（比如 PowerShell、Python 的 UTF-8 问题）是否有得到比较好的解决」，事实自查结论是**机器持久层没解决**：

- 系统 `ACP`/`OEMCP`=936、`chcp`=936、系统 locale `zh-CN`，未开 Beta UTF-8；用户级/系统级环境变量里没有任何 `PYTHONUTF8` / `LANG` 类声明；pwsh profile 落点零编码设置。
- pwsh 7.7.1 的 `[Console]::OutputEncoding`/`InputEncoding`=`gb2312`，PS 5.1 的 `$OutputEncoding`=`us-ascii`。
- Python 全链路 UTF-8 只因**当前 ZCode 会话宿主注入** `PYTHONUTF8=1` / `PYTHONIOENCODING=utf-8`：去掉后 `utf8_mode=0`、`stdout.encoding=gbk`、`preferredencoding=cp936`，打印 `€`/emoji 报 `UnicodeEncodeError`，`open()` 默认按 GBK 读 UTF-8 文件。
- 交互式 pwsh 捕获 Python 中文 stdout 得 `涓鏂囨祴璇`——UTF-8 字节被按 GBK 解码，是字符串数据损坏；先设 `[Console]::OutputEncoding = UTF8` 再捕获即正常。
- WDC 自己的脚本链路是好的（各入口自设 UTF-8，坑3/坑16 纪律），缺口在交互式 shell 与脱离 agent 会话的普通终端；仓库声明面、verify 断言、exit 回收、工单与 ADR 均无此项。

主人定夺「按你建议来，尽量根治」，按 dev-standard §3 先写 [ADR-0011](../../../../docs/adr/0011-windows-utf8-declared.md) 再动代码。

## 内容

1. **ADR-0011**：决策「应用与 shell 层显式 UTF-8、系统代码页保持 936 不动」，含取舍与五项拒绝的替代。
2. **dotfiles 模板**：`dotfiles/windows/pwsh-profile.ps1` 开头加 UTF-8 控制台编码设置（`OutputEncoding` / `InputEncoding` / `$OutputEncoding`，try/catch 静默降级）；经渲染拷贝覆盖所有交互式 pwsh 会话。
3. **安装面**：`scripts/install-languages.ps1`（Stage 4 用户级安装）幂等写用户级 `PYTHONUTF8=1`（只在缺失或值不同时写，报 OK/CHANGED 与脚本既有风格一致）。
4. **断言面**：`scripts/verify-machine.ps1` 的「4/6 语言栈」加 `Python UTF-8 模式声明（PYTHONUTF8=1）` 断言（读用户级环境变量，FAIL 指向重跑 bootstrap）。
5. **退出面**：`scripts/exit-wdc.ps1` 的「机器状态删除（T1/T2 共有）」回收该用户级变量（只删仍等于 `1` 的值），退出断言补一条；`docs/undo-table.md` 非注册表面补指针；`Show-ExitPlan` 的机器状态删除 INFO 行同步。
6. **文档与记账**：`docs/agents/collaboration.md` 坑3 订正为「显示问题 vs 跨进程捕获的数据问题」二分并写明根治面；`CHANGELOG.md` 的 `[Unreleased]` 按六类型记账。
7. **真机落地**：跑 `scripts/install-languages.ps1` 与 `scripts/install-dotfiles.ps1` 幂等收敛本机，验收交互式效果（新 pwsh 会话、干净环境下的 Python 中文/emoji 往返、跨进程捕获）。

## 验收

- [x] 用户级 `PYTHONUTF8=1` 落位（`[Environment]::GetEnvironmentVariable('PYTHONUTF8','User')` 返回 1，Stage 4 报 CHANGED）；以新终端会继承的环境形态（`env -u PYTHONIOENCODING -u LANG -u LC_CTYPE PYTHONUTF8=1`）实测 `utf8_mode=1`、`stdout=utf-8`、`preferredencoding=utf-8`、中文/`€`/emoji 打印正常
- [x] pwsh profile 落点与模板一致（verify 的 `pwsh profile` 断言 OK）；加载 profile 后 `[Console]::OutputEncoding` / `InputEncoding` / `$OutputEncoding` 三者皆 `utf-8`；捕获 Python 中文 stdout 由 `涓鏂囨祴璇` 变为 `中文测试-€-😀`
- [x] `pwsh validate.ps1` 全绿（EXIT=0：winget 三域、22 个 PS 脚本、CLI parity、仓内路径引用、.wslconfig 单测、WSL shellcheck 与 wsl.conf 单测）；`pwsh scripts/verify-machine.ps1 -Quick` 全绿（EXIT=0，含新增 `Python UTF-8 模式声明（PYTHONUTF8=1）` OK 与 WSL LDC verify --quick OK）
- [x] exit 回收面：静态核对只删等于 `1` 的值、值被机器侧改动时保留并报告；退出断言、undo 表与 `Show-ExitPlan` INFO 同步
- [x] ADR / 工单 / CHANGELOG / collaboration 口径互相一致，commit 显式路径、push 常态

## Comments

- 2026-12-12 开票即归档（本机会话）：主人「按你建议来，尽量根治」。真机收敛只跑两个精确脚本，未跑 `wdc sync`（避开 Stage 6 网络面与 mise shim 锁——LETH 待办仍归主人）。
- 收敛实录：`install-languages.ps1` 报 `[CHANGED] PYTHONUTF8 → 用户环境变量`、node/mise shims 两项 OK；`install-dotfiles.ps1` 报 pwsh profile「模板已更新——落点自上次渲染未动，直接重渲染」、其余 dotfiles 幂等跳过，另生成 starship init 缓存（工具升级后的常规缓存刷新）。
- 意外副作用（如实记录）：`~/.bashrc` 落点原本与模板不一致，按 ADR-0015 语义备份 `~/.bashrc.bak` 后重渲染；去 CR 比对确认唯一差异是旧行 `export COREPACK_NPM_REGISTRY=https://registry.npmmirror.com`（npmmirror 镜像残留）——2026-12-11 主人已定夺开发源回官方默认，此行撤除与既有决策一致，备份留在 `~/.bashrc.bak` 可供 `wdc triage` 吸收核对。
- 剩余边界（ADR-0011 已写明）：系统 ACP 保持 936 不动；用户级环境变量写入后已运行的进程树不回溯，需新开终端；`pwsh -NoProfile` 面由仓库脚本自设纪律覆盖，PS 5.1 profile 属机器自留地不碰；少数按 GBK 输出的原生程序中文在 UTF-8 解码下可能花屏。
- 验证锚点：push 触发的 CI validate run 48826668710 全绿（1m32s）；本地 `pwsh validate.ps1` 与 `pwsh scripts/verify-machine.ps1 -Quick` 亦全绿。
- 2026-12-12 发版实录：主人「按你建议来」→ 全环冒烟 run 48829061809 九腿全绿（含幂等重跑零 CHANGED、verify 新增断言、exit 回收与断言、退了→装）→ CHANGELOG 收节 v1.2.0（592e6df）→ annotated tag + 同会话 `gh release create --latest`（tag 注释含验证锚点，release 四段式 notes）；API 核实 v1.2.0 为 latest、非 draft / 非 prerelease。单仓独发（无委托契约 / 同源规范 / 同值钉子联动，不与 LDC 追版本号）。

# Changelog

[![Keep a Changelog](https://img.shields.io/badge/Keep%20a%20Changelog-2.0.0-informational)](https://keepachangelog.com/en/2.0.0/)

本项目所有显著变更记录于此文件。

- 格式遵循 [Keep a Changelog 2.0.0](https://keepachangelog.com/en/2.0.0/) 的中文化改造版（[docs/changelog-standard.md](docs/changelog-standard.md)，双仓同源、主作者位 LDC）——显著变更人为记录、六类型（Added/Changed/Deprecated/Removed/Fixed/Security）分类归档、每版本 compare 链接可跳转、倒序排列；破坏性变更以 `Breaking:` 标记写在对应类型节内（不单列节）
- 版本号遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/)（v0.x 阶段破坏性变更走 MINOR；**1.0.0 起 SemVer 完整生效**——破坏性变更走 MAJOR，承诺面即「一次性配置 + 显式更新/回归 + 完整退出」）；提交信息遵循 [Conventional Commits](https://www.conventionalcommits.org/zh-hans/v1.0.0/)——feat / fix 驱动版本号。发布动作与验证锚点见各 [release](https://github.com/yu-cn/wdc/releases)。

## [Unreleased]

### Added
- **Stage 3 失败提示按失败单元判读**（`dev-env/工单46`）：`wdc sync` 的 Stage 3 域失败时，列出真正失败的单元并按失败类型指路——portable 单元被 winget 1.30 提权守卫拦截（`0x8A15007D`）时，直接打出可在**非提权终端**执行的逐包升级命令；Git 单元失败时指向 `wdc upgrade-git`。背景：winget 1.30 起完整管理员令牌动不了 user 作用域的 portable 包（fzf / fd / rg / zoxide / bat / delta / lazygit / uv / mise），而 Stage 3 恒在提权子回合执行，这些包一有新版 `wdc sync` 就红、重跑无效（坑22）；上游称修复希望进 winget 1.31，落地后复验，守卫解除即撤提示。**存量机影响**：无需动作；下次 portable 包有新版而 sync 变红时，按提示在非提权终端升级即可。**Mise 例外**——留到没有 agent 会话的终端做：`mise.exe` 被占用时升级半途失败，会把 mise 从 PATH 上摘掉（已摘掉的话，用 pwsh 7 把 `%LOCALAPPDATA%\Microsoft\WinGet\Links\mise.exe` 的符号链接补回即恢复，详见坑22）
- `validate.ps1` 增「Stage 3 失败单元解析单测」（`dev-env/工单46`；第 7/9 节由 `.wslconfig` 单测扩为 PowerShell 单测）——样本内嵌真机日志形态，不跑 winget
- `validate.ps1` 增「apt 刷新失败显形单测」（`wsl-tuning/工单05`，第 9/9 节）——PATH 桩替身 `apt-get`，不触网

### Fixed
- Stage 3 的 Git 单元提示误触发（`dev-env/工单46`）：此前按全文 grep `[Git]` 判失败，而 winget 在 apply 前整份回显声明——cli-tools 域内任何失败都会多打一行「失败含 Git 单元」。改为只认失败单元的结果段（单元头行 + 失败日志行，不随界面语言变）
- 提权子回合失败汇总的「日志」行指向一个不存在的 `bootstrap-*.log`（`dev-env/工单46`）：子回合不写 transcript，实际日志是父回合落盘的 `elevated-*.log`——现在指过去
- Stage 6 的 apt 刷新失败只见「Release 文件丢失」（`wsl-tuning/工单05`）：`apt-get update -qq` 吞掉了真实的 `Err:` 行，WSL 出网断链会被当成源端缺套件（坑23）。现在失败时非静默复跑一次显示真实错误，并按类别打定向提示（出网断 → `wsl --shutdown` 重建；DNS 解析失败 → 查发行版内 DNS 链）。退出码语义不变、成功路径不变。**存量机影响**：无需动作

## [1.3.0] - 2026-12-19

> 新人认知成本简化批（`onboarding-simplification/工单01–05`）：把「现在是什么」压成一页、给 ADR 加状态头、给工单号加命名空间、把两处手工同步的隐式契约升级成机器断言。续批：工单07 口径清尾；工单06 的 P2 四项已逐项裁定——归档分层改为档案索引、老签名分 `-Legacy` 档，命令面职责收敛与同源拷贝治理维持现状。无破坏性变更。验证锚点：发版前全环 CI run 50473133040 十步全绿（bootstrap → 幂等重跑 → verify → 快照断言 → clean-legacy 零发现 → exit 全退 → 退了→装）；push 触发的 validate run 50473039558 与 dev-standard-guard 50471815238 亦绿。

### Added
- **现行事实一页入口** `docs/state-of-the-union.md`（`onboarding-simplification/工单01`）：当前 3 个声明域、7 阶段、12 命令、机器状态面、双仓边界与 11 份 ADR 现状可直接一页读到；ADR 正文与修订标注属历史，遇冲突以该文 + 现行代码为准。11 份 ADR 各补「现行摘要」头（含 `Status: current/amended` 与修订标注索引），已失效段落就地标注，本体立场零删改
- **状态面登记表** `docs/machine-state.md` 与 `validate.ps1` 两道新断言（`onboarding-simplification/工单05`）：命令面 3 处解析姿势的词表一致性、状态面清单↔文档双向一致性——新增状态文件或改命令表忘同步，提交时即红；`validate.ps1` 节号重排为 1/8–8/8，仓内路径引用扫描拆到 `scripts/lib/repo-ref-guard.ps1`
- **`wdc clean-legacy -Legacy` 老签名档**（`onboarding-simplification/工单06` 裁定 #2，[ADR-0007 修订标注二](docs/adr/0007-removal-list-converge-only.md)）：WT fragments / vp 退役残留 / Cascadia per-user 字体三类 2026-10 退役机制的存量机残留，按显式开关纳入扫描与 `-Fix` 处置；默认只扫常驻五类，签名一条未删，外部 fork 旧机仍有清扫入口
- **`.scratch/ARCHIVE.md` 档案索引**（`onboarding-simplification/工单06` 裁定 #1）：21 个特性域一览、活文档与史档分界、按 `<feature>/工单NN` 找票的路径，以及「不搬迁归档票」的跨仓规范理由；README 与现行事实入口加指针
- **`validate.ps1` 现行事实入口一致性断言**：新增第 8/9 节，核对 [`docs/state-of-the-union.md`](docs/state-of-the-union.md) 的 3 域 / 7 阶段 / 12 命令 / 11 份 ADR 与实现一致，并检查 11 份 ADR 的「现行摘要」头齐备——唯一入口不再只靠人脑守；节号重排为 1/9–9/9

### Changed
- `wdc clean-legacy` 默认报告面由 8 类收窄为常驻 5 类（符号链接残形 / uv 双装遮蔽 / 死计划任务 / 状态目录陈旧物 / LDC 孤儿 backup），`-Fix` 默认只清 SafeToFix 中的死任务；**完整退出不打折**——`wdc exit` T2 自动改调 `clean-legacy -Fix -Legacy`，手动等价入口 `wdc clean-legacy -Fix -Legacy`。**存量机影响**：默认报告少 3 类空转扫描、`-Fix` 不再自动清 fragments/vp；需要手动清走 `-Legacy` 档，完整退出行为不变；模板与声明面零改动，无需重渲染。`docs/cli-parity.md` 契约行（`-Fix` 清理 SafeToFix 项）仍成立，同源拷贝无需同步
- **工单号全限定**（`onboarding-simplification/工单03`）：代码注释与活文档 101 处裸 `工单NN` 回填 `<feature>/工单NN`，规矩写入 `docs/agents/collaboration.md`（判不准归属保留裸号不猜）；`CHANGELOG.md` 既定格式、ADR 正文与 `.scratch/` 归档票属史档不回填。此前「工单07」在四个特性域各有所指
- **快速路径判定单一来源**（`onboarding-simplification/工单05`）：`wdc plan` 投影与 `wdc sync` 实跑共读 `Get-WdcSyncPlan`，不再各判一遍；`plan -Full` 如实投影强制全量，`sync` 走全量时打印原因
- `clean-legacy` 的状态目录已知物白名单改共读 `scripts/lib/state-registry.ps1`（新状态文件先改一张清单）；`fresh-machine.yml` 的 pre-install 快照断言不再硬编码 15 个 keyPath，改为从声明文件运行时算唯一数
- `docs/agents/` 三份技能契约清尾（`onboarding-simplification/工单04`）：删零实例的 Wayfinding / 多上下文 / 「事件溯源订单」模板段，`domain.md` 收窄到单一上下文并纳入现行事实入口，五标签词表补注 `done` / `wontfix` 终态口径
- 续批清尾（`onboarding-simplification/工单07`）：README 常用命令表补齐 12 个 wdc 子命令（`audit` / `upgrade-git` / `version`）、`docs/upgrade-v1.md` 的 `wdc exit` 速览补 `-WithWsl`、`GLOSSARY.md`「双边最优化」词条补 cli-parity UX 约定层第三项；上游账本 / git-free-quickstart / pwsh-startup / v1-comparison / 坑档 / 两张归档票各加「已不现行 / 现状」注记与史档阅读总注，正文与验收框零删改。本批未改模板与声明面，存量机无需重渲染
- **存量机影响**：`dotfiles/windows/pwsh-profile.ps1` 的注释有变——下次 `wdc sync` 重渲染一次（纯文本更新免 `.bak`），重渲染前 `wdc verify` 该落点断言会 FAIL；`configs/cli-tools.winget` 头注释变更不影响声明语义，机器状态与工具清单零改动

### Fixed
- `wdc sync` 运行锁占用时改为 `exit 3`，兑现帮助文本与 `docs/cli-parity.md` 既有契约宣称的「3 = 收敛锁占用」（此前被吞成 1）
- 口径清尾（`onboarding-simplification/工单02`）：`scripts/verify-machine.ps1` 的「Stage 6」订正为 Stage 7/7；坑4 的 winget 漂移判定改为只看退出码；ADR-0007 两处失效陈述加「已不现行」标注；5 条归档后失效的 markdown 链接修复；`README.md` 裸 `ADR-0015` 补 LDC 限定；唯一未归档票补事实自查注记（不代主人定夺）

## [1.2.0] - 2026-12-12

> Windows 语言环境 UTF-8 声明化（[ADR-0011](docs/adr/0011-windows-utf8-declared.md)，win-utf8 工单01）：把 Python 默认 UTF-8 读写与交互式 pwsh 的 UTF-8 捕获面纳入声明、验收与退出三段生命周期，系统代码页保持 936 不动；无破坏性变更。验证锚点：全环 CI run 48829061809 九腿全绿（bootstrap → 幂等重跑 → verify → 快照断言 → clean-legacy 零发现 → exit 全退 → 退了→装），push 触发的 validate run 48826668710 亦绿。

### Added
- Windows 语言环境 UTF-8 声明化（win-utf8 工单01，[ADR-0011](docs/adr/0011-windows-utf8-declared.md)）：任意终端里 Python 默认按 UTF-8 读写——`PYTHONUTF8=1` 由 bootstrap Stage 4 幂等写入用户级环境变量（stdio、`open()` 默认编码、`locale.getpreferredencoding()` 一并覆盖），`wdc verify` 断言其与声明一致，`wdc exit` 回收；此前只有 agent 会话宿主注入该变量，普通终端打印 `€`/emoji 即报 `UnicodeEncodeError`、默认按 GBK 读 UTF-8 文件。**存量机影响**：下次 `wdc sync` 收敛后，新开的终端即生效；已运行的进程树不回溯，无需重启、无需提权

### Changed
- pwsh profile 模板自设控制台 UTF-8（win-utf8 工单01，ADR-0011）：交互式 pwsh 会话的输出/输入编码与管道给原生程序的编码统一 UTF-8，捕获 Python 等 UTF-8 中文产物不再乱码（此前按 `gb2312` 解码会损坏成另一串中文，属数据问题而非仅显示问题）。系统代码页保持 936 不动；仓库脚本入口原有的自设 UTF-8 纪律不变（-NoProfile 面独立）。**存量机影响**：profile 模板有变——下次 `wdc sync` 重渲染前 `wdc verify` 的该落点断言会 FAIL，重渲染后恢复；少数按 GBK 输出的原生程序中文在 UTF-8 解码下可能花屏，属已接受的取舍
- 坑3 口径订正（`docs/agents/collaboration.md`）：「控制台乱码只是显示问题」改为显示问题与跨进程捕获数据问题二分，写明根治面与剩余取舍

## [1.1.0] - 2026-12-05

> 历史包袱清偿批（legacy-debt 工单01–11）+ wsl.conf 退出面补齐：撤除根因已消失的五处守卫、开终端漂移横幅撤出启动路径、`wdc exit -WithWsl` 保护摘除 wsl.conf 声明键，另修六项现行缺陷，validate 增两道关卡（仓内路径引用断言、`.wslconfig` 备份语义单测）；无破坏性变更。验证锚点：全环 CI run 47534229312 全绿（bootstrap → 幂等重跑 → verify → 快照断言 → clean-legacy 零发现 → exit 全退 → 退了→装），例行腿 run 47508491711 亦绿。

### Added
- validate 增「仓内路径引用」断言（legacy-debt 工单06）：脚本与配置里指向仓内文件的字面路径若已不存在，提交即红。机制退役漏清引用此前三起同根——vp 退役留下指向已删文件的 `.gitattributes` 规则、上游检查迁址后基线路径没跟上、让位批删了扩展清单却漏改 verify（致 v1.0.0 的 `wdc verify` 必红，v1.0.1 才补）——此后在提交时拦。口径从严防误报：`.md` 的史档性引用与运行期 `*.log` 不计
- `wdc exit -WithWsl` 保护摘除 wsl.conf 声明键（legacy-debt 工单08）：`[boot] systemd` / `[user] default` 两键由 WDC 写入，此前却没有任何工具回收——`ldc exit` 不碰 wsl.conf，退出时只打印 root 手工指引。现随 `-WithWsl` 一并摘除：只摘仍等于声明值的键，机器侧改过值的保留并报告，未管理的段与注释不碰；摘空的段连段头摘、摘空的文件删除，`wsl --shutdown` 后生效。**注意**：摘除后 systemd 不再随发行版启动，LDC 装的 Docker Engine 依赖它——打算连发行版内环境一起退的，先在发行版内 `ldc exit`；发行版卸载（`wsl --unregister`）仍永不代跑

### Changed
- validate 的 push 触发加 paths 过滤：只圈 validate.ps1 实际读取面（configs / scripts / bootstrap 双入口 / cli-parity 契约 / validate.ps1 / 本工作流），纯文档提交（CHANGELOG、README、ADR、GLOSSARY、AGENTS、.scratch）不再起 runner——代价是这类 push 无 CI 绿勾记录（本地 pre-commit 硬关不因此松；PR 触发不过滤、外部贡献照旧全跑）
- bashrc 模板（Git Bash / WSL 同源）：交互式敲 `powershell` 改走 pwsh 7——有 `pwsh` 才建别名，无则保持原命令；移除手拼的 MSI pwsh PATH 行（7.7 起 MSI 停发，安装器 / MSIX 别名本就进 PATH）。存量机下次 sync 重渲染生效
- 移除清单只剩 VSCode 商店版一类（legacy-debt 工单04，[ADR-0007](docs/adr/0007-removal-list-converge-only.md) 修订标注）：bootstrap Stage 5 不再随航清扫退役的 WT fragments 与 vp 残留（三布局目录 + 用户 PATH）——前者本仓机制早于首个 tag 退役、后者两主人机已收口，常驻路径上只剩空转；两类统一归 `wdc clean-legacy`（默认只报告，`-Fix` 才清）。**存量机影响**：≤v0.8.0 升级且曾用 vp 的机器，vp 残留不再随 bootstrap 自动清——按 [docs/upgrade-v1.md](docs/upgrade-v1.md) 既有步骤 `wdc clean-legacy` → 确认后 `-Fix`；`wdc exit` 完整退出仍自动清扫
- 死代码清除（legacy-debt 工单02）：bootstrap 入口去掉从未接线的 `-ElevatedPass` 透传与两处恒真守卫，`Invoke-Subscript` 去掉无人使用的 `-ArgumentList`，`.gitattributes` 摘掉指向已删文件的 `configs/vp-version` 规则，dotfiles 阶段编号 3→2（原第 3 段是为 WSL 侧留的占位）。无行为变更（仅阶段编号文案）
- 文档与模板注释对齐既成事实（legacy-debt 工单05）：README 五处（dotfiles 清单去 VS Code settings/keybindings 并补 pwsh profile、starship 不再称三 shell 共用、`.wslconfig` 派生值渲染口径、编辑器偏好不入仓、dotfiles/wsl 已移交 LDC）；ADR-0002 / 0004 / 0008 / 0010 补修订标注（0008 内存公式回写为「夹 4–16GB 且宿主留 4GB」；0010 校正——LDC 的 `ldc exit` 已随 LDC v1.0.0 发布但**不碰 wsl.conf**；两声明键无人回收的缺口当批由工单08 补上，见 Added）；gitconfig / starship.toml / bashrc 模板注释里的「符号链接」改「渲染拷贝」。**存量机影响**：五份模板的注释行有变——拉取后 `wdc verify` 至多 5 项落点断言在重渲染前为 FAIL，下次 `wdc sync` 重渲染即恢复；落点有机器侧改动的照常先轮转备份（想保留自己的改动，先 `wdc triage` 吸收）
- 撤除根因已消失的五处守卫（legacy-debt 工单07）：① `wdc verify` 的「.NET Desktop 运行时保留」断言——声明面早已无任何 dotnet 包，未装该运行时的机器此前无条件 FAIL；② `git-upgrade-task` 的 etc\gitconfig 校验/还原步——成因是符号链接形态的 `~/.gitconfig`，渲染拷贝后不存在；③ `wdc status` 在提权会话下的跳过分支——探测早已有界，与 `wdc verify` 口径对齐；④ WSL 侧 clone LDC 前的死链预清——WSL 的 git 对死链 `~/.gitconfig` 不报错，预清没有保护对象；⑤ bashrc 模板里指向 Linux 路径的 mise shims PATH 行——Windows 上不存在该目录，`mise activate` 本就自行前置
- 开终端不再显示 dotfiles 漂移横幅（legacy-debt 工单07，[ADR-0009](docs/adr/0009-oneshot-manual-update-reconverge.md) 修订标注）：横幅是符号链接时代抓模板写穿的岗哨，渲染拷贝后写穿已不可能，它改报的「落点漂移」又是 ADR-0009 下的合法状态。撤出启动路径后 shell 启动略快（LETH 实测：交互式 Git Bash 开壳 3.0s→2.2s）；漂移可见性归按需工具——`wdc status` / `wdc plan` / `wdc triage`。**存量机影响**（上条一并回答）：bashrc 与 pwsh profile 模板有变，与工单05 同一批文件——下次 `wdc sync` 重渲染前 `wdc verify` 的落点断言仍会 FAIL（至多 5 项），重渲染后恢复、此后开终端不再出黄字提示；其余四处守卫只删代码，无需任何动作
- `pwsh validate.ps1` 不再自动安装 PSScriptAnalyzer（legacy-debt 工单10）：此前模块缺失时首跑会装到用户范围——「无副作用校验」顺手改了机器状态，还要联网。现在缺失即降级为语法解析检查并打一行 `[SKIP]`（附补装命令）；CI 改为由工作流自备模块（缺失才装），关卡强度不降
- `wdc verify` 三域漂移判定只看 winget 退出码（legacy-debt 工单10）：此前另按中文文案「未处于」计数——winget 输出随系统语言变，非中文系统上该计数恒为 0，结论本就只由退出码决定。现在漂移或评估失败时多打一行退出码判读（1=有漂移、15=配置单元评估失败，其余附十六进制错误码），FAIL 提示指向该行
- 同源文档对齐（legacy-debt 工单08 / 工单10；主作者位在 LDC，先改 [ldc 27aa90e](https://github.com/yu-cn/ldc/commit/27aa90e1c00c76dc058a82733c7248c8ba76a9cd) 再同步本仓拷贝）：dev-standard §1 的本仓 scope 词表对齐实际用法（除名已退役的 `upstream` / `fonts`，补登记在用的 `get` / `verify` / `exit` / `clean-legacy` / `changelog` / `scratch`），并跟上 LDC 侧此前的一处订正（§2 跨仓引用示例的哈希）；cli-parity `exit` 行的 `-WithWsl` 描述改为「`.wslconfig` 自动还原、wsl.conf 声明键保护摘除、发行版内只指路」

### Removed
- 上游检查工具 `scripts/adhoc/check-upstream.ps1` 与基线 `upstream-baseline.json`（legacy-debt 工单10，[ADR-0001](docs/adr/0001-own-tree-not-fork-upstream.md) 修订标注）：「上游检查」机制 2026-11-07 已退役，脚本降格为「历史工具」后四周零使用，且迁址后即失效（工单03 才修好）。需要时自 git 历史取回（`8217b61`）；吸收账本 [docs/upstream-ledger.md](docs/upstream-ledger.md) 作为血统档案保留。**存量机影响**：无——脚本从未进入安装或同步路径，只在人工跑批时被调用

### Fixed
- `wdc triage` 不遵循「CLI 装否」选择（legacy-debt 工单01）：选了「不装 wdc 命令」的机器上，「还原」把含 wdc 段的完整模板整份拷回落点——shell 配置重新出现 WDC 痕迹，与 bootstrap 渲染口径不一致；「吸收」则把剥段后的落点内容回写模板，wdc 段从模板永久丢失。现与 bootstrap 同一渲染来源：不装则还原仍剥段、吸收对带 wdc 段的模板直接拒绝并指引；装了的机器行为不变
- `scripts/adhoc/check-upstream.ps1` 自迁址起跑不通（legacy-debt 工单03）：上游检查 2026-11-07 移入 `scripts/adhoc/` 后，基线仍按旧相对路径找 `docs/upstream-baseline.json`。现指向同目录的 `upstream-baseline.json`（对现有 22 包基线实跑可用）；同批工单10 裁定连工具一并删除——见 Removed，本条留作该工具的收尾记录
- bootstrap 在 MSI 形态 PowerShell 7 的机器上把人引向升不了的入口（legacy-debt 工单07，坑19）：7.7 起官方只发 MSIX，MSI 机上 `winget upgrade` 跨形态升级被拒却退出码 0——探测据此假绿，提示「有新版，走 5.1 入口升级」，而那条路同样被拒、静默留在旧版本。现按安装形态判读：MSI 机如实给出手动两步（卸载后自 winget 源重装，见 [docs/upgrade-v1.md](docs/upgrade-v1.md)；7.6 LTS 可继续用），MSIX 机照常
- 身份带过路径写死 C 盘（legacy-debt 工单10）：Windows 用户目录不在 `C:\Users\<用户名>` 时，WSL 侧拿到的 `.gitidentity` 路径不存在，身份带过静默跳过。改为运行时解析（存量机解析结果不变）
- `wdc inventory` 的 WSL 小节可能挂死（legacy-debt 工单09）：五处 wsl.exe 调用是仓内仅剩的裸管道捕获——坑①的挂死条件（提权会话 + 管道捕获）原样成立且无超时，而 README「新开发机接入」会让人跑它。现全部走有界调用（60 秒上限），读不到 `/etc/wsl.conf` 时明示一行；报告内容与此前一致
- bootstrap「CLI 改选」提示失实（legacy-debt 工单01）：选了「不装」后提示「重跑 bootstrap 可改选」，但选择已记录、重跑不会再问。提示改为真实路径——删除 `%LOCALAPPDATA%\wdc\cli.json` 后重跑，或 `wdc exit` 后重装
- `.wslconfig` 重渲染会覆盖原文件备份（wsl-tuning 工单04，[ADR-0008](docs/adr/0008-wsl-platform-config-declared.md) 修订标注）：每次重渲染都无条件覆盖 `.bak`——哪怕模板只改了一行注释，首次渲染前备份的原文件也会被 WDC 自己的旧渲染物顶掉，`wdc exit -WithWsl` 的「还原 .bak 原文件」从此还原不出真原件。现与 dotfiles 同款：`.bak` 本体一经落位不再覆盖；重渲染前落点被机器侧改过才另存编号备份（`.bak.1` / `.bak.2`，轮转上限 2），纯模板更新不产备份。**存量机影响**：自 v0.14.0 起经历过 `.wslconfig` 重渲染的机器，其 `.wslconfig.bak` 可能已是 WDC 的旧渲染物而非原文件；声明按通用核心与公式渲染，与原手调值通常无差异，介意的话请核对当前取值是否符合预期。下次 `wdc sync` 若触发重渲染，会多出一份编号备份（一次性）

## [1.0.1] - 2026-11-22

> 补丁版：v1.0.0 让位批（bef1b63）漏网收口——`wdc verify` 误报修复 + 同族文档勘误；CI 增 verify 防回归腿。验证锚点：全环 CI run 44984713777 八腿全绿（bootstrap→幂等重跑→**verify 断言（新）**→快照断言→clean-legacy 零发现→exit 全退→退了→装）。

### Fixed
- verify 扩展断言残留（v1-program 09 票，ASUS 48h 补验发现）：bef1b63 VSCode 全让位批删除 `configs/vscode-extensions.txt` 但漏改 verify——`wdc verify` 在 v1.0.0 任何机器必 FAIL（断言无条件读已删清单）。断言块退役（扩展归账号态 Settings Sync，无机器侧断言面）。同族文档勘误六处（发版全面检查补扫）：`docs/undo-table.md` 扩展 undo 行、`configs/editors.winget` 头注释（均仍指已删编排层/让位前口径）、CHANGELOG 1.0.0 版本节 exit T2「VSCode 扩展逐个卸载」表述（bef1b63 先于 tag 落地，发布行为无此段，undo 表「四面」改「三面」）、README 各层职责两行（configs「+ 扩展清单」/scripts「VSCode 扩展」均指已删物）、GLOSSARY exit 词条（声明面枚举中的「扩展」）、ADR-0010 补修订标注（T2 不再卸扩展，指回 ADR-0003 修订标注二）

### Added
- fresh-machine CI 增 verify 腿（09 票根因放大器补面——v1.0.0 六腿皆无 verify 面，断言残留绿灯放行）：幂等重跑后跑 `wdc verify -Quick` 断言收敛态。runner 环境适配三处（首跑 44937389307 实录）：bootstrap 必生成空值身份占位→无条件覆写一次性 CI 身份；winget 装机 PATH 增量只进注册表不进 job 进程环境快照→自 Machine+User 重建；WT settings 落点写穿（坑6 类）按幂等腿先例滤网放行；其余 FAIL 非零即红、无汇总行的异常中断亦红。二跑 44939082707 全绿收官

## [1.0.0] - 2026-11-22

> **里程碑**：产品定位定型（[ADR-0009](docs/adr/0009-oneshot-manual-update-reconverge.md) 一次性配置 + 显式更新/回归）+ 退出面补齐（[ADR-0010](docs/adr/0010-wdc-exit.md)）。**1.0.0 起 SemVer 完整生效**——破坏性变更走 MAJOR。验证锚点：全环 CI run 44930767170 六腿全绿（bootstrap→幂等→快照断言→clean-legacy 零发现→exit 全退→退了→装）。

### Fixed
- wslconfig 内存公式小机保护（v1 收官批）：旧式「半数夹 8–16GB」在 8GB 小机会算出 8GB=整机内存挤死宿主——改三重保护「半数、夹 4–16、宿主至少留 4GB」（8GB→4 / 12GB→6 / 16GB→8 / 31GB→16 主人锚定值不变，存量机零重渲染）
- `wdc exit` 不再卸载基础设施共享资源（v1-program 工单03 CI 死因定性，范围扩至 VCRedist + NF 字体）：公共运行库装机面极广（Chrome 等无数无关应用共用）、NF 字体为系统级共享（卸之其他终端渲染豆腐块）；CI 三轮恒死于字体包卸载（字体变更广播掀翻无头进程树）。undo 表/ADR-0010 红线同步
- pwsh 配置源不可知化（v1-program 工单05，主人跨机报告）：PowerShell 7.7.0 起 MSI 停发、MSIX 成 Windows 唯一官方渠道，而 WT 模板硬编码 MSI 路径——MSIX 机器上 WT profile 异常。三处修复：WT 模板 commandline 改裸 `pwsh.exe`（PATH 解析，MSI 机器级/用户级/MSIX 三态通吃，WindowsApps 别名路径版本无关）；bootstrap 入口 Get-PwshExe 候选补 MSIX 别名位、`winget upgrade` 摘除来源钉死（按已装包自身来源解析，msstore 装机也匹配）；git-upgrade 计划任务动作改运行时解析实际 pwsh（绝对路径要求不变）。存量机影响：WT 落点下次 sync 重渲染，行为正向

### Added
- `wdc exit -WithWsl`（T3a，[ADR-0010](docs/adr/0010-wdc-exit.md)）：WSL 平台层还原半档——`.wslconfig` 自动还原（.bak 原文件/无则删）；wsl.conf 声明键与 LDC 侧打印指引不代跑（摘键归未来的 `ldc exit`）；`wsl --unregister` 永不代跑（发行版内有用户数据）。边界一页化 [docs/wsl-and-ldc.md](docs/wsl-and-ldc.md)（分层表+想改什么找谁）
- wdc CLI 注入改为用户选择（v1-program 工单07）：bootstrap 首跑在入口层问一次「是否把 wdc 命令装进 shell」（默认 Y；`-NoCli`/`-Cli` 旗标预设跳过；非交互 CI/管道默认装），选择记 `%LOCALAPPDATA%\wdc\cli.json` 后不再问（`wdc exit` 删状态后重装会再问）。选择「不装」时 pwsh profile 与 bashrc 的 wdc 段（函数/Tab 补全/漂移提示）渲染期剥除（模板 `wdc-cli:begin/end` 标记段 + dotfiles-map 单一来源变换，六方漂移判定共用不破坏）——shell 配置零 WDC 痕迹；「装」时渲染内容与原模板字节一致（存量机零回归实测）。
- `wdc exit [-KeepTools] [-Yes]`（exit-mechanism 工单03，[ADR-0010](docs/adr/0010-wdc-exit.md)）：一次性配置的退出面——T2 完整退出（默认）：声明包逐 Id 卸载（坑7 多版本逐版本显式）、注册表还原（pre-install 快照优先**逐值**还原、绝不整键删除防连坐共享键，存量机降级 undo 表 Windows 默认值并明示）、dotfiles 落点处置（有 `.bak` 还原首次渲染前原文件、无则删除）、`clean-legacy -Fix` 清扫、机器状态删除，收尾自带退出断言（状态目录/指针/备份链已清），幂等失败重跑收尾；T1 状态退出（`-KeepTools`）只删机器状态环境原样。安全设计：默认打印全计划后交互确认，非交互且无 `-Yes` 自动降级预演零变更，T2 确认后自重启提权子回合。红线：语言数据面（runtime/venvs/cache）/自留地/已除名软件（Chrome）/~/.gitidentity/仓库 clone 一概不碰。cli-parity 契约同步（LDC 主作者位先行 09f8d1f）。（09 票勘误：原文含「VSCode 扩展逐个卸载」——bef1b63 全让位先于本 tag 落地，发布行为无此段）
- pre-install 注册表快照（exit-mechanism 工单01 代码半边）：bootstrap Stage 3 首次 apply base-windows 前对全部声明 keyPath（15 个去重，自 .winget 单一来源提取）一次性 `reg export` 到 `%LOCALAPPDATA%\wdc\pre-install\`（marker=manifest.json 幂等）——`wdc exit` 的还原基准层；存量机（收敛账本在位=机制上线前已收敛）落 skipped-already-converged 标记，绝不拿已应用值冒充 pre-install（宁缺毋假），exit 还原降级走 undo 表 Windows 默认值
- `wdc clean-legacy [-Fix]`（exit-mechanism 工单02）：版本残留清扫新子命令——按**签名**识别历史机制残留物、不按版本号（版本→残留映射不可靠），八节清单（符号链接落点/WT fragments/vp 残留/Cascadia per-user 字体/uv 双装遮蔽/死计划任务/状态目录陈旧物/LDC 孤儿 backup）；默认纯报告恒 exit 0（对齐 audit 对账口径），`-Fix` 只清 SafeToFix 项（fragments/vp/死任务），遮蔽类永远只报告。cli-parity 契约同步（LDC 主作者位先行 1754183）
- undo 表（exit-mechanism 工单01 文档半边）：[docs/undo-table.md](docs/undo-table.md)——27 项注册表 opinion 逐项 undo 动作（删值 20 / 置默认 7，策略键 4 处连空键）+ 包 / dotfiles / WSL 三面撤销指针（VSCode 扩展随账号走，非机器侧退面——bef1b63 后口径，09 票勘误）；pre-install 快照落地前的手工撤销正典，也是 `wdc exit` 的还原基准层（对照上游「每项设置文档化 undo」做法）

### Changed
- WT 模板五项优化（v1-program 收官批，主人 2026-11-22 选定）：`bellStyle none`（关终端响铃）；Git Bash commandline/icon 改 `%ProgramFiles%` 变量（非 C 盘系统盘适应性，pwsh 源不可知同族）；`font.size` 钉 11（跨机观感一致）；`windowingBehavior useExisting`（wt 启动复用窗口）；`copyOnSelect true`（选中即复制）。已知事项：`wdc exit` 删除状态目录时 Ubuntu profile 图标（机器本地资产）随之消失、回退默认图标（语义一致——WDC 的资产随 WDC 走）
- VSCode 全让位原生设置同步（v1-program 工单03，[ADR-0003 修订标注二](docs/adr/0003-universal-core-only.md)）：扩展/设置/键位属**账号态**，WDC 只装本体——dotfiles-map 7→5（VSCode settings/keybindings 出列）、扩展清单与安装脚本及两份模板除名、Stage 4 瘦身为语言默认环境、`wdc exit` 不再卸扩展（账号数据，数据面不动延伸）、README 首跑配合第 4 条**反转**（原「关闭 VSCode 设置同步」撤销，改为「登录开启同步」——不再与原生机制打架；对照上游同款边界）。附带红利：VSCode 设置 UI 键序假漂移源（json-semantic-sync 起因）随落点出列消失
- Chrome 除名声明面（v1-program 工单02，[ADR-0003 修订标注](docs/adr/0003-universal-core-only.md)）：通用核心判据补第二轴「开发环境相关性」——通用消费软件（浏览器等）即使人人用也出局；chrome 域整体退役（连带工单26 CI DODownloader 闪失败史源与工单33 useLatest 漂移噪声消亡）。**除名≠卸载**：存量机 Chrome 原样保留转机器自留地（ADR-0007 收敛-only），audit 自装清单 +1 属预期；Everything / PowerToys 经审视保留（系统级开发提效，无预装等价物）
- WDC 定位改「一次性配置 + 显式更新/回归」（oneshot-positioning 工单01，[ADR-0009](docs/adr/0009-oneshot-manual-update-reconverge.md)）：bootstrap 跑一次即休眠，机器日常归用户、漂移合法（不再是待 triage 的异常）；`wdc sync` 从「日常一键同步」降格为手动更新/回归入口，`wdc` 快照 / verify / triage / audit 定性为按需诊断，`wdc plan` 升格为回归前推荐预演（漂移积累越久，单次回归覆盖面越大）。**纯姿态与叙事变更，零行为变更**——bootstrap 幂等、渲染拷贝、收敛账本快速路径、运行锁、ADR-0007 移除清单语义原样；多机「随时全绿」承诺收缩为各机手动时点对齐（README/GLOSSARY/wdc 帮助文本同批改口径，命令名/旗标/退出码不动）

### Fixed
- JSON 落点漂移误报（json-semantic-sync 工单01）：VSCode 设置 UI 触碰任意一项即把该键重排到文件尾，键序差异、内容零差异按字节判定报 drift——吸收固化无语义键序、还原下回 UI 触碰复发，两头打地鼠（2026-11-14 LETH 实录）。`Test-DotfileInSync`（六方共读单一来源）对 `*.json` 落点追加语义等价层：对象键序不计、数组序保持语义（数组有序是 JSON 语义）、标量严格（字符串大小写敏感、类型不混、数值语义等）；解析失败（非 JSON/极端形态/pwsh 5.1）兜底回字节判定 drift，宁严勿松

## [0.14.0] - 2026-11-14

### Added
- `.wslconfig` 入声明（wsl-tuning 工单01，[ADR-0008](docs/adr/0008-wsl-platform-config-declared.md)）——WSL 平台配置 Windows 侧半边：`dotfiles/windows/wslconfig` 模板 + `scripts/lib/wslconfig.ps1` 渲染单一来源（install-wsl / install-dotfiles / verify / inventory 四方共读）；机器派生值安装期公式渲染（processors=逻辑核−6 下限 4、memory=物理内存半数向上取整夹 8–16GB，锚定主人手调值 22 核/31GB 机 → 16/16GB），功能旗标（mirrored / dnsTunneling / autoMemoryReclaim / sparseVhd / virtiofs）为通用核心——新机器不再全默认缺位；install-wsl 在任何 wsl.exe 动作前预渲染（全新机器 VM 首启即读声明形态）；幂等（内容一致跳过）、变更备份 `.bak` 并提示 `wsl --shutdown` 生效
- inventory WSL 节补录平台配置现状（wsl-tuning 工单03）：`.wslconfig` 渲染事实与一致性、`wsl.conf` 全文、DNS 姿态探测（dnscrypt-proxy / resolved drop-in——自留地现状非断言，跨机差异靠盘点呈现）

### Changed
- pwsh init 产物缓存（pwsh-startup 工单01）：starship/gh/zoxide 的静态 init 产物改 bootstrap 渲染时生成到 `%LOCALAPPDATA%\wdc\cache\`（机器本地派生资产，ADR-0004 模式；starship 单层直取 `--print-full-init` 全量产物，绕旧写法「init 产物是 117 字节壳、求值时再嵌套 spawn 一次」的双层 spawn），profile 命中即 dot-source、缺失回退原样 spawn——存在性守卫原则不变，未 bootstrap 机器零报错；工具升级后缓存滞后一版，重跑 bootstrap 收口（profile 内刻意不做版本校验——校验即 spawn，抵消收益）。ASUS 真机热态开窗 4~5s → 2.5~3s（分步基准与诊断定案见 `.scratch/pwsh-startup/spec.md`）
- uv 参数补全惰性加载（pwsh-startup 工单02）：766KB 补全脚本原每开终端固定付 spawn+求值 ~670ms 而多数会话不用——改薄壳 ArgumentCompleter 首次 `uv <Tab>` 才生成求值（同一轮原生 completer 即注册参与出候选；置位后薄壳恒返回空让路，防双份候选）；uv 缺席不注册（存在性守卫）
- `/etc/wsl.conf` 整文件管理权收归 WDC（wsl-tuning 工单02，[ADR-0008](docs/adr/0008-wsl-platform-config-declared.md)；联动 LDC [ADR-0021](https://github.com/yu-cn/ldc/blob/main/docs/adr/0021-wsl-platform-config-back-to-wdc.md) 同日收编——其机器形态段瘦身为默认 shell + docker 组）：setup-ubuntu.sh root 阶段（委托 LDC 之前、CI 冒烟亦跑）保护合并 `[boot]` systemd / `[user]` default——段内首见替换、重复剔除、缺键段尾补、缺段文末补；未管理段（本机 DNS 姿态 `[network]`）保护不动。DNS 链（dnscrypt-proxy + resolved drop-in + wsl.conf `[network]`）经主人定夺定性**机器自留地**不入声明（对本机有价值、对大众/fork 用户不值——Windows 11 原生 DoH + dnsTunneling 已是更简形态；fallback 空则隧道断全瘫）。verify 新增 `.wslconfig` 渲染一致与 wsl.conf 两声明键断言（`[user] default` 与 whoami 独立探测互证）；GLOSSARY 新词条「WSL 平台配置」

## [0.13.0] - 2026-11-07

### Added
- `wdc status -Json` 机器可读出口（cli-ux 工单02，联动 LDC 同批 `--json`）：单行紧凑 JSON（`repo/dotfiles/identity/wsl/last_bootstrap/hints`，键口径与 ldc 对齐）；status 分支重构为先算后印，人读输出与 JSON 出口共用同一批判定。pwsh 绑定器把 `--json` 当未知参数拒绝（实测）——正典旗标 `-Json`，pwsh/Git Bash 包装层把 `--json` 归一转发，人机两面等价
- `wdc plan` 干跑预演（cli-ux 工单03，对齐 ldc plan）：只读零变更投影重跑 wdc sync 会做什么——仓库三态（将拉取 N 提交 / 将中止交人工 / 一致）、bootstrap 走全量还是快速路径（=会不会弹 UAC、分钟级还是秒级）及原因、verify 收尾口径；恒 exit 0（预演不是断言）。安装面逐项投影为后续票
- wdc 子命令 Tab 补全（cli-ux 工单05，联动 LDC 同批）：pwsh `Register-ArgumentCompleter` + Git Bash `complete -F`，词表解析自 wdc.ps1 的 `$wdcCommands` 行单一来源（纯文本解析零子进程）——改词表一处生效，shell 配置不抄列表
- `docs/cli-parity.md` 双仓 CLI parity 契约（cli-ux 工单07，主作者位 LDC，双仓同源拷贝）：命令表（含旗标与退出码）+ 共用 UX 约定；dev-standard-guard 周检循环纳入本文件，validate 加「实现命令表 == 契约注释行」断言——改实现忘改契约提交即红

### Changed
- wdc 的 `git fetch` 有界禁交互（cli-ux 工单01，对齐 ldc 既有防护）：status 5s / sync 10s 进程级硬超时 + `GIT_TERMINAL_PROMPT=0` + `GCM_INTERACTIVE=never`——坏网络不再挂起「秒级快照」，凭据过期 GCM 弹 GUI 在 agent 会话无提示挂死的面封死；status 未达降级按缓存判读，sync fetch 失败即中止不盲同步
- 子命令后接 `-h/--help` 出该命令详解（cli-ux 工单04）：原显示总览；裸 `wdc -h` 仍出总览（PSBoundParameters 守卫缺省值）
- 子命令表单一来源化（cli-ux 工单04）：未知命令与「没有单独的帮助」报错文案由 `$wdcCommands` 动态拼（原手抄四处、两处互不一致）；`$wdcCommands` 词序对齐契约文件
- `wdc sync` 收尾 BEL 提示（cli-ux 工单06，联动 LDC 同批）：bootstrap 失败与最终汇总两路收尾都响——分钟级长操作切走窗口结束有感知
- Write-Step 状态词表补 `PLAN`（Magenta）——plan 投影的「将变更」口径，对齐 ldc pstep

## [0.12.0] - 2026-11-07

### Added
- `wdc upgrade-git` 子命令（工单43，坑14 剧本常态化）——Git.Git useLatest 下 agent 会话（宿主即 Git Bash）内升级必被安装器 in-use 检查拦（四起实录，最近一次 ASUS 11-02 起 5 天收敛滞留）；命令按提权态选形态（未提权经 sudo 登记、UAC 放行）创建 HIGHEST 一次性计划任务跑升级剧本（等会话静默 → winget 升级 → 校验 gitconfig），登记后输出坑14 三件事纪律；bootstrap Stage 3 域失败且含 Git 单元时定向指路该通道。真机首跑即收滞留：2.56.0.windows.3 → .4（任务全程 89 秒，gitconfig 完好）

### Changed
- dotfiles 备份轮转设上限（工单44）：`.bak` 本体 + 编号系列至多 3 份——本体永不清，编号系列超出删 mtime 最老并逐项报告（删除动作可见；ADR-0015「机器侧内容绝不静默丢弃」以「报告在」的形态保持）——此前无限递增，双机长跑攒档

### Removed
- 「上游检查」机制退役（主人定夺：wdc 无严格意义上的上游——microsoft/WindowsDeveloperConfig 只是初始构建的参考资源之一，吸收账本 4 条中 3 条出自初始当日、此后零吸收；[ADR-0001 修订标注](docs/adr/0001-own-tree-not-fork-upstream.md)）——`wdc status` 的「距上次检查 >30 天提示补课」提醒撤除；`check-upstream.ps1` 与基线移 `scripts/adhoc/` 留作历史工具；[docs/upstream-ledger.md](docs/upstream-ledger.md) 封卷为血统档案。README/forking.md 的「上游」所指 yu-cn/wdc 本仓（fork 用户视角的真实 fork 关系）不受影响，仓内「上游」词义归一

## [0.11.0] - 2026-11-01

### Changed
- WDC/LDC 边界最小核心化（e8bb745，工单41，GLOSSARY「双边最优化」完整应用；联动 [LDC 工单12](https://github.com/yu-cn/ldc)）——`setup-ubuntu.sh` 撤除最后三件「WDC opinion」（默认 shell / wsl.conf systemd / docker 组，LDC install-packages.sh 机器形态段承接，root 直调缺 SUDO_USER 由 LDC_USER 契约补）；`probe.sh` 退役，shell/systemd 两键断言移交 LDC verify（verify 第 5 组只余「LDC verify 退出码透传」验收面）；`LDC_SKIP_DOCKER` 透传退役改 LDC `docker_skipped()` 自判定（env 保留外部覆盖语义）。dev-standard §46 补澄清句：同号同日仅限联动变更（v0.10.0 锚点回看：双仓零契约联动仍同号同日属过度执行）
- `wdc sync` 收敛账本快速路径（336d9ad，工单42）：已收敛且声明未变时跳过 bootstrap，424s → 8s 真机实测——bootstrap 全量成功尾部写 `%LOCALAPPDATA%\wdc\converged.json`（账本=HEAD，仅提权上下文记账，ValidateOnly / 非提权 -NoElevate 半量 / 中途失败不写）；sync 读账本 commit==HEAD 且工作区干净 → SKIP bootstrap 仅 verify -Quick；账本缺失/损坏/解析失败、有新 pull、工作区有未提交改动一律回退全量（宁可慢不可假绿）；`wdc sync -Full` 强制全量，help/README 同步
- 三 shell 各自最优化批次（5651803，GLOSSARY「双边最优化」首个完整应用）：pwsh 加 `PredictionViewStyle ListView` 可视预测 + gh/uv 原生参数补全（存在性守卫；git 补全生态是 bash 系、docker 不在 Windows——均刻意不补留据）；Git Bash 的 fzf 路径补全曾顶掉 git 原生补全（实测 69 命令被绑）——fzf 块后重挂 `git-completion.bash`（ucrt64/mingw64 双探测防坑17 迁名复发）+ gh 补全；漂移检查加 `[[ $- == *i* ]]` 交互守卫——agent 宿主 shell（bash -lc）每工具调用 0.337s 的 pwsh 子进程会话税归零，真终端提醒不变
- CHANGELOG.md 升级 Keep a Changelog 2.0.0 并落地中文化改造版规范（docs/changelog-standard.md，双仓同源、主作者位 LDC）：版本节连字符归一、破坏性条目改 `Breaking:` 标记、节内六类型 canonical 序、修复 Unreleased compare 链陈旧（v0.8.0...HEAD → v0.10.0...HEAD）；dev-standard-guard 同源守护扩展至 changelog-standard.md

### Fixed
- pwsh 侧 fzf 键位自上线以来从未生效（cc46108）——fzf 官方集成仅 `--bash`/`--zsh`/`--fish`/`--nushell`（0.74.5 实测无 `--powershell`），旧实现靠空输出守卫静默跳过；改 PSReadLine 键位处理器手工接线（Ctrl-R 历史模糊搜索 / Ctrl-T fd 搜索源 + bat 预览多选 / Alt-C 目录跳转），零新依赖、与 LDC bash 侧同语义，fd/bat 缺席对应键位不绑定

## [0.10.0] - 2026-11-01

### Added
- `configs/chrome.winget` 独立域（工单40 主人定夺方案 b）——Chrome 自 cli-tools 拆出（下载体积大、CI runner 禁 DO 服务三连败实录，工单26）：失败只红自己、不拖累其余声明；`Get-WdcDomains` 顺序清单与提权表同步，verify 遍历走单一来源自动纳入

### Changed
- bootstrap Stage 3 各 winget 域改逐单元流式输出 + 发起前 INFO 行（单元数/长域预期，工单40）——原整域收完才回放，`base-windows OK` 后长域（cli-tools 达 5–10 分钟）全程静默
- install-languages 补「mise shims → 用户 PATH」确保步（ensure 型）——vp 安装器对等动作的声明化守卫：非 shell 进程（IDE/agent 的 MCP 插件按裸 node 拉起）依赖全局 node 解析，会话残留 PATH 曾把裸 node 先解析进 vp shim 链致 vp 目录无法清除（ZCode 上下文插件实录）；实测 mise winget 安装器已写入 shims，本步为幂等守卫


## [0.9.0] - 2026-10-31

### Added
- dotfiles/windows：pwsh profile 挂 `mise activate pwsh`、Git Bash bashrc 挂 shims PATH + activate（Node 等语言工具链按目录切换，与 LDC 侧同款）
- VSCode 扩展清单补 fss/ZCode 上游推荐三件（better-comments / mermaid-preview / tailwindcss）——vite-plus 扩展包退役时核实其仅捆绑 vitest+oxc（清单均已单独声明，摘包零损失）

### Changed
- **Breaking:** 语言管理器 vp 退役、mise 升正（联动 [LDC ADR-0016](https://github.com/yu-cn/ldc/blob/main/docs/adr/0016-vp-retire-mise-takeover.md)、工单39）——`install-languages.ps1` 重写为 mise 默认环境（`mise use -g node@lts`）；`configs/cli-tools.winget` 声明 mise（jdx.mise，useLatest 域内惯例免钉）；remove-leftovers 增 vp 退役迁移项（迁移冲突通道，ADR-0007 宪章内——三种布局目录 + 用户 PATH 注入清除）；`configs/vp-version` 钉子退役（两仓同值钉子消失，dev-standard §6 钉子同值标注「当前无实例」——LDC 主笔同步拷贝）；`configs/vscode-extensions.txt` 去 vite-plus 扩展包；common.ps1 vp 助手、verify/inventory/bootstrap-main/install-wsl-env 换面；README 五处措辞同步；.gitattributes 相应行退役
- README 首屏演示重录——换轨后真实输出（语言栈 mise 断言行、LDC 委托段更新为渲染拷贝时代文案），agg v1.9.0 重转 GIF

## [0.8.0] - 2026-10-27

### Added
- get.ps1 支持 `WDC_TAG` 钉版与 `WDC_REPO` 覆盖（env 形态——`irm | iex` 传不了参数；tag 钉版对齐 LDC get.sh 既有能力，fork 用户一条命令引导自己的仓库）
- CI 新增 dev-standard-guard 双仓同源守护工作流：每周拉姊妹仓 LDC 的 `docs/dev-standard.md` 去 CR 归一比对，漂移即红（刻意不挂 push——双仓协同编辑必有先后，瞬时红污染 badge）；本仓 `.gitattributes` 同步钉该文件 LF 消跨仓行尾假红
- 坑14 Git 升级计划任务剧本自 `logs/`（gitignore 盲区、机器间不可见）沉淀 `scripts/adhoc/` 入库，创建器参数化去机器硬编码路径

### Changed
- WSL 委托的 bootstrap exit-2 待办判定改按 LDC 机器标记 `[LDC_TODO=tag]`（严格容忍：恰为 desktop 一项才按 WSL 形态消化，未知新标记一律真问题透传），退役散文文案 grep——两仓间字符串契约的静默失效面对齐 [LDC ADR-0007 补记](https://github.com/yu-cn/ldc/blob/main/docs/adr/0007-wdc-ldc-coordination.md) 根治
- fresh-machine 冒烟补幂等重跑腿（第二遍除身份占位提醒与 WT settings 环境写穿两项已知噪声外零 `[CHANGED]` 才放行，对齐 LDC fresh-container）并月度定时常态化（公开仓库 runner 免费，此前仅手动）
- dev-standard §5 补「双仓版本对齐」约定（LDC 主笔、本仓同步拷贝）：双仓联动变更发版时两仓版本号对齐收口——本版与 LDC v0.8.0 同号同日为首次执行

### Fixed
- `wdc status` 最近 bootstrap 判定行覆盖提权子回合日志（取主/elevated 两日志较新者搜判定）——此前提权委托路径下恒显示「（无判定行）」，真判定就在配对 elevated 日志尾
- validate 的 WSL shellcheck 腿对「发行版列得出但 execvpe(shellcheck) 失败」中继半态误 FAIL——SKIP 面补不可执行证据（此前只认退出码 127；幂等重跑腿 run 40356743323 实录）
- vp env install 每轮误报 `[CHANGED]`——ensure 型步骤改报 OK（对齐 LDC 口径；LETH 本机历次日志同病，幂等重跑腿 run 40361634404 实录）

## [0.7.0] - 2026-10-26

### Added
- 漂移方向判定（对齐 [LDC ADR-0015 补注](https://github.com/yu-cn/ldc/blob/main/docs/adr/0015-copy-render-not-symlink.md)）：渲染账本 `%LOCALAPPDATA%\wdc\rendered.sha256` 判定 template-update / machine / both / unknown 四方向——纯模板更新免 `.bak` 直接重渲染；triage 逐项标注方向（双向漂移警示吸收会盖掉模板更新）
- `wdc audit` winget 清单准入对账（只读恒 exit 0）：已声明未装（收敛待办）+ 自装未声明（清单准入候选，INFO 计数 + 头部样例）
- README 首屏终端速览演示（`docs/demo.cast` + agg 转 GIF 嵌播，真实命令输出脱敏生成）

### Changed
- 验证瘦身：`wdc sync` 收尾 verify 降 `-Quick`（秒级，三域漂移详查走 `wdc verify -Full`）、validate 由 CI 兜底降级 SKIP（HEAD==origin/main 场景）；fresh-machine 冒烟 WSL 段交界面化——不委托 LDC bootstrap 安装全程（LDC 本体收敛归 LDC 容器冒烟），只验 wsl.conf/shell/身份/probe 交界面。实测：日常收敛全程 6-10 分钟 → **184 秒**；冒烟 Stage 6 198s → 40s

## [0.6.0] - 2026-10-26

### Changed
- **Breaking:** dotfiles 落点由符号链接改为安装期渲染拷贝（对齐姊妹仓 [LDC ADR-0015](https://github.com/yu-cn/ldc/blob/main/docs/adr/0015-copy-render-not-symlink.md)）——符号链接时代的两大结构性问题（机器侧工具写穿污染仓库、仓库缺席死链失联）随之根治；verify / status 改「落点与模板一致」逐项内容断言，triage 分流平移（吸收=落点回写模板显式 pathspec commit / 还原=自模板重渲染）；覆盖前轮转备份 `.bak`、同内容幂等跳过、符号链接残形直接替换
- pwsh profile / Git Bash bashrc 的漂移即时提示改双信号：落点内容漂移（经单一来源 `Test-DotfileInSync` 逐项 hash 比对）+ 未提交模板编辑（git porcelain 保留）；零漂移静默
- 配套修复：WSL 冒烟 LDC_SMOKE 改调用方传参——宿主 env 不跨 WSL 边界（发行版内探测恒空，两轮 CI 实录）

## [0.5.0] - 2026-10-24

### Added
- `scripts/get.ps1` 零前置远程一键引导：缺 Git 自动 winget 安装（弹一次 UAC）→ 仓库定位（`~/.wdc` 指针有效则复用）→ 转发 bootstrap；README 快速开始改版

### Changed
- 移除清单收敛为两类（ADR-0007）：本仓自清理（退役 WT fragments）与迁移冲突（VSCode 商店版换 winget 版）——清单外一概不碰，语言栈与已装软件一律不卸；`dotfiles/wsl/` 退役删除（Linux 模板归姊妹仓 LDC）
- 已知坑 14/15 入册：Git for Windows 升级三道坎、仓库缺席 = dotfiles 全量死链失联（恢复配方 + include 备选否决）

## [0.4.0] - 2026-10-24

### Added
- WSL 阶段委托姊妹仓 [LDC](https://github.com/yu-cn/ldc)（LDC-0007 统筹）：`setup-ubuntu.sh` 退位薄委托（root 段委托 install-packages / user 段委托 bootstrap），WDC 保留 WSL 生命周期引导（WSL 启用、装发行版、wsl.conf systemd、默认 shell）+ 身份带过；验收断言委托 `ldc verify --quick`

## [0.3.0] - 2026-10-23

### Added
- wdc CLI 体验修订：裸命令改只读快照（不触发同步/UAC）、`help <命令>` 单命令详解、`--version`、未知子命令就近建议、首跑状态可见性（身份/WSL 两步）
- 新机首跑缺口修复：Stage 1 幂等 `winget configure --enable` + VCRedist 入 cli-tools 域

### Changed
- bootstrap 全程提权重构：提权子回合一回合跑完七阶段（含 WSL），根除「wsl.exe 提权上下文 + PS 管道捕获输出挂死」已知坑①（安装类 Start-Process 绝不捕获、查询走有界文件捕获）

## [0.2.0] - 2026-10-21

### Added
- 机器事实单一事实源：vp 版本钉子（三方共读）· dotfiles 落点映射（断言面=安装面）· Invoke-Subscript 子脚本深模块 · winget 域清单一致性校验 · WSL 有界调用/探测适配层 · winget 退出码语义一处定义 · check-upstream 干净基线

### Changed
- 字体换 JetBrainsMono NF（CascadiaCode 被 winget 官方目录除名，ADR-0005）；WT 的 WSL profile 片段渲染机制退役、改模板静态声明 + 仓库图标资产（ADR-0006）；PowerShell 7 生命周期归 bootstrap 入口层管理（MSI 升级强杀 pwsh 宿主）

## [0.1.0] - 2026-10-21

### Added
- 开源基线（[v0.1.0](https://github.com/yu-cn/wdc/releases/tag/v0.1.0)）：MIT、README 门面化、CONTRIBUTING、fork 跟随指南；裸机入口降门槛（PowerShell 5.1 自举 PowerShell 7）；WSL 侧 Docker Engine 纳入默认；pre-commit 钩子接线 + verify 断言 + dotfiles 漂移即时提示；fresh-machine 手动冒烟工作流

[Unreleased]: https://github.com/yu-cn/wdc/compare/v1.3.0...HEAD
[1.3.0]: https://github.com/yu-cn/wdc/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/yu-cn/wdc/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/yu-cn/wdc/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/yu-cn/wdc/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/yu-cn/wdc/compare/v0.14.0...v1.0.0
[0.14.0]: https://github.com/yu-cn/wdc/compare/v0.13.0...v0.14.0
[0.13.0]: https://github.com/yu-cn/wdc/compare/v0.12.0...v0.13.0
[0.12.0]: https://github.com/yu-cn/wdc/compare/v0.11.0...v0.12.0
[0.11.0]: https://github.com/yu-cn/wdc/compare/v0.10.0...v0.11.0
[0.10.0]: https://github.com/yu-cn/wdc/compare/v0.9.0...v0.10.0
[0.9.0]: https://github.com/yu-cn/wdc/compare/v0.8.0...v0.9.0
[0.8.0]: https://github.com/yu-cn/wdc/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/yu-cn/wdc/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/yu-cn/wdc/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/yu-cn/wdc/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/yu-cn/wdc/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/yu-cn/wdc/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/yu-cn/wdc/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/yu-cn/wdc/releases/tag/v0.1.0

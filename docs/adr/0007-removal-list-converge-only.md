# 移除清单收敛为「自清理 + 迁移冲突」
> **现行摘要**（2026-12-19 补，导航用，不构成立场变更）：`Status: amended` · 移除清单只剩迁移冲突（VSCode 商店 MSIX），清单外一概不碰 · 修订标注 2 处（2026-12-05、12-19）。
> 本文正文记立项时的立场与取舍，已失效表述由修订标注回写；[现行事实入口](../state-of-the-union.md) 是「现在是什么」的唯一入口。

背景（谁在什么场景问的）：仓库以 MIT 开源后，README「快速开始/直接用」邀请陌生人直接 bootstrap，而移除清单 Stage 5 会在陌生机器上卸载 Oh My Posh、直装 Node、Python 3.13、nvm-windows、.NET SDK 10 与 ASP.NET 运行时，WSL 侧还有 `rm -rf /usr/local/go`。这些项的立项理由全是清环境主人机器上的 microsoft/WindowsDeveloperConfig 上游残留与 WDC 早期自装（工单21）——是机器史，不是配置语义；且两台主人机已分别收敛完毕（工单21 Comments 2026-10-22 实测），清单只剩幂等空转。环境主人 2026-10-25 定夺瘦身。

决策：移除清单语义收敛为两类，其余全部退出——（已不现行，见修订标注：现只剩迁移冲突一类）

1. **自清理**：本仓自己的注入物（WT fragments：上游 wsl-comfort/dev-config 注入的 ComfortShell/DevConfig，与 ADR-0006 退役机制的残留片段）；
2. **迁移冲突**：与声明安装真冲突的项（VSCode 商店 MSIX——不卸则双编辑器并存；商店版与 winget 版用户数据独立，卸载不丢配置）。

退出项：Oh My Posh、直装 Node、Python 3.13、nvm-windows 全套、.NET SDK 10 与 ASP.NET 运行时、WSL Go。退出后 bootstrap 对陌生机器不再有卸载面——fragments 在陌生机器不存在（幂等 OK），MSIX 是有 README 披露的迁移。

理由：

- 「装我的偏好」是声明状态本体（Stage 3 各域），「删你的东西」不是——全仓唯一的减法机器就是这份清单，它减的恰是别人在用的软件；开源仓库破坏用户机器上的在用工具链，是比漏装严重得多的故障模式。
- 机器自留地原则（ADR-0003）要求清单外的工具一概不碰；反推即清单内的东西永远不能成为自留地——Oh My Posh、.NET SDK 这类工具被清单永久封死，属过度约束。
- 清理工作已在主人机全部完成，保留空转代码只付风险不收收益。

拒绝的替代：

- **全清单保留**：破坏公众机器 + 与自留地矛盾，只为主人机上已完成的清理保留空转代码。
- **整清单改主人机开关**（默认不执行、标记/参数启用）：瘦身后已无破坏面可保护，开关是纯复杂度（标记生命周期、verify 断言条件化、wdc sync 链路），违反「不为假想需求新增流程」。
- **只摘 .NET + Go**（主人原话最小集）：同类雷仍在（Node/nvm/Oh My Posh 对公众、对自留地），原则没有贯彻。

代价与边界：verify 删 oh-my-posh / nvm 目录 / .NET SDK 三条「已卸」断言，保留 VSCode 单版本（仍在清单）与 .NET Desktop 运行时保留（保护性，该断言已随 legacy-debt 工单07 撤除，见修订标注）；「先装后拆」顺序语义失效，Stage 5 改为收敛执法（幂等、全用户级、无提权依赖）；vp 托管模式下 system node 若在由 PATH 优先级裁决，不再靠卸载兜底（`node 走 vp shim` 断言仍在，FAIL 按机器 PATH 自留地处置）；（本句为 vp 时代口径，已不现行，见修订标注）Stage 3 注册表收敛（远程桌面关闭等）是声明状态本体，本轮不动，README 披露覆盖。编号说明：本 ADR 与 LDC 侧 ADR-0007（双仓统筹）同号不同物——双仓共用决策落 LDC 编号（dev-standard §3），WDC 侧代码注释中的既有裸引用均指 LDC 侧，已就地加「LDC」限定词。

**修订标注（2026-12-05，legacy-debt 工单04，主人定夺「按建议执行」）**：常驻清单再收一刀，只剩迁移冲突一项（VSCode 商店 MSIX）。①「自清理」类（WT fragments：上游注入的 ComfortShell/DevConfig 与 ADR-0006 退役片段）撤出 bootstrap 常驻路径——本仓片段机制 10-22 退役、早于首个 tag，上游注入物按本文划分属机器史，两主人机早已清空，保留只是空转。② 同批撤出 vp 退役迁移（三布局目录 + 用户 PATH）：它是 2026-10-31 vp→mise 换轨时加进清单的，当时既未回写本 ADR、也未进 README 披露面——自行使用 vp 的 fork 用户会在不知情下被删目录，与「清单外一概不碰」相悖；主人两机 2026-11-01 已收口（工单39）。两类残留统一归 `wdc clean-legacy` 按签名清扫（默认只报告，`-Fix` 才清 SafeToFix 项；此前与随航清理同清单并存、靠手工同步）。存量机影响：≤v0.8.0 升级用户的 vp / fragment 清理不再随 bootstrap 自动发生，走 `docs/upgrade-v1.md` 既有步骤 `wdc clean-legacy` → `-Fix`；`wdc exit` T2 仍自动跑 `clean-legacy -Fix`。

**修订标注二（2026-12-19，onboarding-simplification/工单06 裁定 #2，主人「按你建议来，尽量做完」授予裁定权）**：历史残留清扫分常驻面与 `-Legacy` 老签名档。① 上条「两类残留统一归 `wdc clean-legacy` 按签名清扫」不变，但 WT fragments（10-22 退役）、vp 退役残留（10-31）、Cascadia per-user 字体三类**老签名**改为 `-Legacy` 才纳入扫描与 `-Fix` 处置——默认报告面只留常驻五类（符号链接残形 / uv 双装遮蔽 / 死计划任务 / 状态目录陈旧物 / LDC 孤儿 backup）。② `wdc exit` T2 仍自动跑 `clean-legacy -Fix -Legacy`，完整退出语义不打折；`wdc clean-legacy -Fix -Legacy` 为手动等价入口。理由：LETH 本机 `clean-legacy` 报告「发现 0 项」、CI runner 的零发现断言腿全绿，老签名每次报告都在空转，而外部 fork 的旧机仍需一条可调用的清扫路径——与本文「清单外一概不碰」同构：默认不动，需要时显式启用。拒绝的替代：**直接删除三类签名**（外部 fork 存量机失去清扫入口，且完整退出承诺留缺口）；**保持八类常驻**（零收益空转，让「零发现断言」的覆盖面含永不复现的历史项）；**改命令表新增子命令**（`docs/cli-parity.md` 双仓契约、三处补全解析器、README 五面同步，成本远高于一个开关）。退役条件：其余机器经 `wdc clean-legacy -Legacy` 亦零发现、v1.x 存量机迁移窗口结束后另立标注评估签名退役——本批只分档不删签名。

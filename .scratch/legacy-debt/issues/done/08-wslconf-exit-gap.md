# 08 wsl.conf 声明键退出面缺口——两键无人回收

Status: done
Type: task

## 问题

ADR-0008（2026-11-14）把 `/etc/wsl.conf` 的两个声明键（`[boot] systemd=true`、`[user] default=<默认用户>`）收归 WDC：由 `setup-ubuntu.sh` root 阶段保护合并写入。ADR-0010 的 T3a（`wdc exit -WithWsl`，2026-11-22）对这两键**只打印指引不代跑**，理由之一是「贴近 LDC 领地」，退路写的是「摘键归未来的 `ldc exit`」。

2026-12-05 只读核查 LDC 仓 HEAD（aa3108c）：

- `ldc exit` **已落地**（`scripts/exit-ldc.sh`、LDC ADR-0024）——「落地后」是过时的将来时；
- `ldc exit` **不碰 wsl.conf**（脚本无一处提及，ADR-0024 全文无 WSL 字样），且 wsl.conf 管理权 11-14 已自 LDC 收回（LDC ADR-0021）。

结论：WDC 写入的两键目前没有任何工具回收。`scripts/exit-wdc.ps1` 运行时指引里「或留给 ldc exit，落地后自动」指向一条不存在的退路。本票开立时已先把该指引文案改真（工单05）；缺口本身待主人定夺。

## 待定夺

- a. `wdc exit -WithWsl` 自己摘两键（保护合并的逆操作；失败模式：发行版未装/未初始化、发行版内 root 编辑）；
- b. 维持手工指引（现状），文档如实声明「wsl.conf 声明键不自动还原」；
- c. 跨仓另议（LDC 侧是否承接）。

涉 LDC 侧事实，按 dev-standard §6 双仓改动自查推进。

## 验收

- [x] 主人裁定 a / b / c，结论记入 Comments
- [x] 选 a 或 c 则另开执行票；选 b 则 ADR-0010 补一句如实声明

## Comments

- 2026-12-05（裁定，主人「按你建议帮我全部搞定」→ **a**）：`wdc exit -WithWsl` 自己摘两键。理由：wsl.conf 管理权 11-14 已收归 WDC（ADR-0008），LDC 侧明示不碰——b 让「完整退出」承诺留永久缺口，c 没有承接方。失败模式（发行版未装 / 未初始化、发行版内 root 编辑）用保护摘除收敛：只摘仍等于声明值的键，机器侧改过值的保留并报告；调用走 `Invoke-WslScript` 有界面（与 bootstrap 提权回合的 WSL 阶段同姿势）。
- 落地 `373cc37`。验收第二款「另开执行票」以本票直接落地替代——主人要求一次做完。跨仓落点（cli-parity 的 exit 行）见工单11。
- 验证：单测 23/23（合并 8 + 摘除 10 + 编排 5）；exit 脚本编排桩测 + 角色端到端 20/20——端到端经真实 wsl.exe → `setup-ubuntu.sh` → lib，对临时文件操作（非 root 被拒 / root 摘除后只剩未管理段 / 幂等 / 摘空删文件），真实 `/etc/wsl.conf` 未动；`wdc exit -WithWsl` 非交互预演 exit 0、零变更；validate 全绿。
- **未实测**：真机上带 `-Yes -WithWsl` 的完整退出没有跑（破坏性，且本机 WSL 环境在用）；摘键后 systemd 不再随发行版启动的后果只按已知机制写进计划文案与 README。

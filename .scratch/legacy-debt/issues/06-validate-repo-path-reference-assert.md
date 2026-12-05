# 06 validate 增仓内路径引用断言——给「机制退役」补一道机器关卡

Status: done
Type: task

## 问题

十余次机制退役，每次漏一两处，是同一种失效：退役靠人脑做引用清扫，没有机器关卡。三起实录同根：

- 6578fef（vp 退役）：提交说明称「.gitattributes 行退役」，实际只删了注释行，`configs/vp-version` 规则留了下来；
- 2f7c51f（上游检查退役）：脚本与基线分别迁址，基线路径没跟上，工具自退役日即失效；
- bef1b63（VSCode 让位）：verify 断言无条件读已删的 `configs/vscode-extensions.txt`，v1.0.0 任何机器跑 `wdc verify` 必 FAIL（v1-program 工单09）。

v1-program 工单09 补的 CI verify 腿防的是「断言引用已删文件」的后果，防不住成因：`.gitattributes` 规则、脚本里的基线路径、注释里的函数名都不在它的面上。

## 内容

`validate.ps1` 增一段「仓内路径引用」断言：对脚本、配置、`.gitattributes`、dotfiles 模板、工作流里的**字面**仓内路径逐个 `Test-Path`，指向不存在的文件即 FAIL。口径从严防误报：

- `.ps1` 经 PowerShell 解析器取字符串字面量（`StringConstantExpressionAst`，不含 here-string 与含变量的可展开串）——here-string 里的帮助文案、运行期生成的日志路径不进断言面；
- 仅认首段为仓内顶级入口（`configs` / `scripts` / `dotfiles` / `docs` / `.github` / 根入口脚本）或以 `../` 起头的字面量；相对路径按「相对仓库根」与「相对脚本目录」两解，任一存在即过；
- `.sh` / `.yml` / `.winget` / `.gitattributes` / 模板取非注释行里的路径记号；
- `.md` 不进断言面（ADR 与协作文档按设计保留史档性引用）。

不引入解释器之外的运行时依赖（dev-standard §4）。

## 验收

- [x] 当前树零发现（validate 全绿）
- [x] 历史回放：对 6578fef / 2f7c51f / 4e207ce 三棵历史树各报出对应残留（孤儿规则 / 基线路径 / 已删清单）
- [x] validate 全绿

## Comments

- 2026-12-05 实施完毕（732e3bc）。`validate.ps1` 增 2.6 节与 `Get-WdcDanglingRepoPathRef`；钩子输出多一行「仓内路径引用（字面路径存在性）」。
- 验证：当前树 40 个文件零发现；历史回放三棵树各命中当时漏清引用且逐棵累加——6578fef → `.gitattributes:5 → configs/vp-version`；2f7c51f → `check-upstream.ps1:23 → ../../docs/upstream-baseline.json`（+前者）；4e207ce → `verify-machine.ps1:57 → configs/vscode-extensions.txt`（+前两者）。validate 全绿。
- 实施中修掉的两处：① 首轮误报 `wdc.ps1` 的 `scripts\adhoc\git-upgrade-schtasks.log`（运行期日志，`*.log` 被 .gitignore 盲吞）——补「`.log` 运行期产物不计」口径；② 回放脚本在 Git Bash 启动的 pwsh 里拿到 MSYS tar、把 `C:\` 当远程主机——改显式调用系统 bsdtar。
- 内容偏差：验收第二条的 4e207ce（v1.0.0 tag）对应 bef1b63 引入的漏清，提交说明里两号并记。

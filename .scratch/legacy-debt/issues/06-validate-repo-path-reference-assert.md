# 06 validate 增仓内路径引用断言——给「机制退役」补一道机器关卡

Status: ready-for-agent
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

- [ ] 当前树零发现（validate 全绿）
- [ ] 历史回放：对 6578fef / 2f7c51f / 4e207ce 三棵历史树各报出对应残留（孤儿规则 / 基线路径 / 已删清单）
- [ ] validate 全绿

## Comments

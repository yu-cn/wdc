# Windows 语言环境的 UTF-8 声明化——不改系统代码页
> **现行摘要**（2026-12-19 补，导航用，不构成立场变更）：`Status: current` · 用户级 PYTHONUTF8=1 + pwsh profile 自设 UTF-8，系统代码页 936 不动 · 修订标注 无。
> 本文正文记立项时的立场与取舍，已失效表述由修订标注回写；[现行事实入口](../state-of-the-union.md) 是「现在是什么」的唯一入口。

2026-12-12 主人问「本机 Windows 下的语言环境适配（PowerShell、Python 的 UTF-8 问题）是否得到比较好的解决」。事实自查结论：机器持久层并未解决，只在两处被兜住——① WDC 自己的入口脚本一律自设 UTF-8 控制台编码（`validate.ps1`、`bootstrap.ps1`、`scripts/wdc.ps1` 等）；② 当前 agent 会话由 ZCode 宿主注入 `PYTHONUTF8=1` / `PYTHONIOENCODING=utf-8`（用户级与系统级环境变量全空，非机器配置）。本机 `ACP`/`OEMCP` 仍为 936、`chcp` 936、系统 locale `zh-CN`；pwsh 7.7.1 的 `[Console]::OutputEncoding` 为 `gb2312`，PS 5.1 的 `$OutputEncoding` 为 `us-ascii`，pwsh profile 里零编码设置。实测两个未覆盖面：交互式 pwsh 捕获 Python 的 UTF-8 中文 stdout 得 `涓鏂囨祴璇`（**字符串数据损坏**，非仅显示问题，v070-parity 工单01 已识别过同族捕获根因）；去掉会话注入变量后 Python 打印 `€`/emoji 直接 `UnicodeEncodeError`、`locale.getpreferredencoding()` 回落 `cp936`。主人定夺「按你建议来，尽量根治」。

## 决策

把 Windows 的 UTF-8 语言环境纳入 WDC 声明面，规则属于仓库、跨机器一致（机器对等，不依赖单机 agent 记忆或会话注入）：

- **用户级 `PYTHONUTF8=1`**：由 Stage 4 的 `scripts/install-languages.ps1` 幂等写入（`User` 作用域、无需提权，新开的任何终端/IDE 都继承）；PEP 540 UTF-8 mode 一次覆盖 stdio、`open()` 默认编码与 `locale.getpreferredencoding()`，比只修 stdio 的 `PYTHONIOENCODING` 彻底。`wdc verify` 断言其等于声明值，`wdc exit` 回收（只删仍等于 `1` 的值，机器侧改过的不碰）。
- **pwsh profile 模板自设 UTF-8**：`dotfiles/windows/pwsh-profile.ps1` 开头设 `[Console]::OutputEncoding` / `[Console]::InputEncoding` / `$OutputEncoding` 为 UTF-8（try/catch 静默降级，与模板既有「存在性守卫」原则一致）。渲染拷贝模型下所有交互式 pwsh 会话及其子进程捕获面一并覆盖；仓库脚本既有的自设纪律不变（`-NoProfile` 面独立）。
- **系统代码页保持 936 不动**：不改 `ACP`/`OEMCP`、不改 PS 5.1 的 profile、不改任何系统级 locale 设置。Windows 侧语言环境的适配采取「应用与 shell 层显式 UTF-8」而非「系统全局 UTF-8」。
- **声明即完整生命周期**：安装（Stage 4 + dotfiles 渲染）、验收（verify 断言 + dotfiles 一致性）、回收（exit）三面同批落地，符合「一次性配置 + 显式更新/回归」（ADR-0009）与「完整退出」（ADR-0010）。

## 取舍

拒绝的替代：**开启系统 Beta UTF-8（ACP=65001）**——需重启、对按 GBK 输出的老程序有兼容风险，且属机器自留地（ADR-0003），跨机不可复制；**只靠会话注入的环境变量**（现状，非机器持久，换终端即失效，正是本次要根治的面）；**只把脚本自设扩到更多脚本**（覆盖不到交互式 pwsh 与第三方脚本启动的子进程）；**profile 里跑 `chcp 65001`**（`[Console]::OutputEncoding` 的 setter 在 Windows 上已设控制台输出代码页，另跑命令徒增输出噪声与失败面）；**用 `PYTHONIOENCODING` 代替 `PYTHONUTF8`**（只修 stdio，`open()` 默认仍按 GBK，中文文件读写照炸）。

已知取舍：交互式 pwsh 按 UTF-8 解码子进程 stdout 后，少数按 GBK 输出的原生程序中文可能显示乱码——这与 WDC 脚本链路长期运行的模式一致，接受之。用户级环境变量写入后，已运行的进程树不回溯继承，需新开终端才生效（新机 bootstrap 后的终端即已生效）。

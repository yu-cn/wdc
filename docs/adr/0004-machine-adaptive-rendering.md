# 机器派生值不入库：通用模板 + 安装期机器适配渲染
> **现行摘要**（2026-12-19 补，导航用，不构成立场变更）：`Status: amended` · 「机器派生值不入库」原则有效；WT fragment 首例已退役，当年拒绝的「复制」已获采纳 · 修订标注 退役补注 1 + 修订标注 1（2026-10-22、12-05）。
> 本文正文记立项时的立场与取舍，已失效表述由修订标注回写；[现行事实入口](../state-of-the-union.md) 是「现在是什么」的唯一入口。

配置中凡由具体机器环境派生的值（WSL 发行版注册 ID、随机的 GUID、本机图标路径、用户名路径），不得硬编码进仓库文件——它们跨机必错（第二台机实测：WT 的 Ubuntu 条目因 GUID 与发行版 ID 派生规则失效而消失；WT 保存设置时又把本机路径写穿符号链接进仓库）。模式与身份文件（ADR-0003 的 `~/.gitidentity`）同构：**仓库只存通用模板与生成逻辑，机器派生值在 bootstrap 安装期解析，渲染到机器本地、不入仓库的位置**。

首例落地（已整体退役，见本段退役补注与修订标注）：Windows Terminal 的 WSL profile。settings.json 模板只保留跨机不变的内容（配色、字体、通用 profile），不含任何 WSL 条目；`scripts/install-wt-profiles.ps1` 枚举本机 WSL 发行版（注册表 Lxss），按实际名称/ID/图标路径生成 fragment（`%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\WDC\wdc-wsl.json`，机器本地文件），每次 bootstrap 重渲染、发行版增减自动跟随，GUID 用名字哈希派生保证稳定。验收断言检查 fragment 在位。**补注（2026-10-21）**：首版把 fragment 写到了包内 `LocalState\fragments`——WT 并不读取该位置（官方路径是 `%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\<源名>\`），实测长期不生效，而 verify 因只断言「文件在位」而全绿掩盖了这一点；已改写官方路径并同步断言，实录入坑⑫。已知残余限制：用户在 WT 设置 UI 里做任何保存，WT 会把全量状态（含机器值）重写进被符号链接的 settings.json——verify 的「dotfiles 与 HEAD 一致」断言负责暴露，守则是改终端设置改仓库模板而非 UI。**退役补注（2026-10-22）**：本 ADR 的 WT fragment 首例整体退役——官方路径上的片段机制在 WT 1.24 实测不可依赖（连 WSL 自带片段也不物化），WSL profile 改静态声明进模板（静态条目零机器派生值，本 ADR 的担忧不适用），详见 ADR-0006；「机器派生值不入库」原则继续适用于真正的派生值。

拒绝的替代：把发行版名写死进模板（名字/ID 因机而异，正是本决策要消除的）；放弃 settings.json 符号链接改为复制（失去「仓库是唯一主人」的漂移可见性）。（已不现行：该替代已获采纳，见修订标注）

**修订标注（2026-12-05，legacy-debt 工单05，对齐既成事实、零新决策）**：① 本原则的现行落地：`.wslconfig` 的核数/内存配额（模板入仓、派生值安装期公式渲染、不入 dotfiles-map 静态模型，ADR-0008）与 pwsh init 产物缓存（`%LOCALAPPDATA%\wdc\cache\`，机器本地派生资产）；WT fragment 首例如上已退役，WT 的 WSL profile 为静态声明（ADR-0006）。② 符号链接时代的表述不再现行：dotfiles 自 [LDC ADR-0015](https://github.com/yu-cn/ldc/blob/main/docs/adr/0015-copy-render-not-symlink.md) 起渲染拷贝落地，机器侧工具直改落点不再写穿仓库——当年拒绝的「复制」已获采纳，「漂移可见性」改由渲染账本定向、落点内容断言暴露（GLOSSARY「落点内容断言」「写穿」）。

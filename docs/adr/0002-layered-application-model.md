# 分层应用模型：声明走 winget，编排走 bootstrap，dotfiles 走仓库目录
> **现行摘要**（2026-12-19 补，导航用，不构成立场变更）：`Status: amended` · 三层划分不变；编排层不装运行时、WSL 内部委托 LDC、dotfiles 改渲染拷贝 · 修订标注 1 处（2026-12-05）。
> 本文正文记立项时的立场与取舍，已失效表述由修订标注回写；[现行事实入口](../state-of-the-union.md) 是「现在是什么」的唯一入口。

覆盖面与应用机制定为三层（对应用户决策 Q3/Q5/Q16）：

1. **声明式层**：软件包与 Windows/开发者系统设置（注册表类）用 winget configuration（DSC）声明，幂等、可审查、有 `winget configure validate/test` 无副作用校验。
2. **编排层**：流程控制类步骤——提权与重启续跑、WSL 侧（Ubuntu 内部）安装、dotfiles 链接、nvm/uv 的具体版本安装——由 bootstrap 脚本负责，不强求塞进 DSC。（已不现行，见修订标注：编排层不装运行时、WSL 内部委托 LDC、dotfiles 改渲染拷贝）
3. **dotfiles 层**：Windows 侧与 WSL 侧的个人配置文件作为仓库内独立目录版本化，由 bootstrap 安装（链接/复制）。

关键取舍：不把编排硬塞进 DSC YAML——上游 WindowsDeveloperConfig 正是从 DSC 迁往 PowerShell 引擎（见 docs/research/），其 dev-config.winget 里数百行 YAML 嵌 PowerShell 正是此痛点的证据；但我们也不放弃声明式，只在它擅长的地方用它。拒绝的替代：全 DSC（与 YAML 表达力搏斗）、全 PowerShell（失去声明式与校验，重踩上游弃坑）、配置与 dotfiles 分仓库（迁移多 clone 一次）。

**修订标注（2026-12-05，legacy-debt 工单05，对齐既成事实、零新决策）**：三层划分不变，各层边界自本文立下后的既成演进回写。① 编排层不再安装语言运行时——nvm、vp 先后退役（vp→mise 换轨 2026-10-31），Node 归 mise、Python 归 uv，bootstrap 只设默认环境（`scripts/install-languages.ps1`）。②「WSL 侧（Ubuntu 内部）安装」已不在本仓编排层——发行版内环境委托 LDC 单一实现（工单32、工单41；LDC ADR-0007），WDC 只管 WSL 平台层（ADR-0008）。③ dotfiles 安装方式由符号链接改渲染拷贝（[LDC ADR-0015](https://github.com/yu-cn/ldc/blob/main/docs/adr/0015-copy-render-not-symlink.md)），dotfiles 层只剩 windows / shared 两目录（WSL 侧 dotfiles 2026-10-24 移交 LDC）。

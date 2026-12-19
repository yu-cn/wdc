# state-registry.ps1 — `%LOCALAPPDATA%\wdc` 状态目录已知物清单（单一来源）
# onboarding-simplification/工单05：此前清单直接写在 scripts/clean-legacy.ps1 的白名单里，
# 新增状态文件须与 6 个生产者手工同步（cli.json 漏登曾被 run 44925436956 防回归腿抓住）。
# 本文件是「哪些文件属已知物」的唯一声明面；docs/machine-state.md 记各文件的生产者/消费者/回收者，
# validate.ps1 的状态面登记断言核对该文档与本清单一致。纯数据 + 纯函数，不依赖 common.ps1。

$script:WdcKnownStateNames = @(
    'converged.json',    # 收敛账本（common.ps1 Set/Get-WdcConvergenceLedger；bootstrap-main 记账）
    'rendered.sha256',   # 渲染账本（dotfiles-map.ps1 Get/Set-RenderedState）
    'ubuntu.ico',        # WT Ubuntu profile 图标资产（install-dotfiles.ps1 落点）
    'cache',             # pwsh init 产物缓存目录（lib/pwsh-init-cache.ps1）
    'pre-install',       # pre-install 注册表快照目录（common.ps1 Export-WdcPreInstallSnapshot）
    'cli.json'           # wdc CLI 注入选择（bootstrap.ps1 首跑问一次；dotfiles-map.ps1 读）
)

function Get-WdcKnownStateNames {
    # 返回数组副本，防调用方就地改动污染 $script: 声明面
    return @($script:WdcKnownStateNames)
}

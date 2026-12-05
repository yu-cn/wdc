#Requires -Version 7
# remove-leftovers.ps1 — 移除清单执行器（GLOSSARY: 移除清单 / 机器自留地）
# 语义（ADR-0007）：清单只含与声明安装真冲突的「迁移冲突」项——VSCode 商店 MSIX（不卸则双编辑器并存）。
# 历史机制残留不在此处清理：WT fragments（上游注入物 + 本仓 ADR-0006 退役片段）与 vp 退役布局 / PATH
# 原随航于本脚本，2026-12-05 起并入 wdc clean-legacy 按签名清扫（默认只报告，-Fix 才清 SafeToFix 项；
# ADR-0007 修订标注，legacy-debt 工单04）。更早的主人机史项（Oh My Posh / 语言栈 / nvm / .NET / WSL Go）
# 已随 ADR-0007 首轮收敛全部退出。
# 原则：只动清单内的东西，清单逐项披露于 README；清单外一概不碰；幂等；全用户级，无需提权。
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib/common.ps1')

# ---------------------------------------------------------------------------
# 1/1 · VSCode 商店 MSIX 版（迁移冲突：不卸则双 VSCode 并存；用户级卸载，无需提权）
# ---------------------------------------------------------------------------
Write-Phase '移除清单 1/1 - VSCode 商店版'
# 只拦 Store 签名的商店版；VSCode 自更新注册的 Developer 签名 identity 包不碰（坑13：卸了随自更新回归）
$msix = Get-AppxPackage -Name 'Microsoft.VisualStudioCode' -ErrorAction SilentlyContinue |
    Where-Object SignatureKind -eq 'Store'
if ($msix) {
    $msix | Remove-AppxPackage
    Write-Step 'VSCode MSIX' 'CHANGED' '商店版已卸载（用户数据与 winget 版独立，互不影响）'
} else {
    Write-Step 'VSCode MSIX' 'OK' '不存在（VSCode 自身 identity 包非商店版，不处理）'
}

Write-Phase '移除清单汇总'
Write-Step '移除清单' 'OK' '全部完成'
exit 0

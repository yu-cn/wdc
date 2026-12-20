#Requires -Version 7
# test-stage3-failed-units.ps1 — winget configure 输出的失败单元解析单测（dev-env/工单46）
# 背景（2026-12-20 ASUS 实录）：Stage 3 的定向提示此前按全文 grep 单元名判——winget 在 apply 前整份回显声明，
# 单元头每单元出现两次，域内任何失败都误报「失败含 Git 单元」。本单测钉住结构解析：只认结果段。
# 样本取自真机 elevated 日志形态（声明回显 + 结果段）；不跑 winget、不触网。
# 跑法：pwsh scripts/lib/test-stage3-failed-units.ps1 -ConfigFile configs/cli-tools.winget（validate 7/9 接线；
# -ConfigFile 传真实声明文件——单元名 → 包 id 的映射用真文件验）
# 退出码：0 全过 / 1 有失败用例
[CmdletBinding()]
param([Parameter(Mandatory)][string]$ConfigFile)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

$script:pass = 0; $script:fail = 0
function Check([string]$Name, [bool]$Cond) { if ($Cond) { $script:pass++; "  [OK]   $Name" } else { $script:fail++; "  [FAIL] $Name" } }
function Split-Sample([string]$Text) { @($Text -split '\r?\n' | Where-Object { $_ -ne '' }) }

# 样本一：Git / Jq 成功，Fzf 被 winget 1.30 提权守卫终止——单元头各出现两次（回显段 + 结果段）
$guardSample = Split-Sample @'
Microsoft.WinGet/Package [Git]
  Git（.gitconfig 由 dotfiles 层管理）
  Settings:
    id: Git.Git
Microsoft.WinGet/Package [Jq]
  jq
  Settings:
    id: jqlang.jq
Microsoft.WinGet/Package [Fzf]
  fzf 模糊查找
  Settings:
    id: junegunn.fzf
You are responsible for understanding the configuration settings you are choosing to execute.
Microsoft.WinGet/Package [Git]
  Unit successfully applied.
Microsoft.WinGet/Package [Jq]
  Unit successfully applied.
Microsoft.WinGet/Package [Fzf]
  The configuration unit failed while attempting to apply the desired state.
2026-12-20T13:09:04.375410Z ERROR Failed to run process 'winget': Command: Resource 'winget' [exit code -1978335107] <E> [CLI ] Terminating context: 0x8a15007d at C:\__w\1\s\external\pkg\src\AppInstallerCLICore\Workflows\PortableFlow.cpp:38
<E> [CLI ] Terminating context: 0x8a15007d at :0…
<See the log file for additional details>
Some of the configuration was not applied successfully.
'@

"=== S1 结构解析：结果段覆盖回显段 ==="
$r = Get-WdcConfigUnitResults -Lines $guardSample
Check '单元数 == 3' ($r.Count -eq 3)
Check "单元序 Git/Jq/Fzf（实际 $($r.Keys -join '/')）" (($r.Keys -join '/') -eq 'Git/Jq/Fzf')
Check 'Git 的段是结果段（回显段的 Settings 已被覆盖）' ((($r['Git']) -join "`n") -match 'Unit successfully applied' -and (($r['Git']) -join "`n") -notmatch 'id: Git.Git')
Check 'Fzf 的段含错误正文' ((($r['Fzf']) -join "`n") -match 'PortableFlow\.cpp')

"=== S2 失败单元：只认结果段的终止码行 ==="
$f = Get-WdcFailedConfigUnits -Lines $guardSample
Check "失败单元只有 Fzf（实际 $($f.Keys -join '/')）" (($f.Keys -join '/') -eq 'Fzf')
Check 'Git 成功——不被回显段误判为失败' (-not $f.Contains('Git'))

"=== S3 提权守卫拦截的包 id ==="
$b = @(Get-WdcAdminContextBlockedPackageIds -Lines $guardSample -ConfigFile $ConfigFile)
Check "拦截清单 == junegunn.fzf（实际 $($b -join '/')）" (($b -join '/') -eq 'junegunn.fzf')

"=== S4 单元名 → 包 id 映射（真实 $([IO.Path]::GetFileName($ConfigFile))）==="
$ids = Get-WdcConfigPackageIds -ConfigFile $ConfigFile
Check "包单元数 == 18（实际 $($ids.Count)）" ($ids.Count -eq 18)
Check 'Fzf → junegunn.fzf' ($ids['Fzf'] -eq 'junegunn.fzf')
Check 'Mise → jdx.mise' ($ids['Mise'] -eq 'jdx.mise')

"=== S5 全绿输出：无失败、无拦截 ==="
$greenSample = Split-Sample @'
Microsoft.WinGet/Package [Git]
  Settings:
    id: Git.Git
Microsoft.WinGet/Package [Git]
  Unit successfully applied.
Configuration successfully applied.
'@
$f = Get-WdcFailedConfigUnits -Lines $greenSample
Check '失败单元为空' ($f.Count -eq 0)
Check '拦截清单为空' (@(Get-WdcAdminContextBlockedPackageIds -Lines $greenSample -ConfigFile $ConfigFile).Count -eq 0)

"=== S6 Git 单元真失败（2026-11-22 形态）：提示成立、不归入守卫拦截 ==="
$gitSample = Split-Sample @'
Microsoft.WinGet/Package [Git]
  Git
Microsoft.WinGet/Package [Git]
  The configuration unit failed while attempting to apply the desired state.
2026-11-21T18:13:05.798513Z ERROR Failed to run process 'winget': Command: Resource 'winget' [exit code -1978335226] <E> [CLI ] ShellExecute installer failed: 1
<E> [CLI ] Terminating context: 0x8a150006 at C:\__w\1\s\external\pkg\src\AppInstallerCLICore\Workflows\InstallFlow.cpp
'@
$f = Get-WdcFailedConfigUnits -Lines $gitSample
Check '失败单元 == Git' ($f.Contains('Git') -and $f.Count -eq 1)
Check '非守卫码——拦截清单为空' (@(Get-WdcAdminContextBlockedPackageIds -Lines $gitSample -ConfigFile $ConfigFile).Count -eq 0)

"=== S7 空输出 / 无单元头的输出 ==="
Check '空输出 → 失败单元为空' ((Get-WdcFailedConfigUnits -Lines @()).Count -eq 0)
Check '空输出 → 拦截清单为空' (@(Get-WdcAdminContextBlockedPackageIds -Lines @() -ConfigFile $ConfigFile).Count -eq 0)
Check '只有散文 → 失败单元为空' ((Get-WdcFailedConfigUnits -Lines @('winget configure 退出码 1', 'Terminating context: 0x8a15007d')).Count -eq 0)

"=== S8 含空行的输出（真机日志首尾与段落间有空行）==="
# Mandatory 参数的数组元素同样不接受空串——2026-12-20 真机日志首行即空行，首版解析函数在此绑定失败
$blankSample = @('') + $guardSample + @('', '')
$f = Get-WdcFailedConfigUnits -Lines $blankSample
Check '空行不致绑定失败，失败单元 == Fzf' ($f.Contains('Fzf') -and $f.Count -eq 1)
Check '拦截清单 == junegunn.fzf' ((@(Get-WdcAdminContextBlockedPackageIds -Lines $blankSample -ConfigFile $ConfigFile) -join '/') -eq 'junegunn.fzf')

"=== S9 caught-exception 形态（2026-11-22 Mise：无 Terminating context 行）仍判失败 ==="
$excSample = Split-Sample @'
Microsoft.WinGet/Package [Mise]
  mise——多语言版本管理器
Microsoft.WinGet/Package [Mise]
  The configuration unit failed while attempting to apply the desired state.
2026-11-21T18:17:48.106560Z ERROR Failed to run process 'winget': Command: Resource 'winget' [exit code -1978335150] <E> [CLI ] Caught std::exception: remove_all: Access is denied.: "<LOCALAPPDATA>\Microsoft\WinGet\Packages\jdx.mise_…\mise"…
<See the log file for additional details>
'@
$f = Get-WdcFailedConfigUnits -Lines $excSample
Check '失败单元 == Mise' ($f.Contains('Mise') -and $f.Count -eq 1)
Check '文件锁不是守卫码——拦截清单为空' (@(Get-WdcAdminContextBlockedPackageIds -Lines $excSample -ConfigFile $ConfigFile).Count -eq 0)

""
"=== Stage 3 失败单元解析单测：$pass 过 / $fail 败 ==="
if ($fail -gt 0) { exit 1 }
exit 0

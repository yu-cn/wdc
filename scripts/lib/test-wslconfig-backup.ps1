#Requires -Version 7
# test-wslconfig-backup.ps1 — Install-WslConfig 备份语义单测（ADR-0008；wsl-tuning 工单04）
# 背景（2026-12-05 LETH 实录）：Install-WslConfig 曾在每次重渲染时无条件覆盖 .bak——首次渲染前的原文件备份被
# WDC 自己的旧渲染物顶掉，仅一行注释的模板更新也会触发，exit -WithWsl「还原 .bak 原文件」随之失真。
# fresh-machine 冒烟只走「首渲染 + 幂等跳过」，覆盖不到「已有落点再重渲染」这条路，故设本单测。
# 跑法：pwsh scripts/lib/test-wslconfig-backup.ps1   （validate 2/3 接线；全程在 %TEMP% 下的沙箱里，不碰真实落点）
# 两段式：外层（默认）建沙箱、以沙箱化的 USERPROFILE / HOME / LOCALAPPDATA 起子 pwsh 跑内层；内层（-Inner）动手前
# 先核对 $HOME、$env:LOCALAPPDATA、落点、账本四条路径都在沙箱内，否则一行不动退出 2。
# 退出码：0 全过 / 1 有失败用例 / 2 沙箱护栏未过（环境把 HOME 钉死在沙箱外时宁可红也不误伤真实落点）。
[CmdletBinding()]
param([switch]$Inner, [string]$Sandbox = '')

$ErrorActionPreference = 'Stop'

if (-not $Inner) {
    # ---- 外层：建沙箱，起子进程；环境变量只在子进程存活期间改写，finally 复位 ----
    $Sandbox = Join-Path $env:TEMP ('wdc-wslconfig-test-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path (Join-Path $Sandbox 'home'), (Join-Path $Sandbox 'la') -Force
    $saved = @{ USERPROFILE = $env:USERPROFILE; HOME = $env:HOME; LOCALAPPDATA = $env:LOCALAPPDATA }
    $code = 2
    try {
        $env:USERPROFILE = Join-Path $Sandbox 'home'
        $env:HOME = $env:USERPROFILE
        $env:LOCALAPPDATA = Join-Path $Sandbox 'la'
        & pwsh -NoProfile -File $PSCommandPath -Inner -Sandbox $Sandbox
        $code = $LASTEXITCODE
    } finally {
        foreach ($k in $saved.Keys) { Set-Item -Path "Env:$k" -Value $saved[$k] }
        Remove-Item -LiteralPath $Sandbox -Recurse -Force -ErrorAction SilentlyContinue
    }
    exit $code
}

# ---- 内层：沙箱护栏 + 断言 ----
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$Sandbox = $Sandbox.TrimEnd('\')
foreach ($guard in @(@{ Name = '$HOME'; Value = $HOME }, @{ Name = 'LOCALAPPDATA'; Value = $env:LOCALAPPDATA })) {
    if (-not $guard.Value.StartsWith($Sandbox, [StringComparison]::OrdinalIgnoreCase)) {
        "沙箱护栏未过：$($guard.Name) 不在沙箱内（$($guard.Value)）——一行不动，退出"
        exit 2
    }
}
. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'wslconfig.ps1')

$repo = Join-Path $Sandbox 'repo'
$null = New-Item -ItemType Directory -Path (Join-Path $repo 'dotfiles\windows') -Force
$tpl = Join-Path $repo 'dotfiles\windows\wslconfig'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot '..\..\dotfiles\windows\wslconfig') -Destination $tpl
$p = Get-WslConfigPaths -RepoRoot $repo
$target = $p.Target
$bak = "$target.bak"
$ledger = Get-WdcRenderStateFile
foreach ($guard in @(@{ Name = '落点'; Value = $target }, @{ Name = '账本'; Value = $ledger })) {
    if (-not $guard.Value.StartsWith($Sandbox, [StringComparison]::OrdinalIgnoreCase)) {
        "沙箱护栏未过：$($guard.Name) 不在沙箱内（$($guard.Value)）——一行不动，退出"
        exit 2
    }
}

$script:pass = 0; $script:fail = 0
function Check([string]$Name, [bool]$Cond) { if ($Cond) { $script:pass++; "  [OK]   $Name" } else { $script:fail++; "  [FAIL] $Name" } }
function Invoke-Render { (Install-WslConfig -RepoRoot $repo *>&1 | ForEach-Object { "$_" }) -join ' | ' }
function Add-TargetLine([string]$Line) { Add-Content -LiteralPath $target -Value $Line }
function Add-TemplateNote([string]$Line) { Add-Content -LiteralPath $tpl -Value "# $Line" }
function Get-NumberedBackupCount { @(Get-ChildItem -Path "$target.bak.*" -File -ErrorAction SilentlyContinue).Count }

"=== S1 全新机器：落点缺失 → 直接渲染，无备份 ==="
$o = Invoke-Render
Check 'CHANGED' ($o -match 'CHANGED')
Check '无 .bak' (-not (Test-Path -LiteralPath $bak))
Check '落点 == 渲染（账本指纹一致）' ((Get-FileHash -LiteralPath $target).Hash -eq (Get-RenderedState -Target $target))

"=== S2 幂等：内容一致 → OK 跳过 ==="
$o = Invoke-Render
Check 'OK 幂等跳过' ($o -match 'OK' -and $o -notmatch 'CHANGED')

"=== S3 纯模板更新（落点未动）→ 直接覆盖，不产备份 ==="
Add-TemplateNote 'template-update-1'
$o = Invoke-Render
Check 'CHANGED' ($o -match 'CHANGED')
Check '无 INFO 备份' ($o -notmatch 'INFO')
Check '仍无 .bak' (-not (Test-Path -LiteralPath $bak))
Check '落点含新注释' ((Get-Content -LiteralPath $target -Raw) -match 'template-update-1')

"=== S4 机器侧改动、无 .bak → 落点存为 .bak 本体 ==="
Add-TargetLine 'machine-edit-A'
$o = Invoke-Render
Check 'INFO 备份' ($o -match 'INFO')
Check '.bak 本体在位' (Test-Path -LiteralPath $bak)
Check '.bak == 机器改动 A' ((Get-Content -LiteralPath $bak -Raw) -match 'machine-edit-A')
Check '落点 == 渲染（改动已收敛）' ((Get-Content -LiteralPath $target -Raw) -notmatch 'machine-edit-A')

"=== S5/S6 再次机器侧改动 ×4 → 编号备份，轮转上限 2，.bak 本体不变 ==="
foreach ($tag in 'B', 'C', 'D', 'E') {
    Add-TargetLine "machine-edit-$tag"
    $o = Invoke-Render
    Check "改动 $tag：INFO 备份" ($o -match 'INFO')
}
$bakBody = Get-Content -LiteralPath $bak -Raw
Check '.bak 本体仍是改动 A（未被覆盖）' ($bakBody -match 'machine-edit-A' -and $bakBody -notmatch 'machine-edit-[BCDE]')
Check "编号备份数 == 2（实际 $(Get-NumberedBackupCount)）" ((Get-NumberedBackupCount) -eq 2)
$oldest = Get-ChildItem -Path "$target.bak.*" -File | Sort-Object LastWriteTime | Select-Object -First 1
Check '最老编号是改动 D（B/C 已轮转掉）' ((Get-Content -LiteralPath $oldest.FullName -Raw) -match 'machine-edit-D')
Check 'S6 期间出现过轮转提示' ($o -match '轮转上限')

"=== S7 有备份在位时的纯模板更新 → 不新增备份 ==="
Add-TemplateNote 'template-update-2'
$o = Invoke-Render
Check 'CHANGED 且无 INFO' ($o -match 'CHANGED' -and $o -notmatch 'INFO')
Check "编号备份数仍 == 2（实际 $(Get-NumberedBackupCount)）" ((Get-NumberedBackupCount) -eq 2)
Check '.bak 本体仍是改动 A' ((Get-Content -LiteralPath $bak -Raw) -match 'machine-edit-A')

"=== S8 存量机：账本丢失 + 模板更新 → 从严备份（编号），.bak 本体不动 ==="
Remove-Item -LiteralPath $ledger -Force
Add-TemplateNote 'template-update-3'
$o = Invoke-Render
Check 'INFO 备份（账本无记录按机器侧从严）' ($o -match 'INFO')
Check '.bak 本体仍是改动 A' ((Get-Content -LiteralPath $bak -Raw) -match 'machine-edit-A')
Check "编号备份数 == 2（实际 $(Get-NumberedBackupCount)）" ((Get-NumberedBackupCount) -eq 2)

""
"=== .wslconfig 备份语义单测：$pass 过 / $fail 败 ==="
if ($fail -gt 0) { exit 1 }
exit 0

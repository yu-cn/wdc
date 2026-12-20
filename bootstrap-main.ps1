#Requires -Version 7
# bootstrap-main.ps1 - WDC 收敛逻辑本体（PowerShell 7）
# 由根 bootstrap.ps1 引导层定位/自举 PowerShell 7 后带参转发；已有 PS7 的机器也可直调。
# 用法:
#   pwsh bootstrap-main.ps1                # 完整收敛（需要管理员，未提权时自动请求；提权子回合跑完全部七阶段）
#   pwsh bootstrap-main.ps1 -ValidateOnly  # 只做无副作用校验
#   pwsh bootstrap-main.ps1 -NoElevate     # 非提权单回合（排障逃生通道：apply 与 WSL 启用受限跳过）
[CmdletBinding()]
param(
    [switch]$ValidateOnly,
    [switch]$NoElevate,
    [switch]$ElevatedPass,  # 内部参数：提权子回合标记（由自动串联产生，勿手动使用）
    [switch]$SkipValidate   # v070-parity/工单02：调用方已确认 HEAD==origin/main（wdc sync 无更新场景）——CI 已把关同一 commit，Stage 2 降级 SKIP
)
$ErrorActionPreference = 'Stop'
# 控制台统一 UTF-8：修正中文在 GBK 代码页窗口里的乱码（显示问题，不影响执行）
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8
} catch { }
. (Join-Path $PSScriptRoot 'scripts/lib/common.ps1')

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$script:Stages = [System.Collections.Generic.List[object]]::new()

# 日志落盘：排障不再依赖事后拍状态快照（logs/ 已被 .gitignore 的 *.log 覆盖）
$logDir = Join-Path $PSScriptRoot 'logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
# 日志轮转：只保留最近 20 份，避免长期累积
Get-ChildItem $logDir -Filter '*.log' -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -Skip 20 |
    Remove-Item -Force -ErrorAction SilentlyContinue
$logFile = Join-Path $logDir ("bootstrap-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
# 提权子回合不自建 transcript（dev-env/工单19）：其输出由父进程的 Tee 包装落盘到 elevated-*.log——
# transcript 在原生日令交互下会中断（dev-env/工单19 实录），外层包装进程持有的管道独立存续
if (-not $ElevatedPass) {
    try { Start-Transcript -Path $logFile -ErrorAction SilentlyContinue | Out-Null } catch { }
}

function Invoke-Stage {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][scriptblock]$Body
    )
    Write-Phase $Name
    $stageSw = [System.Diagnostics.Stopwatch]::StartNew()
    $ok = $true
    try { $ok = & $Body } catch {
        Write-Step $Name 'FAIL' $_.Exception.Message
        $ok = $false
    }
    $stageSw.Stop()
    $script:Stages.Add([pscustomobject]@{ Name = $Name; Ok = $ok; Secs = $stageSw.Elapsed.TotalSeconds })
    return $ok
}

# ---------------------------------------------------------------------------
# Stage 1/7 · Preflight 预检
# ---------------------------------------------------------------------------
$elevated = $false
$null = Invoke-Stage 'Stage 1/7 - Preflight 预检' {
    $script:elevated = Test-IsElevated
    if ($elevated) { Write-Step '提权状态' 'OK' '管理员 - 全部阶段可执行' }
    else { Write-Step '提权状态' 'SKIP' '普通用户 - HKLM 注册表与全机安装将受限' }
    Write-Step '工作目录' 'INFO' $PSScriptRoot
    # 全新机器的 winget configure 默认未启用（dev-env/工单31）：validate/apply 全线退 -1978335127——
    # Stage 2/3 前幂等启用一次（需 store access；首次可能 E_ABORT，重试即成）。-ValidateOnly 跳过（无副作用承诺）
    if ($elevated -and -not $ValidateOnly) {
        $enabled = $false
        foreach ($i in 1..3) {
            & winget configure --enable 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) { $enabled = $true; break }
            Start-Sleep -Seconds 8
        }
        if ($enabled) { Write-Step 'configure 组件' 'OK' 'winget configure 已启用（幂等）' }
        else { Write-Step 'configure 组件' 'INFO' 'winget configure --enable 未成——Stage 2/3 将受限；手工：管理员终端 winget configure --enable' }
    }
    return $true
}

# 单命令一键收敛（dev-env/工单16 → dev-env/工单30 全程提权重构）：未提权完整模式下弹一次 UAC，
# 提权子回合一回合跑完全部七阶段（含 WSL——坑①已由调用纪律根除，见 scripts/lib/common.ps1）；
# 父回合只等待并转发退出码，不再补跑任何阶段。子回合日志经 Tee 落盘（dev-env/工单19）。
if (-not $elevated -and -not $ValidateOnly -and -not $NoElevate -and -not $ElevatedPass) {
    Write-Phase '提权收敛（管理员子回合·全程七阶段）'
    $childLog = Join-Path $logDir ("elevated-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $skipValArg = if ($SkipValidate) { ' -SkipValidate' } else { '' }
    $childCmd = "& '$PSCommandPath' -ElevatedPass$skipValArg *>&1 | Tee-Object -FilePath '$childLog'; exit `$LASTEXITCODE"
    $relaunchArgs = @('-NoProfile', '-Command', $childCmd)
    $childSw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $child = Start-Process pwsh -Verb RunAs -ArgumentList $relaunchArgs -PassThru -Wait
        $childSw.Stop()
        $childOk = ($child.ExitCode -eq 0)
        Write-Step '提权子回合' ($childOk ? 'OK' : 'FAIL') "全程收敛退出码 $($child.ExitCode)（$([int]$childSw.Elapsed.TotalSeconds)s）"
        Write-Step '日志' 'INFO' $childLog
        Write-Step 'bootstrap' ($childOk ? 'OK' : 'FAIL') ($childOk ? '收敛完成（幂等：重跑应零变更）' : '未全绿——完整日志见上；尾部：wdc log')
        try { Stop-Transcript | Out-Null } catch { }
        exit $child.ExitCode
    } catch {
        Write-Step '提权' 'FAIL' 'UAC 被取消或不可用。重试，或用 -NoElevate 走非提权单回合（apply 与 WSL 启用受限）'
        try { Stop-Transcript | Out-Null } catch { }
        exit 1
    }
}

# ---------------------------------------------------------------------------
# 运行锁 + 待续跑任务消解（GLOSSARY「运行锁」「续跑任务」；上游 Global\WindowsDevConfigSetup 同思想）
# 取锁点在提权重发分支之后：只有真正跑阶段的进程持锁（提权直跑 / -ElevatedPass 子回合 / -NoElevate），
# 5.1 引导层与提权父进程不取锁——否则父进程持锁、提权子进程进不来即假死锁。
# 待续跑任务在真实收敛启动时清除：要么本次正是续跑、要么人工已接管，残留绝不跨收敛存续。
$script:RunLock = $null
if (-not $ValidateOnly) {
    $script:RunLock = Enter-WdcRunLock
    if (-not $script:RunLock) {
        Write-Step '运行锁' 'FAIL' '已有一次收敛在跑——等它结束后再跑（本次退出，退出码 3）'
        try { Stop-Transcript | Out-Null } catch { }
        exit 3
    }
    Remove-WdcResumeTask
}

# ---------------------------------------------------------------------------
# Stage 2/7 · Validate 无副作用校验
# ---------------------------------------------------------------------------
$null = Invoke-Stage 'Stage 2/7 - Validate 无副作用校验' {
    # 跳过条件是「同一 commit CI 已把关」（wdc sync 无更新场景，v070-parity/工单02）——非取消把关；
    # 手工直跑 bootstrap 无此参，validate 照跑（本地硬关不破，dev-standard §4）
    if ($SkipValidate) { Write-Step 'validate.ps1' 'SKIP' 'HEAD==origin/main——CI 已把关同一 commit（wdc sync 无更新，v070-parity/工单02）'; return $true }
    # 子进程 stdout 不入本阶段返回值（Invoke-Subscript 负责转发到 Host），返回值只留 bool
    $ok = Invoke-Subscript -Label 'validate.ps1' -Path (Join-Path $PSScriptRoot 'validate.ps1')
    if (-not $ok) { Write-Host '  校验未通过——后续阶段仍执行（幂等重跑可收敛），结果见 Summary' -ForegroundColor Red }
    return $ok
}

# ---------------------------------------------------------------------------
# Stage 3/7 · Apply 应用声明配置（winget configure，按依赖序：设置 -> 软件）
# ---------------------------------------------------------------------------
$null = Invoke-Stage 'Stage 3/7 - Apply 应用声明配置' {
    if ($ValidateOnly) { Write-Step '应用配置' 'SKIP' '-ValidateOnly 模式不执行'; return $true }
    if (-not $elevated) {
        Write-Step '应用配置' 'SKIP' '需要管理员；本阶段已跳过（其余用户级阶段继续）'
        return $true
    }
    # 域清单与顺序走 Get-WdcDomains 单一来源（内置与 configs/ 目录的一致性校验）；语言版本走编排层 install-languages.ps1 钉子，无 .winget 域
    $domainOrder = Get-WdcDomains
    $allOk = $true
    # 注：曾试验「先 configure test 漂移=0 再跳过 apply」（dev-env/工单18），实测 test 与 apply 的耗时几乎相同
    # （瓶颈是 winget 每次调用的固定开销），漂移>0 时反而多付一次——已回退，维持直接应用。
    foreach ($domain in $domainOrder) {
        $file = Join-Path $PSScriptRoot "configs/$domain.winget"
        # pre-install 快照（exit-mechanism 工单01）：首次 apply base-windows 前一次性导出原值——
        # wdc exit 的还原基准层；marker 幂等，存量机记「快照缺席」（宁缺毋假）
        if ($domain -eq 'base-windows') {
            $snap = Export-WdcPreInstallSnapshot
            Write-Step 'pre-install 快照' $snap.Status $snap.Note
        }
        $units = @(Select-String -Path $file -Pattern '^- type: ').Count
        Write-Step $domain 'INFO' "winget configure 应用中（$units 单元，长域可达 5–10 分钟）——逐单元流式输出见下（dev-env/工单40：原整域收完回放致 base-windows 后长静默）"
        $unitOut = [System.Collections.Generic.List[string]]::new()
        & winget configure --file $file --accept-configuration-agreements --disable-interactivity 2>&1 |
            ForEach-Object { Write-Host $_; $unitOut.Add([string]$_) }
        $code = $LASTEXITCODE
        if (Test-WingetExitCode -ExitCode $code -Operation 'configure') { Write-Step $domain 'OK' }
        else {
            Write-Step $domain 'FAIL' "winget configure 退出码 $code"; $allOk = $false
            # 定向提示只认失败单元的结果段（Get-WdcFailedConfigUnits）：winget 在 apply 前整份回显声明，
            # 按全文 grep 单元名则域内任何失败都误触发（Git 提示此前即如此，dev-env/工单46 订正）
            $failedUnits = Get-WdcFailedConfigUnits -Lines $unitOut
            # Git 单元（dev-env/工单43）：agent 会话宿主即 Git Bash，安装器 in-use 检查必拦（坑14）——指路专用通道
            if ($failedUnits.Contains('Git')) {
                Write-Step $domain 'INFO' 'Git 单元失败——会话内直接升级必被 in-use 检查拦（坑14）；专用通道：wdc upgrade-git（计划任务脱离会话进程树）'
            }
            # portable 单元（dev-env/工单46 方案 A）：winget 1.30 起完整管理员令牌动不了 user 作用域 portable 包
            #（0x8A15007D，坑22）——本阶段恒提权，此类单元一有新版即败、重跑无效；处置 = 非提权逐包升级后再 sync
            $blocked = Get-WdcAdminContextBlockedPackageIds -Lines $unitOut -ConfigFile $file
            if ($blocked.Count -gt 0) {
                $cmds = ($blocked | ForEach-Object { "winget upgrade -e --id $_ --disable-interactivity" }) -join '; '
                Write-Step $domain 'INFO' "$($blocked.Count) 个 portable 单元被 winget 1.30 提权守卫拦截（0x8A15007D）——重跑无效；在非提权终端逐包升级后再 sync：$cmds（Mise 留到无 agent 会话的终端做：被占用时升级半途失败，mise 会从 PATH 消失）"
            }
        }
    }
    return $allOk
}

# ---------------------------------------------------------------------------
# Stage 4/7 · 用户级安装（语言默认环境；无需提权）
# ---------------------------------------------------------------------------
$null = Invoke-Stage 'Stage 4/7 - 用户级安装（语言默认环境）' {
    if ($ValidateOnly) { Write-Step '用户级安装' 'SKIP' '-ValidateOnly 模式不执行'; return $true }
    return (Invoke-Subscript -Label 'install-languages.ps1' -Path (Join-Path $PSScriptRoot 'scripts/install-languages.ps1'))
}

# ---------------------------------------------------------------------------
# Stage 5/7 · 移除清单（迁移冲突，ADR-0007——幂等、全用户级，无「先装后拆」依赖）。
# 历史机制残留（fragments / vp）不在常驻路径：归 wdc clean-legacy 按签名清扫（ADR-0007 修订标注）
# ---------------------------------------------------------------------------
$null = Invoke-Stage 'Stage 5/7 - 移除清单（迁移冲突）' {
    if ($ValidateOnly) { Write-Step '移除清单' 'SKIP' '-ValidateOnly 模式不执行'; return $true }
    return (Invoke-Subscript -Label 'remove-leftovers.ps1' -Path (Join-Path $PSScriptRoot 'scripts/remove-leftovers.ps1'))
}

# ---------------------------------------------------------------------------
# Stage 6/7 · WSL 侧（安装编排 + 发行版内环境）
# ---------------------------------------------------------------------------
$null = Invoke-Stage 'Stage 6/7 - WSL 侧（安装编排 + 发行版环境）' {
    if ($ValidateOnly) { Write-Step 'WSL' 'SKIP' '-ValidateOnly 模式不执行'; return $true }
    # dev-env/工单30：全程提权下 WSL 阶段在提权回合真实执行——坑①由调用纪律根除（安装类新控制台不捕获、
    # 查询/发行版内走有界文件捕获，见 scripts/lib/common.ps1）；未全绿时提示 -NoElevate 逃生通道
    $allOk = $true
    foreach ($s in 'install-wsl.ps1', 'install-wsl-env.ps1') {
        if (-not (Invoke-Subscript -Label $s -Path (Join-Path $PSScriptRoot "scripts/$s"))) { $allOk = $false }
    }
    if (-not $allOk) { Write-Step 'WSL' 'INFO' '可试 pwsh bootstrap.ps1 -NoElevate 在非提权上下文补跑（坑①逃生通道）' }
    return $allOk
}

# ---------------------------------------------------------------------------
# Stage 7/7 · Dotfiles 安装
# ---------------------------------------------------------------------------
$null = Invoke-Stage 'Stage 7/7 - Dotfiles 安装' {
    if ($ValidateOnly) { Write-Step 'dotfiles' 'SKIP' '-ValidateOnly 模式不执行'; return $true }
    if (-not (Invoke-Subscript -Label 'install-dotfiles.ps1' -Path (Join-Path $PSScriptRoot 'scripts/install-dotfiles.ps1'))) { return $false }
    # pre-commit 钩子接线（dev-env/工单23）：collaboration 承诺的「钩子把关」此前靠手工接线、实测主机未接——
    # 每次 bootstrap 幂等确保（repo-local 配置，不动全局）
    & git -C $PSScriptRoot config core.hooksPath .githooks
    if ($LASTEXITCODE -eq 0) { Write-Step 'pre-commit 钩子' 'OK' 'core.hooksPath → .githooks（repo-local）' }
    else { Write-Step 'pre-commit 钩子' 'FAIL' "git config 退出码 $LASTEXITCODE"; return $false }
    return $true
}

# ---------------------------------------------------------------------------
# Summary 汇总
# ---------------------------------------------------------------------------
Write-Phase 'Summary 汇总'
$failed = @($script:Stages | Where-Object { -not $_.Ok })
foreach ($s in $script:Stages) {
    $secs = if ($null -ne $s.Secs) { "（{0:n1}s）" -f $s.Secs } else { '' }
    Write-Step $s.Name ($s.Ok ? 'OK' : 'FAIL') $secs.Trim()
}
# 首跑手工步骤提醒（dev-env/工单29）：身份占位未填不算收敛失败——不入 Stages、不改退出码；
# 但 Summary 必须可见，否则要到第一次 git commit 被「防错护栏」拒了才发现
if (-not $ValidateOnly -and -not (Test-GitIdentityEffective)) {
    Write-Step '身份文件' 'CHANGED' '占位未填写——编辑 ~/.gitidentity，否则 git 拒绝提交'
}
Write-Step '耗时' 'INFO' "$([int]$sw.Elapsed.TotalSeconds)s"
if ($failed.Count -eq 0) {
    Write-Step 'bootstrap' 'OK' '收敛完成（幂等：重跑应零变更）'
    # 收敛账本（dev-env/工单42）：全量收敛成功尾部记账，wdc sync 快速路径据此跳过 bootstrap。
    # 只在提权上下文写（-ElevatedPass 子回合 / 管理员直跑 / 管理员终端 -NoElevate——三者
    # Stage 3 Apply 都真实执行过）：-ValidateOnly 无副作用不写；非提权 -NoElevate 半量
    # （Apply SKIP）不写——假账本会让后续 sync 假绿，宁可慢不可假绿；中途失败不写。
    # 写在本处（而非 wdc.ps1）：wdc sync 与直接跑 bootstrap 两条路径同点记账，单一来源。
    if ($elevated) {
        try {
            $head = [string](git -C $PSScriptRoot rev-parse HEAD 2>$null)
            if ($LASTEXITCODE -eq 0 -and $head) {
                Set-WdcConvergenceLedger -Commit $head
                Write-Step '收敛账本' 'OK' "converged.json 已记账（commit $($head.Substring(0, 7))）"
            } else {
                Write-Step '收敛账本' 'INFO' 'HEAD 取值未成——不记账（下次 sync 回退全量，安全侧）'
            }
        } catch {
            Write-Step '收敛账本' 'INFO' "记账未成（$($_.Exception.Message)）——下次 sync 回退全量，安全侧"
        }
    }
    if ($script:RunLock) { Exit-WdcRunLock $script:RunLock }
    try { Stop-Transcript | Out-Null } catch { }
    exit 0
} else {
    Write-Step 'bootstrap' 'FAIL' "$($failed.Count) 个阶段未通过"
    # 提权子回合不写 transcript（见文件头），它的日志是父回合 Tee 出的 elevated-*.log——拿子回合时间戳
    # 拼出的 $logFile 并不存在（2026-12-20 实录：失败汇总指向一个没落盘的文件名，dev-env/工单46）
    Write-Step '日志' 'INFO' $(if ($ElevatedPass) { Get-WdcLatestElevatedLog -LogDir $logDir } else { $logFile })
    if ($script:RunLock) { Exit-WdcRunLock $script:RunLock }
    try { Stop-Transcript | Out-Null } catch { }
    exit 1
}

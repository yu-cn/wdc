#Requires -Version 7
# validate.ps1 - 无副作用校验入口：配置文件 schema 校验 + PowerShell 脚本静态检查
# 独立可用（不需要管理员）：pwsh validate.ps1
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
# 控制台统一 UTF-8：修正中文在 GBK 代码页窗口里的乱码
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8
} catch { }
. (Join-Path $PSScriptRoot 'scripts/lib/common.ps1')

$failCount = 0

# --- 1. winget configuration 逐份校验 ---
Write-Phase 'Validate 1/9 - winget 配置校验'
$configDir = Join-Path $PSScriptRoot 'configs'
$configFiles = @(Get-ChildItem $configDir -Filter '*.winget' -ErrorAction SilentlyContinue)
if ($configFiles.Count -eq 0) {
    Write-Step '配置目录' 'FAIL' "configs/ 下没有 .winget 文件"
    $failCount++
}
foreach ($f in $configFiles) {
    # 退出码语义一处定义于 common.ps1 的 Test-WingetExitCode（含 1=仅警告的良性判定与出处注释）；
    # --ignore-warnings 抑制警告文本输出，不改变退出码
    & winget configure validate --file $f.FullName --ignore-warnings 2>&1 | Out-Null
    $code = $LASTEXITCODE
    if (-not (Test-WingetExitCode -ExitCode $code -Operation 'validate')) {
        # 抖动吸收（两段式，皆只在失败路径付成本）：热源抖动 5s 后原样重试；
        # 冷源（全新机器首个 winget 调用）源索引坏态更久——source update 修复后再试最后一回。
        # 实录：push-CI 三红皆 base-windows 首调（0x80070002/E_FAIL，随后即绿）；
        # fresh-machine 冷源曾连败两次（2026-10-21 run 39635213895）。确定性 schema 错误三试仍红，不掩盖真问题
        Start-Sleep -Seconds 5
        & winget configure validate --file $f.FullName --ignore-warnings 2>&1 | Out-Null
        $code = $LASTEXITCODE
        if (-not (Test-WingetExitCode -ExitCode $code -Operation 'validate')) {
            & winget source update --disable-interactivity 2>&1 | Out-Null
            & winget configure validate --file $f.FullName --ignore-warnings 2>&1 | Out-Null
            $code = $LASTEXITCODE
        }
    }
    if (Test-WingetExitCode -ExitCode $code -Operation 'validate') {
        Write-Step $f.Name 'OK'
    } else {
        Write-Step $f.Name 'FAIL' "winget configure validate 退出码 $code"
        $failCount++
    }
}

# --- 2. PowerShell 脚本静态检查 ---
Write-Phase 'Validate 2/9 - 脚本静态检查'
$scriptFiles = @()
$scriptFiles += (Get-ChildItem (Join-Path $PSScriptRoot 'scripts') -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue)
foreach ($rootScript in 'bootstrap.ps1', 'bootstrap-main.ps1') {
    $p = Join-Path $PSScriptRoot $rootScript
    if (Test-Path $p) { $scriptFiles += Get-Item $p }
}
$self = Get-Item $PSCommandPath
$scriptFiles = @($scriptFiles | Where-Object { $_.FullName -ne $self.FullName })

# PSScriptAnalyzer 缺失时降级放行、CI 兜底（dev-standard §4「不得引入解释器之外的运行时硬依赖」；
# legacy-debt 工单10）：此前首跑会 Install-Module 到用户范围——与本入口的「无副作用」承诺有出入。
# 完整静态检查所需模块改由 CI 工作流自备（见 .github/workflows/validate.yml）
if (-not (Get-Module -ListAvailable PSScriptAnalyzer)) {
    Write-Step 'PSScriptAnalyzer' 'SKIP' "未装——降级为语法解析检查，完整静态检查由 CI 兜底。本地要完整检查：Install-Module PSScriptAnalyzer -Scope CurrentUser"
}

foreach ($f in $scriptFiles) {
    if (Get-Module -ListAvailable PSScriptAnalyzer) {
        $r = @(Invoke-ScriptAnalyzer -Path $f.FullName -Severity Error)
        if ($r.Count -eq 0) {
            Write-Step $f.Name 'OK'
        } else {
            $detail = ($r | ForEach-Object { "$($_.RuleName):$($_.Line)" }) -join '; '
            Write-Step $f.Name 'FAIL' $detail
            $failCount++
        }
    } else {
        $tokens = $null; $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors) | Out-Null
        $errors = @($errors)
        if ($errors.Count -eq 0) { Write-Step $f.Name 'OK' '（语法级）' }
        else {
            $detail = ($errors | Select-Object -First 3 | ForEach-Object { $_.Message }) -join '; '
            Write-Step $f.Name 'FAIL' $detail
            $failCount++
        }
    }
}

# --- 3. CLI parity 契约断言（cli-ux/工单07）：实现命令表 == docs/cli-parity.md 契约注释行 ---
# 双仓同源契约（主作者位 LDC）由 dev-standard-guard 周检文件一致性；本断言把「改实现忘改契约」提前到提交时
Write-Phase 'Validate 3/9 - CLI parity 契约断言'
$wdcScriptPath = Join-Path $PSScriptRoot 'scripts\wdc.ps1'
$parityDocPath = Join-Path $PSScriptRoot 'docs\cli-parity.md'
$mImpl = [regex]::Match((Get-Content $wdcScriptPath -Raw), '(?m)^\s*\$wdcCommands\s*=\s*(.+?)\s*$')
$implCmds = @([regex]::Matches($mImpl.Groups[1].Value, "'([^']+)'") | ForEach-Object { $_.Groups[1].Value })
$mContract = [regex]::Match((Get-Content $parityDocPath -Raw), '(?m)^<!-- wdc-commands: (.+?) -->\s*$')
$contractCmds = @($mContract.Groups[1].Value -split '\s+' | Where-Object { $_ })
if ($mImpl.Success -and $mContract.Success -and ($implCmds -join ' ') -eq ($contractCmds -join ' ')) {
    Write-Step 'CLI parity 契约（wdc 命令表）' 'OK' ($implCmds -join ' ')
} else {
    Write-Step 'CLI parity 契约（wdc 命令表）' 'FAIL' ("实现「$($implCmds -join ' ')」≠ 契约「$($contractCmds -join ' ')」——改实现须同批改 docs/cli-parity.md（主作者位 LDC，双仓同源拷贝）")
    $failCount++
}

# --- 4. 命令面解析一致性断言（onboarding-simplification/工单05）---
# $wdcCommands 是单一来源，但被 3 处正则各解析一遍：validate 契约断言（上节）、pwsh profile 的 Tab 补全、
# Git Bash bashrc 的 Tab 补全（sed 取赋值行）。本断言复刻后两种姿势并与实现词表比对——
# 防「改实现忘改解析姿势」的静默漂移；断的是解析契约，不改命令表、不写文件。
Write-Phase 'Validate 4/9 - 命令面解析一致性断言'
$cmdLine = @(Get-Content $wdcScriptPath | Where-Object { $_ -match '^\$wdcCommands\s*=' })
$profileRx = [regex]::Match((Get-Content $wdcScriptPath -Raw), '(?m)^\s*\$wdcCommands\s*=\s*(.+?)\s*$')
$profileCmds = @([regex]::Matches($profileRx.Groups[1].Value, "'([^']+)'") | ForEach-Object { $_.Groups[1].Value })
# bashrc 姿势：sed 只认行首 `$wdcCommands = `，随后 tr -d "'" 与 tr ',' ' ' 后按空白切分
$bashrcCmds = @(($cmdLine -replace '^\$wdcCommands\s*=\s*', '') -replace "'", '' -split '[, ]+' | Where-Object { $_ })
$cmdParsersOk = ($cmdLine.Count -eq 1) -and ($cmdLine[0] -match '^\$wdcCommands = ') -and
    ($profileCmds -join ' ') -eq ($implCmds -join ' ') -and ($bashrcCmds -join ' ') -eq ($implCmds -join ' ')
if ($cmdParsersOk) {
    Write-Step '命令面解析一致性（3 处解析姿势）' 'OK' "$($implCmds.Count) 个命令词表一致"
} else {
    Write-Step '命令面解析一致性（3 处解析姿势）' 'FAIL' "实现「$($implCmds -join ' ')」/ profile「$($profileCmds -join ' ')」/ bashrc「$($bashrcCmds -join ' ')」——改命令表须同批核对三处解析姿势"
    $failCount++
}

# --- 5. 仓内路径引用断言（legacy-debt/工单06）---
# 扫描实现拆到 scripts/lib/repo-ref-guard.ps1（onboarding-simplification/工单05）；此处只读结果并计入 failCount。
Write-Phase 'Validate 5/9 - 仓内路径引用断言'
. (Join-Path $PSScriptRoot 'scripts/lib/repo-ref-guard.ps1')

$pathRef = Get-WdcDanglingRepoPathRef -RepoRoot $PSScriptRoot
if ($pathRef.Findings.Count -eq 0) {
    Write-Step '仓内路径引用（字面路径存在性）' 'OK' "$($pathRef.Scanned) 个文件的字面仓内路径全部存在"
} else {
    foreach ($r in $pathRef.Findings) {
        $rel = $r.File.Substring($PSScriptRoot.Length).TrimStart('\', '/')
        Write-Step '仓内路径引用' 'FAIL' "$rel`:$($r.Line) → $($r.Ref)（不存在——机制退役时漏清的引用？）"
    }
    $failCount++
}

# --- 6. 状态面登记一致性断言（onboarding-simplification/工单05）---
# lib/state-registry.ps1 是「哪些名字属状态目录已知物」的声明面，docs/machine-state.md 是说明面。
# 双向核对，防「新增状态文件忘同步清单/文档」（漏登 cli.json 曾被 run 44925436956 防回归腿抓住）。
Write-Phase 'Validate 6/9 - 状态面登记一致性断言'
. (Join-Path $PSScriptRoot 'scripts/lib/state-registry.ps1')
$stateNames = @(Get-WdcKnownStateNames)
$stateDoc = Get-Content (Join-Path $PSScriptRoot 'docs\machine-state.md') -Raw
# 只取「状态文件」节的表格：第一列恰为代码跨度的行 = 状态目录已知物登记行（其余行带说明文字或路径形态）
$stateSection = [regex]::Match($stateDoc, '(?s)## 状态文件(.*?)## 进程/任务/日志面').Groups[1].Value
$docNames = @([regex]::Matches($stateSection, '(?m)^\|\s*`([^`]+)`\s*\|') | ForEach-Object { $_.Groups[1].Value })
$missingInDoc = @($stateNames | Where-Object { $docNames -notcontains $_ })
$missingInRegistry = @($docNames | Where-Object { $stateNames -notcontains $_ })
if ($missingInDoc.Count -eq 0 -and $missingInRegistry.Count -eq 0) {
    Write-Step '状态面登记（清单 ↔ 文档）' 'OK' "$($stateNames.Count) 项已知物双向一致"
} else {
    Write-Step '状态面登记（清单 ↔ 文档）' 'FAIL' "文档未登记：$($missingInDoc -join ', ')；清单未登记：$($missingInRegistry -join ', ')——新状态文件须同批改 lib/state-registry.ps1、docs/machine-state.md 与 docs/state-of-the-union.md"
    $failCount++
}

# --- 7. PowerShell 单测（.wslconfig 备份语义 / Stage 3 失败单元解析）---
# Install-WslConfig 曾在每次重渲染时无条件覆盖 .bak（首次渲染前的原文件备份被 WDC 自己的旧渲染物顶掉）；
# fresh-machine 冒烟只走「首渲染 + 幂等跳过」，覆盖不到「已有落点再重渲染」。单测在 %TEMP% 沙箱里起子 pwsh 跑，
# 不碰真实落点；退出码 2 = 沙箱护栏未过，同样计红（宁可红也不让它在真实 HOME 下动手）
Write-Phase 'Validate 7/9 - PowerShell 单测'
$wslcfgTest = Join-Path $PSScriptRoot 'scripts\lib\test-wslconfig-backup.ps1'
$wslcfgOut = @(& pwsh -NoProfile -File $wslcfgTest *>&1 | ForEach-Object { "$_" })
$wslcfgCode = $LASTEXITCODE
$wslcfgSummary = $wslcfgOut | Where-Object { $_ -match '单测：' } | Select-Object -First 1
if ($wslcfgCode -eq 0) {
    Write-Step '.wslconfig 备份语义单测' 'OK' "$wslcfgSummary"
} else {
    Write-Step '.wslconfig 备份语义单测' 'FAIL' (($wslcfgOut | Select-Object -Last 8) -join ' | ')
    $failCount++
}

# Stage 3 失败单元解析单测（dev-env/工单46）：winget configure 输出按结构解析失败单元——定向提示不再全文 grep
# 单元名（单元头在 apply 前整份回显，域内任何失败都会误触发）。样本内嵌真机日志形态，不跑 winget、不触网；
# -ConfigFile 传真实 cli-tools.winget——单元名 → 包 id 的映射用真声明文件验
$s3Test = Join-Path $PSScriptRoot 'scripts\lib\test-stage3-failed-units.ps1'
$s3Out = @(& pwsh -NoProfile -File $s3Test -ConfigFile (Join-Path $PSScriptRoot 'configs\cli-tools.winget') *>&1 | ForEach-Object { "$_" })
$s3Code = $LASTEXITCODE
$s3Summary = $s3Out | Where-Object { $_ -match '单测：' } | Select-Object -First 1
if ($s3Code -eq 0) {
    Write-Step 'Stage 3 失败单元解析单测' 'OK' "$s3Summary"
} else {
    Write-Step 'Stage 3 失败单元解析单测' 'FAIL' (($s3Out | Select-Object -Last 8) -join ' | ')
    $failCount++
}

# --- 8. 现行事实入口一致性断言（onboarding-simplification/工单06 裁定批后续）---
# docs/state-of-the-union.md 是「现在是什么」的唯一入口；本断言核对其中的结构化数字与实现一致，
# 防这一页退化成又一份需要读修订标注才能判断的史档（wdc-archive-governance-trap 的机器关卡）。
Write-Phase 'Validate 8/9 - 现行事实入口一致性断言'
$sotu = Get-Content (Join-Path $PSScriptRoot 'docs\state-of-the-union.md') -Raw
$claims = @(
    @{ Name = 'winget 域'; Pattern = '(\d+) 个 winget 域'; Actual = @(Get-ChildItem (Join-Path $PSScriptRoot 'configs') -Filter '*.winget').Count },
    @{ Name = '阶段';     Pattern = '\| (\d+) 阶段 \|';   Actual = @(Select-String -Path (Join-Path $PSScriptRoot 'bootstrap-main.ps1') -Pattern "Invoke-Stage 'Stage").Count },
    @{ Name = '命令';     Pattern = '(\d+) 个子命令';     Actual = $implCmds.Count },
    @{ Name = 'ADR';      Pattern = '(\d+) 份 ADR';       Actual = @(Get-ChildItem (Join-Path $PSScriptRoot 'docs\adr') -Filter '*.md').Count }
)
$sotuDrift = @()
foreach ($c in $claims) {
    $m = [regex]::Match($sotu, $c.Pattern)
    $declared = if ($m.Success) { $m.Groups[1].Value } else { '未声明' }
    if (-not $m.Success -or [int]$m.Groups[1].Value -ne $c.Actual) {
        $sotuDrift += "$($c.Name)：文档「$declared」≠ 实现 $($c.Actual)"
    }
}
# ADR 现行摘要头齐备（onboarding-simplification/工单01 产物，防回退）
$adrHeaders = @(Get-ChildItem (Join-Path $PSScriptRoot 'docs\adr') -Filter '*.md' |
    Where-Object { (Get-Content $_.FullName -Raw) -match '现行摘要' }).Count
if ($adrHeaders -ne $claims[3].Actual) { $sotuDrift += "ADR 现行摘要头：$adrHeaders ≠ $($claims[3].Actual)" }
if ($sotuDrift.Count -eq 0) {
    Write-Step '现行事实入口一致性' 'OK' "$(($claims[0].Actual)) 域 / $(($claims[1].Actual)) 阶段 / $(($claims[2].Actual)) 命令 / $(($claims[3].Actual)) 份 ADR（含状态头）与实现一致"
} else {
    Write-Step '现行事实入口一致性' 'FAIL' (($sotuDrift -join '；') + '——改实现须同批改 docs/state-of-the-union.md')
    $failCount++
}

# --- 9. bash 脚本静态检查（WSL shellcheck，dev-env/工单34）---
# bash -n 只保语法，shellcheck 才抓语义坑（dev-env/工单32 实录：rev-list 输出 TAB 分隔被按空格切分，bash -n 全绿放行）。
# 关卡设在 WSL 侧（shellcheck 由 LDC cli-tools.pkg 装进发行版）：无 WSL/Ubuntu（CI runner）或
# shellcheck 未就位（LDC 接管前的旧机）→ SKIP 不拦；调用走 Invoke-WslBounded（坑①纪律）
Write-Phase 'Validate 9/9 - bash 脚本静态检查（WSL shellcheck）'
$bashFiles = @(Get-ChildItem (Join-Path $PSScriptRoot 'scripts\wsl') -Filter '*.sh' -ErrorAction SilentlyContinue)
if ((Get-WslDistros) -notcontains 'Ubuntu') {
    Write-Step 'WSL shellcheck' 'SKIP' 'Ubuntu 未就位（发行版内 bash 脚本的把关在 WSL 侧）'
} elseif ($bashFiles.Count -eq 0) {
    Write-Step 'WSL shellcheck' 'SKIP' 'scripts/wsl/ 下无 .sh 文件'
} else {
    $repoWsl = ConvertTo-WslPath $PSScriptRoot
    # 直通姿势：`wsl -e shellcheck <files...>` 逐文件独立 argv——不走 bash -c 串（pwsh 拼命令行
    # 时空格参数引号不保，实测 bash 只拿到 shellcheck 一个词，报 No files specified）
    $r = Invoke-WslBounded -ArgumentList (@('-d', 'Ubuntu', '-e', 'shellcheck') + @($bashFiles | ForEach-Object { "$repoWsl/scripts/wsl/$($_.Name)" })) -TimeoutSeconds 120
    $code = if ($null -ne $r) { $r.Exit } else { $null }
    $outText = if ($null -ne $r) { @($r.Lines) -join ' ' } else { '' }
    if ($code -eq 0) {
        Write-Step 'WSL shellcheck' 'OK' "$($bashFiles.Count) 个脚本"
    } elseif ($code -eq 127 -or $outText -match 'execvpe\(shellcheck\)|shellcheck.*No such file') {
        # SKIP 面=「shellcheck 不可执行」而非「脚本报错」：127=发行版内未装（LDC cli-tools.pkg 接管后自动就位）；
        # execvpe 形态=WSL 列得出发行版但执行不了（run 40356743323 实录：CI runner 启用 WSL 后的中继半态，退出码非 127）
        Write-Step 'WSL shellcheck' 'SKIP' 'shellcheck 未装/不可执行（发行版内 bash 脚本的把关在 WSL 侧）'
    } elseif ($null -eq $code) {
        Write-Step 'WSL shellcheck' 'SKIP' 'wsl.exe 超时/不可用'
    } else {
        $detail = (@($r.Lines) | Select-Object -First 8) -join ' | '
        Write-Step 'WSL shellcheck' 'FAIL' $detail
        $failCount++
    }

    # wsl.conf 保护合并单测（v1 收官批 2026-11-22）：wslconf-lib.sh 四语义+守护面八用例，
    # 与 shellcheck 同守卫（Ubuntu 就位才跑；本地 WSL 与 CI 容器同构）
    $tr = Invoke-WslBounded -ArgumentList @('-d', 'Ubuntu', '-e', 'bash', "$repoWsl/scripts/wsl/test-wslconf-merge.sh") -TimeoutSeconds 60
    $tCode = if ($null -ne $tr) { $tr.Exit } else { $null }
    $tSummary = @($tr.Lines) | Where-Object { $_ -match '单测：' } | Select-Object -First 1
    if ($tCode -eq 0) {
        Write-Step 'wsl.conf 合并单测' 'OK' "$tSummary"
    } elseif ($null -eq $tCode) {
        Write-Step 'wsl.conf 合并单测' 'SKIP' 'wsl.exe 超时/不可用'
    } else {
        Write-Step 'wsl.conf 合并单测' 'FAIL' "$(($tr.Lines | Select-Object -First 6) -join ' | ')"
        $failCount++
    }

    # apt 列表刷新失败显形单测（wsl-tuning/工单05）：apt_update 失败→非静默复跑 + 分类提示——PATH 桩替身 apt-get，
    # 不触网；与 shellcheck 同守卫
    $ar = Invoke-WslBounded -ArgumentList @('-d', 'Ubuntu', '-e', 'bash', "$repoWsl/scripts/wsl/test-apt-update.sh") -TimeoutSeconds 60
    $aCode = if ($null -ne $ar) { $ar.Exit } else { $null }
    $aSummary = @($ar.Lines) | Where-Object { $_ -match '单测：' } | Select-Object -First 1
    if ($aCode -eq 0) {
        Write-Step 'apt 刷新失败显形单测' 'OK' "$aSummary"
    } elseif ($null -eq $aCode) {
        Write-Step 'apt 刷新失败显形单测' 'SKIP' 'wsl.exe 超时/不可用'
    } else {
        Write-Step 'apt 刷新失败显形单测' 'FAIL' "$((@($ar.Lines) | Select-Object -First 6) -join ' | ')"
        $failCount++
    }
}

Write-Phase 'Validate 汇总'
if ($failCount -eq 0) { Write-Step '无副作用校验' 'OK' '全部通过'; exit 0 }
else { Write-Step '无副作用校验' 'FAIL' "$failCount 项未通过"; exit 1 }

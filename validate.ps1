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
Write-Phase 'Validate 1/3 - winget 配置校验'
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
Write-Phase 'Validate 2/3 - 脚本静态检查'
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

# --- 2.5 CLI parity 契约断言（cli-ux 工单07）：实现命令表 == docs/cli-parity.md 契约注释行 ---
# 双仓同源契约（主作者位 LDC）由 dev-standard-guard 周检文件一致性；本断言把「改实现忘改契约」提前到提交时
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

# --- 2.6 仓内路径引用断言（legacy-debt 工单06）---
# 机制退役漏清三起同根——6578fef 留下 configs/vp-version 规则、2f7c51f 基线路径没跟上迁址、bef1b63 断言读已删清单：
# 退役靠人脑做引用清扫、没有机器关卡。本断言把「字面路径指向不存在的仓内文件」提前到提交时。
# 口径从严防误报（pre-commit 是硬关，噪声即负担）：
#   - .ps1 经解析器只取字符串字面量——here-string 的帮助文案与含变量的可展开串不进断言面
#   - 仅认首段为仓内顶级入口（按相对仓库根解）、或以 ../ 起头（按相对脚本目录解）的字面量
#   - .sh / .yml / .winget / .gitattributes / dotfiles 文本模板取非注释行里的路径记号
#   - .md 不进断言面：ADR 与协作文档按设计保留史档性引用；*.log 运行期产物同理
function Get-WdcDanglingRepoPathRef {
    param([Parameter(Mandatory)][string]$RepoRoot)
    $top = @('configs', 'scripts', 'dotfiles', 'docs', '.github', '.githooks', 'bootstrap.ps1', 'bootstrap-main.ps1', 'validate.ps1')
    $topAlt = ($top | ForEach-Object { [regex]::Escape($_) }) -join '|'
    # 路径记号：顶级入口起头、前面不紧挨路径字符（排除 $repo/scripts/… 这类拼接前缀——真路径由运行时决定）
    $tokenRx = [regex]::new("(?<![A-Za-z0-9_\-./])((?:$topAlt)(?:/[A-Za-z0-9_.\-]+)*/?)")
    $findings = [System.Collections.Generic.List[object]]::new()
    $scanned = 0

    # 运行期产物不是仓内文件面：*.log 被 .gitignore 盲吞（坑18），脚本里的日志路径字面量天然不存在于仓库
    function Test-RuntimeArtifact([string]$Path) { return $Path.EndsWith('.log', [System.StringComparison]::OrdinalIgnoreCase) }

    # 字面量是否指向存在的仓内路径；不是路径形态则 $true（不构成发现）
    function Test-RepoPathLiteral([string]$Text, [string]$ScriptDir) {
        $n = $Text.Trim() -replace '\\', '/'
        if (-not $n -or $n -match '[\s$*?{}<>|:()\[\]^+"'',;=@!%~`]') { return $true }
        if (Test-RuntimeArtifact $n) { return $true }
        $relative = $n.StartsWith('../') -or $n -eq '..'
        $first = ($n.TrimEnd('/') -split '/')[0]
        if (-not $relative -and $top -notcontains $first) { return $true }
        $base = if ($relative) { $ScriptDir } else { $RepoRoot }
        if (-not $base) { return $true }
        $full = [System.IO.Path]::GetFullPath((Join-Path $base $n.TrimEnd('/')))
        $under = $full -eq $RepoRoot -or $full.StartsWith($RepoRoot.TrimEnd('\') + '\', [System.StringComparison]::OrdinalIgnoreCase)
        if (-not $under) { return $true }   # 解到仓库之外——机器本地路径，非本断言的事
        return (Test-Path -LiteralPath $full)
    }

    $psFiles = @(Get-ChildItem (Join-Path $RepoRoot 'scripts') -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue)
    foreach ($rootScript in 'bootstrap.ps1', 'bootstrap-main.ps1', 'validate.ps1') {
        $p = Join-Path $RepoRoot $rootScript
        if (Test-Path -LiteralPath $p) { $psFiles += Get-Item -LiteralPath $p }
    }
    foreach ($f in $psFiles) {
        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
        $scanned++
        $literals = $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.StringConstantExpressionAst] -and $n.StringConstantType -in 'SingleQuoted', 'DoubleQuoted' }, $true)
        foreach ($s in $literals) {
            if (-not (Test-RepoPathLiteral -Text $s.Value -ScriptDir $f.DirectoryName)) {
                $findings.Add([pscustomobject]@{ File = $f.FullName; Ref = ($s.Value -replace '\\', '/'); Line = $s.Extent.StartLineNumber })
            }
        }
    }

    $textFiles = @()
    foreach ($dir in (Join-Path $RepoRoot 'scripts\wsl'), (Join-Path $RepoRoot '.github\workflows')) {
        $textFiles += @(Get-ChildItem $dir -Include '*.sh', '*.yml' -Recurse -ErrorAction SilentlyContinue)
    }
    $textFiles += @(Get-ChildItem (Join-Path $RepoRoot 'configs') -Filter '*.winget' -ErrorAction SilentlyContinue)
    $textFiles += @(Get-ChildItem (Join-Path $RepoRoot 'dotfiles') -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -notin '.ico', '.gif' })
    if (Test-Path -LiteralPath (Join-Path $RepoRoot '.gitattributes')) { $textFiles += Get-Item -LiteralPath (Join-Path $RepoRoot '.gitattributes') }
    foreach ($f in $textFiles) {
        $scanned++
        $ln = 0
        foreach ($line in (Get-Content -LiteralPath $f.FullName)) {
            $ln++
            if ($line -match '^\s*#') { continue }            # 整行注释
            $code = ($line -replace '\s#.*$', '') -replace '\\', '/'   # 行尾注释之后才是代码
            foreach ($m in $tokenRx.Matches($code)) {
                $n = $m.Groups[1].Value.TrimEnd('/')
                if (($n -split '/') -contains '' -or (Test-RuntimeArtifact $n)) { continue }
                if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot $n))) {
                    $findings.Add([pscustomobject]@{ File = $f.FullName; Ref = $n; Line = $ln })
                }
            }
        }
    }
    return [pscustomobject]@{ Findings = $findings.ToArray(); Scanned = $scanned }
}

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

# --- 2.7 .wslconfig 备份语义单测（wsl-tuning 工单04）---
# Install-WslConfig 曾在每次重渲染时无条件覆盖 .bak（首次渲染前的原文件备份被 WDC 自己的旧渲染物顶掉）；
# fresh-machine 冒烟只走「首渲染 + 幂等跳过」，覆盖不到「已有落点再重渲染」。单测在 %TEMP% 沙箱里起子 pwsh 跑，
# 不碰真实落点；退出码 2 = 沙箱护栏未过，同样计红（宁可红也不让它在真实 HOME 下动手）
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

# --- 3. bash 脚本静态检查（WSL shellcheck，dev-env/工单34）---
# bash -n 只保语法，shellcheck 才抓语义坑（dev-env/工单32 实录：rev-list 输出 TAB 分隔被按空格切分，bash -n 全绿放行）。
# 关卡设在 WSL 侧（shellcheck 由 LDC cli-tools.pkg 装进发行版）：无 WSL/Ubuntu（CI runner）或
# shellcheck 未就位（LDC 接管前的旧机）→ SKIP 不拦；调用走 Invoke-WslBounded（坑①纪律）
Write-Phase 'Validate 3/3 - bash 脚本静态检查（WSL shellcheck）'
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
}

Write-Phase 'Validate 汇总'
if ($failCount -eq 0) { Write-Step '无副作用校验' 'OK' '全部通过'; exit 0 }
else { Write-Step '无副作用校验' 'FAIL' "$failCount 项未通过"; exit 1 }

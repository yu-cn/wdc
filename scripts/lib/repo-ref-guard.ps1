# repo-ref-guard.ps1 — 仓内路径引用断言的扫描实现（onboarding-simplification/工单05 自 validate.ps1 拆出）
# 纯函数库：只被 validate.ps1 dot-source，不由 bootstrap/CLI 直接调用；只读、不写机器状态。
# 防「机制退役漏清引用」：legacy-debt/工单06 的三起同根案例（configs/vp-version 规则 / 迁址后基线路径 / 已删清单断言）
# 表明退役靠人脑做引用清扫会漏，故把「字面路径指向不存在的仓内文件」提前到提交时拦。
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

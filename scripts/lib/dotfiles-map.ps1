# dotfiles-map.ps1 — dotfiles 落点映射与状态判定的单一事实源（install / verify / triage / status / inventory / exit 共读）
# 「仓库模板 → 机器落点」只在此声明一次：新增 dotfile 改这里，安装面与验收断言面自动同步（防清单漂移——
# 曾有 install 7 项 / verify 6 项的实际分叉，keybindings 漏验即其产物）。
# 纯数据与纯函数，不依赖 common.ps1，可被任何脚本单独 dot-source（shell 启动路径不再读本面——legacy-debt 工单07 撤漂移横幅）。

function Get-WtLocalStateDir {
    # Windows Terminal 机器本地状态目录（settings.json 所在；包 SID 路径唯一来源）
    Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState'
}

function Get-DotfilesMap {
    # 每项：Name（展示名）/ Source（仓库内相对 dotfiles/ 的路径）/ Target（机器侧绝对落点）
    # WT 的 WSL profile 不在此列——它是模板里的静态声明（ADR-0006），随 settings.json 渲染一起落地，无机器侧动作
    # VSCode settings/keybindings 不在此列（v1-program 工单03，2026-11-21 主人定夺全让位）：扩展/设置/键位
    # 属账号态（跟人走），归 VSCode 原生设置同步；WDC 只装本体——仓库管机器环境态，账号态归账号自己的机制
    $docs = [Environment]::GetFolderPath('MyDocuments')
    @(
        @{ Name = 'gitconfig';          Source = 'windows/gitconfig';               Target = (Join-Path $HOME '.gitconfig') }
        @{ Name = 'bashrc';             Source = 'windows/bashrc';                  Target = (Join-Path $HOME '.bashrc') }
        @{ Name = 'pwsh profile';       Source = 'windows/pwsh-profile.ps1';        Target = (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1') }
        @{ Name = 'WT settings';        Source = 'windows/terminal-settings.json';  Target = (Join-Path (Get-WtLocalStateDir) 'settings.json') }
        @{ Name = 'starship';           Source = 'shared/starship.toml';            Target = (Join-Path $HOME '.config\starship.toml') }
    )
}

function Get-WdcCliChoiceFile {
    # wdc CLI 注入选择状态（v1-program 工单07）：{ "install": <bool> }——机器本地，不入仓库（ADR-0004）。
    # 缺失/损坏一律按 true（默认装）——状态是「用户说过不要」的记忆，不是安装许可
    Join-Path $env:LOCALAPPDATA 'wdc\cli.json'
}

function Test-WdcCliChosen {
    # 纯函数：不依赖 common.ps1
    $f = Get-WdcCliChoiceFile
    if (-not (Test-Path -LiteralPath $f)) { return $true }
    try { return ((Get-Content -LiteralPath $f -Raw | ConvertFrom-Json).install -ne $false) } catch { return $true }
}

function Get-DotfileRenderContent {
    # 渲染内容单一来源（v1-program/工单07）：模板原文重建（LF+尾换行，与仓库模板字节形态一致）；模板含
    # wdc-cli 标记段且用户选择不装 CLI 时剥除标记段（含边界行）。各方共读同一变换，落点判定不破坏
    param([Parameter(Mandatory)][string]$Source)
    $lines = @(Get-Content -LiteralPath $Source)
    $marked = @($lines | Where-Object { $_ -match 'wdc-cli:(begin|end)' }).Count -gt 0
    if ($marked -and -not (Test-WdcCliChosen)) {
        $out = @(); $skip = $false
        foreach ($l in $lines) {
            if ($l -match '^# --- wdc-cli:begin ---') { $skip = $true; continue }
            if ($l -match '^# --- wdc-cli:end ---') { $skip = $false; continue }
            if (-not $skip) { $out += $l }
        }
        return ((@($out) -join "`n") + "`n")
    }
    return (($lines -join "`n") + "`n")
}

function Get-DotfileSourceHash {
    # 模板的有效渲染指纹（v1-program/工单07）：标记模板按渲染内容哈希（UTF-8 无 BOM 字节），其余按文件原字节
    param([Parameter(Mandatory)][string]$Source)
    $first = @(Get-Content -LiteralPath $Source -TotalCount 400 | Where-Object { $_ -match 'wdc-cli:' }).Count
    if ($first -eq 0) { return (Get-FileHash -LiteralPath $Source).Hash }
    $bytes = [System.Text.Encoding]::UTF8.GetBytes((Get-DotfileRenderContent -Source $Source))
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '') } finally { $sha.Dispose() }
}

function Test-DotfileMarked {
    # 模板是否带 wdc-cli 标记段（v1-program 工单07）：渲染写路径与吸收安全判定共用的判据
    param([Parameter(Mandatory)][string]$Source)
    @(Get-Content -LiteralPath $Source | Where-Object { $_ -match 'wdc-cli:' }).Count -gt 0
}

function Write-DotfileRender {
    # 把模板按渲染内容落到落点——安装器（install-dotfiles）与 triage 还原共用的唯一写路径（legacy-debt 工单01：
    # 标记渲染落地时 triage 漏改，裸拷模板把用户拒绝的 wdc-cli 段装回、落点状态翻 drift）。标记模板写渲染内容
    #（含 CLI 选择剥段；UTF-8 无 BOM），其余照字节拷贝保真——重建文本会补尾换行，与按文件字节判定的模板 hash 不等即假漂移。
    # 只写落点不记账：渲染账本由调用方按写后 hash 更新（Set-RenderedState）。文件 IO 之外无依赖，仍不依赖 common.ps1。
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Target
    )
    if (Test-DotfileMarked -Source $Source) {
        [System.IO.File]::WriteAllText($Target, (Get-DotfileRenderContent -Source $Source))
    } else {
        Copy-Item -LiteralPath $Source -Destination $Target -Force
    }
}

function Test-DotfileAbsorbSafe {
    # 吸收（落点回写模板）是否安全：「不装 CLI」下的标记模板落点是剥段渲染物——整文件回写会让模板永久丢失
    # wdc-cli 标记段，此后「装 CLI」的选择再无段可渲染
    param([Parameter(Mandatory)][string]$Source)
    (-not (Test-DotfileMarked -Source $Source)) -or (Test-WdcCliChosen)
}

function Test-JsonSemanticEqual {
    # JSON 语义等价递归比对（Test-DotfileInSync 的 JSON 层专用）：对象键序不计、数组序保持语义（数组有序是
    # JSON 语义，不可比掉）、标量严格——字符串大小写敏感（Ordinal）、类型不混（"1" ≠ 1、true ≠ 1）、
    # 数值语义等（1 -eq 1.0）。入参须为 ConvertFrom-Json -AsHashtable 产物（pwsh 7+）；解析异常由调用方
    # 兜底回字节判定，本函数不碰文件 IO。纯函数：不依赖 common.ps1。
    param([AllowNull()]$A, [AllowNull()]$B)
    if ($null -eq $A -or $null -eq $B) { return ($null -eq $A -and $null -eq $B) }
    if ($A -is [System.Collections.IDictionary] -or $B -is [System.Collections.IDictionary]) {
        if ($A -isnot [System.Collections.IDictionary] -or $B -isnot [System.Collections.IDictionary]) { return $false }
        if ($A.Count -ne $B.Count) { return $false }
        foreach ($k in $A.Keys) {
            if (-not $B.ContainsKey($k)) { return $false }
            if (-not (Test-JsonSemanticEqual $A[$k] $B[$k])) { return $false }
        }
        return $true
    }
    if ($A -is [System.Collections.IList] -or $B -is [System.Collections.IList]) {
        if ($A -isnot [System.Collections.IList] -or $B -isnot [System.Collections.IList]) { return $false }
        if ($A.Count -ne $B.Count) { return $false }
        for ($i = 0; $i -lt $A.Count; $i++) {
            if (-not (Test-JsonSemanticEqual $A[$i] $B[$i])) { return $false }
        }
        return $true
    }
    if ($A -is [string] -or $B -is [string]) {
        if ($A -isnot [string] -or $B -isnot [string]) { return $false }
        return [string]::Equals($A, $B, [System.StringComparison]::Ordinal)
    }
    if ($A -is [bool] -or $B -is [bool]) {
        if ($A -isnot [bool] -or $B -isnot [bool]) { return $false }
        return ($A -eq $B)
    }
    return ($A -eq $B)
}

function Test-DotfileInSync {
    # 落点状态三态（ADR-0015 渲染拷贝模型的单一判定，install/verify/triage/status/inventory/exit 共读）：
    #   ok     = 实体文件且内容与模板一致（Get-FileHash 比对；JSON 族字节不符时降一层语义等价——见下）
    #   absent = 落点不存在（未安装——重跑 bootstrap 渲染即收敛）
    #   drift  = 内容不符；落点是符号链接/其它链接（旧安装形态或外来链接——迁移信号，残形可再造不备份）
    # JSON 语义层（json-semantic-sync 工单01）：字节不符且模板为 *.json 时，双方 ConvertFrom-Json 后按
    # 语义等价比对——VSCode 设置 UI 触碰任意一项即把该键重排到文件尾（2026-11-14 LETH 实录），键序差异
    # 内容零差异判 drift 属假阳性打地鼠面（吸收固化无语义键序、还原下回复发）。解析失败（非 JSON、极端
    # 形态、pwsh 5.1 无 -AsHashtable）一律兜底回字节判定 drift——宁严勿松，不可假绿。
    # 纯函数：不依赖 common.ps1；缺失文件走分支兜住（Get-FileHash 对缺失路径抛错，断言面不可炸异常栈）
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Target
    )
    if (-not (Test-Path -LiteralPath $Source)) { return 'drift' }
    $item = Get-Item -LiteralPath $Target -Force -ErrorAction SilentlyContinue
    if (-not $item) { return 'absent' }
    if ($item.LinkType -or $item.PSIsContainer) { return 'drift' }
    if ((Get-FileHash -LiteralPath $Target).Hash -eq (Get-DotfileSourceHash -Source $Source)) { return 'ok' }
    if ($Source -like '*.json') {
        try {
            $tpl = Get-Content -LiteralPath $Source -Raw | ConvertFrom-Json -AsHashtable
            $point = Get-Content -LiteralPath $Target -Raw | ConvertFrom-Json -AsHashtable
            if (Test-JsonSemanticEqual $tpl $point) { return 'ok' }
        } catch { }
    }
    return 'drift'
}

function Get-WdcRenderStateFile {
    # 渲染账本（对齐 LDC ADR-0015 补注：漂移方向判定）——格式与 sha256sum 兼容「<hash>␣␣<落点绝对路径>」，
    # 记录上次渲染时各落点的内容指纹。账本可丢：缺失/损坏时方向判定退化为 unknown（等同 ADR-0015
    # 首版行为），下次渲染自愈重建。机器本地状态，不入仓库（ADR-0004 模式）。
    Join-Path $env:LOCALAPPDATA 'wdc\rendered.sha256'
}

function Get-RenderedState {
    # 上次渲染时的落点内容 hash；无记录返回 $null
    param([Parameter(Mandatory)][string]$Target)
    $f = Get-WdcRenderStateFile
    if (-not (Test-Path -LiteralPath $f)) { return $null }
    # 路径自第 67 字符起（64 位 hash + 2 空格）——精确匹配避免前缀串扰
    foreach ($l in (Get-Content -LiteralPath $f)) {
        if ($l.Length -gt 66 -and $l.Substring(66) -eq $Target) { return $l.Substring(0, 64) }
    }
    return $null
}

function Set-RenderedState {
    # 单行更新（有则覆写无则追加；tmp+mv 原子落盘）
    param(
        [Parameter(Mandatory)][string]$Target,
        [Parameter(Mandatory)][string]$Hash
    )
    $f = Get-WdcRenderStateFile
    $dir = Split-Path $f -Parent
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $tmp = "$f.tmp"
    $keep = @()
    if (Test-Path -LiteralPath $f) {
        $keep = @(Get-Content -LiteralPath $f | Where-Object { $_.Length -le 66 -or $_.Substring(66) -ne $Target })
    }
    $keep += ('{0}  {1}' -f $Hash, $Target)
    Set-Content -LiteralPath $tmp -Value $keep -Encoding utf8
    Move-Item -LiteralPath $tmp -Destination $f -Force
}

function Get-DriftDirection {
    # 漂移方向（对齐 LDC ADR-0015 补注）——仅在 drift 状态下调用（落点须存在，Get-FileHash 不容缺失）：
    #   template-update 模板更新（落点自上次渲染未动——纯模板更新，重渲染无机器侧内容可失）
    #   machine         机器侧改动（模板自上次渲染未动）
    #   both            双向漂移（吸收会盖掉模板更新——需人工判读 diff 再定）
    #   unknown         无账本记录（账本丢失 / 首版升级机器）
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Target
    )
    $rec = Get-RenderedState -Target $Target
    if (-not $rec) { return 'unknown' }
    if ((Get-FileHash -LiteralPath $Target).Hash -eq $rec) { return 'template-update' }
    if ((Get-DotfileSourceHash -Source $Source) -eq $rec) { return 'machine' }
    return 'both'
}

# wslconfig.ps1 — .wslconfig 声明与渲染的单一来源（ADR-0008；install-wsl / install-dotfiles / verify / inventory 四方共读）
# .wslconfig 是 WSL 平台配置的 Windows 侧半边（VM 形态：核/内存配额、网络模式、内存回收）。
# 含机器派生值（processors/memory），不入 dotfiles-map 静态纯拷贝模型——走安装期公式渲染
# （ADR-0004 模式，~/.wdc 指针同款先例）。发行版侧半边 /etc/wsl.conf 由 setup-ubuntu.sh root
# 阶段保护合并（同 ADR-0008）。依赖 common.ps1 的 Write-Step（调用方均已 dot-source）。
# 渲染账本与 dotfiles 同一本（dotfiles-map.ps1 的 Get/Set-RenderedState）：Install-WslConfig 据此区分
# 「纯模板更新」与「机器侧改动」，备份语义与 install-dotfiles.ps1 对齐——此处自行 dot-source，不要求调用方先引。
. (Join-Path $PSScriptRoot 'dotfiles-map.ps1')

function Get-WslConfigPaths {
    # 模板与落点：模板相对仓库根 dotfiles\windows\wslconfig；落点 %USERPROFILE%\.wslconfig（wslservice 读取位）
    param([Parameter(Mandatory)][string]$RepoRoot)
    [pscustomobject]@{
        Template = Join-Path $RepoRoot 'dotfiles\windows\wslconfig'
        Target   = Join-Path $HOME '.wslconfig'
    }
}

function Get-WslConfigFacts {
    # 渲染公式（ADR-0008，锚定主人 2026-11-13 手调值：22 逻辑核/31GB 机 → 16 核/16GB）：
    #   processors = 逻辑核 − 6（给 Windows 留 6 核，避免 WSL 内编译时前台卡顿；下限 4）
    #   memory     = 物理半数向上取整，夹 4–16GB，且宿主至少保留 4GB（三重保护，v1 收官批 2026-11-22：
    #                旧式「夹 8–16」在 8GB 小机会算出 8GB=整机内存挤死宿主——环境适应性死角；
    #                8GB→4、12GB→6、16GB→8、31GB→16 主人锚定值不变，存量机零重渲染）
    $cs = Get-CimInstance Win32_ComputerSystem
    $cores = [int]$cs.NumberOfLogicalProcessors
    $physGb = [math]::Ceiling($cs.TotalPhysicalMemory / 1GB)
    $half = [math]::Ceiling($physGb / 2)
    $capped = [math]::Min(16, [math]::Max(4, $half))
    $hostSafe = [math]::Max(2, $physGb - 4)
    [pscustomobject]@{
        Processors = [math]::Max(4, $cores - 6)
        MemoryGb   = [math]::Min($capped, $hostSafe)
        Cores      = $cores
        PhysicalGb = $physGb
    }
}

function Get-WslConfigRendered {
    # 渲染产物（字符串）：模板占位符代入机器事实；行尾 CRLF——Windows 侧文件习惯，与本机既有手调件一致
    # （模板仓内 LF 由 .gitattributes 钉）；utf8 无 BOM 由落盘方保证
    param([Parameter(Mandatory)][string]$RepoRoot)
    $p = Get-WslConfigPaths -RepoRoot $RepoRoot
    $facts = Get-WslConfigFacts
    $lines = @(Get-Content -LiteralPath $p.Template) | ForEach-Object {
        $_.Replace('{{WDC_WSL_PROCESSORS}}', [string]$facts.Processors).Replace('{{WDC_WSL_MEMORY_GB}}', [string]$facts.MemoryGb)
    }
    ($lines -join "`r`n") + "`r`n"
}

function Install-WslConfig {
    # 渲染落位（幂等）：内容一致 OK 跳过；不一致——落点在位则按 dotfiles 同款备份语义（exit -WithWsl 的
    # 「还原 .bak 原文件」靠它成立）：.bak 本体 = 首次渲染前原文件，一经落位永不被重渲染覆盖；此后每次重渲染前
    # 的落点另存编号备份 .bak.1/.bak.2（轮转上限 2，超出删最老并报告）。落点仍等于上次渲染（渲染账本判定）的
    # 纯模板更新直接覆盖、不产备份；账本无记录（存量机 / 账本丢失）按机器侧改动从严备份。
    # （2026-12-05 修复：此前每次重渲染无条件覆盖 .bak——原文件备份被 WDC 自己的旧渲染物顶掉，仅一行注释的
    # 模板更新也会触发。）CHANGED 附 wsl --shutdown 生效提示（VM 形态改动自下次 VM 启动生效——正被占用的运行中
    # 发行版不受影响，shutdown 由主人择机）
    param([Parameter(Mandatory)][string]$RepoRoot)
    $p = Get-WslConfigPaths -RepoRoot $RepoRoot
    if (-not (Test-Path -LiteralPath $p.Template)) { Write-Step '.wslconfig' 'SKIP' "模板缺失：$($p.Template)"; return }
    $rendered = Get-WslConfigRendered -RepoRoot $RepoRoot
    $current = if (Test-Path -LiteralPath $p.Target) { Get-Content -LiteralPath $p.Target -Raw } else { $null }
    if ($null -ne $current -and $current -eq $rendered) {
        Write-Step '.wslconfig' 'OK' '已与声明渲染一致（幂等跳过）'
        # 账本自愈：SKIP 路径内容=渲染结果，指纹必对（账本丢失 / 存量机场景在此重建）
        Set-RenderedState -Target $p.Target -Hash (Get-FileHash -LiteralPath $p.Target).Hash
        return
    }
    if ($null -ne $current -and (Get-FileHash -LiteralPath $p.Target).Hash -ne (Get-RenderedState -Target $p.Target)) {
        $bak = "$($p.Target).bak"
        if (Test-Path -LiteralPath $bak) {
            $i = 1
            while (Test-Path -LiteralPath "$bak.$i") { $i++ }
            $bak = "$bak.$i"
        }
        Copy-Item -LiteralPath $p.Target -Destination $bak
        Write-Step '.wslconfig' 'INFO' "重渲染前的落点已备份 $(Split-Path $bak -Leaf)（手调值如需保留：改模板或公式吸收，ADR-0008）"
        # 备份轮转上限（与 install-dotfiles.ps1 同款）：编号系列至多 2 份，超出删 mtime 最老并报告；.bak 本体永不清
        $numbered = @(Get-ChildItem -Path "$($p.Target).bak.*" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime)
        if ($numbered.Count -gt 2) {
            $numbered | Select-Object -First ($numbered.Count - 2) | ForEach-Object {
                Remove-Item -LiteralPath $_.FullName
                Write-Step '.wslconfig' 'INFO' "备份轮转上限——已清最老编号备份 $($_.Name)"
            }
        }
    }
    # 未备份即重渲染 = 落点仍等于上次渲染的纯模板更新：无机器侧内容可失
    Set-Content -LiteralPath $p.Target -Value $rendered -NoNewline -Encoding utf8
    Set-RenderedState -Target $p.Target -Hash (Get-FileHash -LiteralPath $p.Target).Hash
    Write-Step '.wslconfig' 'CHANGED' '已渲染落位——VM 形态改动需 wsl --shutdown 后下次进入生效'
}

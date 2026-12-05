# bootstrap.ps1 - WDC 开发环境唯一入口（GLOSSARY: bootstrap）——Windows PowerShell 5.1 兼容引导层
# 裸 Windows 只有 5.1：本层负责定位 PowerShell 7（缺失则 winget 用户级自动安装，无需管理员），
# 随后原样带参转发给 bootstrap-main.ps1。已有 PS7 的机器行为不变。
# 用法（cmd / PowerShell / Git Bash 均可）：
#   powershell -ExecutionPolicy Bypass -File bootstrap.ps1   # 裸机推荐，缺 PS7 时自动装
#   pwsh bootstrap.ps1 / -ValidateOnly / -NoElevate          # 已有 PS7 时照旧
# 约束：本文件必须保持 5.1 可解析——禁用三元/??/&& 等 PS7 语法；含中文字符串，需 UTF-8 BOM
[CmdletBinding()]
param(
    [switch]$ValidateOnly,
    [switch]$NoElevate,
    [switch]$ElevatedPass,  # 内部参数：与 main 保持一致，原样转发
    [switch]$SkipValidate,  # 工单02：wdc sync 无更新场景（HEAD==origin/main，CI 已把关），转发给 main 降级 Stage 2
    [switch]$NoCli,         # 工单07：预设「不装 wdc CLI」（跳过首跑提问）
    [switch]$Cli            # 工单07：预设「装」（跳过提问；默认即装，此旗标只为免问）
)
$ErrorActionPreference = 'Stop'
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8
} catch { }
$mainScript = Join-Path $PSScriptRoot 'bootstrap-main.ps1'

function Get-PwshExe {
    $cmd = Get-Command pwsh -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidates = @()
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe') }
    if ($env:LOCALAPPDATA) {
        # MSIX 形态（7.7.0 起 MSI 停发，官方唯一渠道；亦含 msstore 来源安装）：WindowsApps 执行别名，路径版本无关
        $candidates += (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe')
        $candidates += (Join-Path $env:LOCALAPPDATA 'Microsoft\PowerShell\7\pwsh.exe')
    }
    foreach ($p in $candidates) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host '[bootstrap] 当前为 Windows PowerShell 5.1 —— 确认 PowerShell 7 运行时…'
    $pwshExe = Get-PwshExe
    if (-not $pwshExe) {
        if ($ValidateOnly) {
            Write-Host '[bootstrap] -ValidateOnly 是无副作用模式，不自动安装 PowerShell 7。先跑一次完整 bootstrap，或手动：winget install Microsoft.PowerShell' -ForegroundColor Yellow
            exit 1
        }
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            Write-Host '[bootstrap] 未找到 pwsh 与 winget（App Installer）——请先从微软商店安装「应用安装程序」后重试' -ForegroundColor Yellow
            exit 1
        }
        Write-Host '[bootstrap] 未检测到 PowerShell 7 —— winget 用户级安装（无需管理员，约 1-2 分钟）…'
        & winget install -e --id Microsoft.PowerShell --source winget --scope user --accept-package-agreements --accept-source-agreements --disable-interactivity
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[bootstrap] PowerShell 7 安装失败（winget 退出码 $LASTEXITCODE）——可手动安装后重试" -ForegroundColor Yellow
            exit 1
        }
        $pwshExe = Get-PwshExe
        if (-not $pwshExe) {
            Write-Host '[bootstrap] 安装完成但仍未定位到 pwsh.exe —— 请重开终端后再跑一次' -ForegroundColor Yellow
            exit 1
        }
    }
    # pwsh 在位但可能过期：升级 PS7 的 MSI 会强杀 pwsh 宿主（工单27）——本层是 5.1 宿主，升级安全；
    # MSIX 时代（7.7.0 起）同理只在 5.1 宿主升。upgrade 不钉来源：按已装包自身来源解析
    # （winget 源装的 MSIX / msstore 源装的商店版都能匹配）。-ValidateOnly 跳过（保持无副作用承诺）
    if (-not $ValidateOnly) {
        Write-Host '[bootstrap] 检查 PowerShell 7 更新（5.1 宿主内升级安全）…'
        & cmd /c 'winget upgrade -e --id Microsoft.PowerShell --accept-package-agreements --accept-source-agreements --disable-interactivity' | Out-Null
        # 0x8A15002B = APPINSTALLER_CLI_ERROR_UPDATE_NOT_APPLICABLE（无适用升级）——已是最新时的正常退出码，非错误
        $noUpgrade = -1978335189
        if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne $noUpgrade) {
            Write-Host "[bootstrap] PowerShell 7 升级未完成（winget 退出码 $LASTEXITCODE）——继续用现有版本" -ForegroundColor Yellow
        }
        $pwshExe = Get-PwshExe
        if (-not $pwshExe) {
            Write-Host '[bootstrap] 升级后仍未定位到 pwsh.exe —— 请重开终端后再跑一次' -ForegroundColor Yellow
            exit 1
        }
    }
    # winget 安装不会刷新本进程 PATH：注入后，main 及其提权/校验子进程都能解析到 pwsh
    $env:Path = (Split-Path $pwshExe) + ';' + $env:Path
    Write-Host "[bootstrap] PowerShell 7 就位（$pwshExe），切换运行时继续"
} else {
    # pwsh 宿主（wdc sync 常态）：绝不在本宿主内升级 PS7——MSI 会强杀整条链（工单27 runner 实证）；
    # 只做列表探测并提示（不安装），一次性升级走 5.1 入口
    if (-not $ValidateOnly) {
        # 探测必须带界等待：winget 下载走 GitHub Releases，网络形态不稳时会无限挂起、
        # 隐形卡死在 Stage 0 之前（2026-10-26 LETH 实录：黑屏 12 分钟）——60s 未完成按
        # 「无新版」处理；taskkill /T 树杀，防 cmd 死后 winget 孤儿占全局锁
        $probe = Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', 'winget upgrade -e --id Microsoft.PowerShell --source winget --accept-source-agreements --disable-interactivity > NUL 2>&1' -PassThru -WindowStyle Hidden
        if (-not $probe.WaitForExit(60000)) {
            taskkill /PID $probe.Id /T /F | Out-Null
        } elseif ($probe.ExitCode -eq 0) {
            Write-Host '[bootstrap] PowerShell 7 有新版：本入口跑在 pwsh 宿主内、不自动升级（防 MSI 杀宿主）。一次性升级：powershell -ExecutionPolicy Bypass -File bootstrap.ps1' -ForegroundColor Yellow
        }
    }
}

# 参数原样转发（switch 还原为字符串，-File 调用下由 main 重新绑定）
# --- wdc CLI 注入选择（v1-program 工单07）：首跑问一次记 cli.json，此后不再问 ---
# 旗标预设优先；非交互（CI/管道）默认装；ValidateOnly 不问不记（无副作用承诺）。
# 选择在入口层（提权子回合之前）落定——渲染层只读状态（单一事实源），提权链零透传
$cliJson = Join-Path $env:LOCALAPPDATA 'wdc\cli.json'
if (-not (Test-Path $cliJson) -and -not $ValidateOnly) {
    $installCli = $true
    if ($NoCli) { $installCli = $false }
    elseif (-not $Cli -and -not [Console]::IsInputRedirected) {
        $ans = Read-Host '是否把 wdc 命令装进 shell（更新/回归/退出的一键入口；不装也可直接跑仓库脚本）？(Y/n)'
        if ($ans -match '^\s*[nN]') { $installCli = $false }
    }
    $cliDir = Split-Path $cliJson -Parent
    if (-not (Test-Path $cliDir)) { New-Item -ItemType Directory -Path $cliDir -Force | Out-Null }
    @{ install = $installCli } | ConvertTo-Json -Compress | Set-Content -LiteralPath $cliJson -Encoding utf8
    Write-Host "[bootstrap] wdc CLI 注入选择：$(if ($installCli) { '装（默认）' } else { '不装——shell 配置零 WDC 痕迹（改选：删除 %LOCALAPPDATA%\wdc\cli.json 后重跑 bootstrap，或 wdc exit 后重装）' })"
}

$fwd = @()
if ($ValidateOnly) { $fwd += '-ValidateOnly' }
if ($NoElevate)    { $fwd += '-NoElevate' }
if ($ElevatedPass) { $fwd += '-ElevatedPass' }
if ($SkipValidate) { $fwd += '-SkipValidate' }
& pwsh -NoProfile -ExecutionPolicy Bypass -File $mainScript @fwd
exit $LASTEXITCODE

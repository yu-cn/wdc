#Requires -Version 7
# verify-machine.ps1 — 机器状态断言（dev-env/工单10 验收清单的可执行版）
# 只读验证本机是否与声明完全一致；任何一项 FAIL 即退出码 1。跑一遍约 2-4 分钟（含三域漂移检查）。
# 用法：pwsh scripts/verify-machine.ps1          （VM 验收 / 大改后 / 心里没底时）
#       pwsh scripts/verify-machine.ps1 -Quick   （跳过 winget 漂移检查，秒级）
[CmdletBinding()]
param([switch]$Quick)
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }
. (Join-Path $PSScriptRoot 'lib/common.ps1')
. (Join-Path $PSScriptRoot 'lib/dotfiles-map.ps1')
. (Join-Path $PSScriptRoot 'lib/wslconfig.ps1')

$repo = Split-Path $PSScriptRoot -Parent
$script:Fail = 0
function Assert {
    param([string]$Name, [scriptblock]$Body, [string]$FailHint = '')
    try {
        $ok = & $Body
        if ($ok) { Write-Step $Name 'OK' } else { Write-Step $Name 'FAIL' $FailHint; $script:Fail++ }
    } catch { Write-Step $Name 'FAIL' $_.Exception.Message; $script:Fail++ }
}

function Test-WdcDomainInState {
    # 单域漂移检查，只看退出码（legacy-debt 工单10）：winget configure test 实测（v1.29）0=在声明状态、
    # 1=有漂移、15=配置单元评估失败（未提权会话评估部分 HKLM/机器级单元会落此，verify-drift-elevation/工单01）；其余多为 HRESULT
    # 形态的负数，十六进制才对照得上官方错误码表。输出文本随系统语言变——此前按中文文案「未处于」计数，
    # 在非中文系统上恒为 0：纯冗余且误导（仓内别处早已强调「只看退出码」）
    param([Parameter(Mandatory)][string]$DomainFile, [Parameter(Mandatory)][string]$Label)
    winget configure test --file $DomainFile --accept-configuration-agreements 2>&1 | Out-Null
    $code = $LASTEXITCODE
    if ($code -eq 0) { return $true }
    $why = switch ($code) {
        1       { '有漂移' }
        15      { '配置单元评估失败' }
        default { '见 winget 退出码文档（0x{0:X8}）' -f ([long]$code -band 0xFFFFFFFFL) }
    }
    Write-Step $Label 'INFO' "winget configure test 退出码 $code = $why"
    return $false
}

Write-Phase '1/6 · Windows 侧 dotfiles 渲染拷贝'
# 断言面 = 安装面：落点清单来自 Get-DotfilesMap 单一来源（含 keybindings——此前 6 项清单已实际漏验它）；
# 状态判定单一来源 = Test-DotfileInSync。断效果不断实现（坑11 教训）：断「落点与模板内容一致」，
# 不断言链接形态；「dotfiles 模板与 HEAD 一致（防写穿）」断言随渲染拷贝模型退役（ADR-0015——机器侧
# 工具直改的是落点渲染物，仓库不再可能被写穿；落点漂移由下面的逐项比对抓取）
$dotfilesRoot = Join-Path $repo 'dotfiles'
foreach ($m in (Get-DotfilesMap)) {
    $src = Join-Path $dotfilesRoot $m.Source
    $target = $m.Target
    Assert $m.Name { (Test-DotfileInSync -Source $src -Target $target) -eq 'ok' } "落点缺失或与模板不一致——重跑 bootstrap 渲染（幂等）；机器侧直改的取舍走 wdc triage（逐文件 吸收/还原）"
}
# 钩子接线断言（dev-env/工单23）：collaboration 承诺 pre-commit 把关；接线由 bootstrap Stage 7/7 幂等保证
Assert 'pre-commit 钩子已接线' { (git -C $repo config core.hooksPath) -eq '.githooks' } 'git config core.hooksPath .githooks（repo-local；下次 bootstrap 会自动接上）'
# 续跑任务断言（GLOSSARY「续跑任务」）：任务只在「请求过重启」时登记、任何 bootstrap 启动即清除——
# 存续即说明有一次重启后的收敛没跑完（效果级断言，坑11：断言效果不断言中间产物）
Assert '续跑任务已清' { -not (Test-WdcResumeTaskExists) } '存在待续跑任务——重启登录后自动续跑，或直接重跑 bootstrap.ps1 接管'
# WSL profile 为模板静态声明（ADR-0006），无机器侧产物需要断言；WT settings 渲染本身由上面的映射断言覆盖
Assert 'Ubuntu WSL 图标资产在位' { Test-Path (Join-Path $env:LOCALAPPDATA 'wdc\ubuntu.ico') } '缺失：重跑 bootstrap（install-dotfiles 会装 dotfiles/windows/ubuntu.ico）'

Write-Phase '2/6 · 身份与注册表断言'
# 效果级断言：全栈查询才展开 include（--global 按设计不展开会假阴性，坑⑤）——直接证明 git 能经 include 链取到身份
Assert 'git 身份经 include 生效' { [bool](git -C $repo config user.name) -and [bool](git -C $repo config user.email) } '身份未生效：查 ~/.gitidentity 实值与 gitconfig 的 include.path'
Assert '远程桌面关闭(=1)' { (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -EA SilentlyContinue).fDenyTSConnections -eq 1 }
Assert '系统通知开启(=1)' { (Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Notifications\Settings' -Name NOC_GLOBAL_SETTING_TOASTS_ENABLED -EA SilentlyContinue).NOC_GLOBAL_SETTING_TOASTS_ENABLED -eq 1 }
Assert '长路径开启' { (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -EA SilentlyContinue).LongPathsEnabled -eq 1 }

Write-Phase '3/6 · 移除清单核销'
# VSCode 自更新会在安装目录内注册 Developer 签名的 identity MSIX（1.0.x sparse 包，坑13）——非商店第二份；
# 商店安装必为 Store 签名，按签名只拦真商店版（identity 包按包名卸了会随每次自更新回归）
Assert 'VSCode 单版本(商店 MSIX 已卸)' { -not (Get-AppxPackage -Name 'Microsoft.VisualStudioCode' -ErrorAction SilentlyContinue | Where-Object SignatureKind -eq 'Store') }
# 扩展断言已随 bef1b63 全让位退役——扩展归账号态（Settings Sync），无机器侧断言面（v1-program 09 票）
# .NET Desktop 运行时「保留」断言已撤（legacy-debt 工单07）：它是 ADR-0007 卸 .NET SDK 时代的保护性断言，
# 如今声明面无任何 dotnet 包——未装该运行时的机器会无条件 FAIL，与「机器与声明一致」无关

Write-Phase '4/6 · 语言栈'
Assert 'mise Windows 侧就位（cli-tools 域 winget）' { Get-Command mise -ErrorAction SilentlyContinue }
Assert 'node 默认环境可解析（mise exec node）' {
    $mise = (Get-Command mise -ErrorAction SilentlyContinue).Source
    $mise -and ((& $mise exec node -- node -v) 2>$null)
}
Assert 'uv 就位' { Get-Command uv -ErrorAction SilentlyContinue }
# Python UTF-8 模式声明（ADR-0011）：读用户级环境变量，不看当前会话（会话可能由宿主注入同名变量）；
# 断「与声明一致」而非「此刻进程编码」，后者随进程树起点变
Assert 'Python UTF-8 模式声明（PYTHONUTF8=1）' {
    [Environment]::GetEnvironmentVariable('PYTHONUTF8', 'User') -eq '1'
} '重跑 bootstrap（Stage 4 install-languages 幂等写用户级变量）；已运行的进程树不回溯，新开终端生效'

# WSL 默认用户自动探测（Get-WslDefaultUser；硬编码用户名会误伤默认用户名不同的机器，dev-env/工单12族）
$wslUser = Get-WslDefaultUser
Write-Phase '5/6 · WSL 侧（平台配置断言 + LDC 委托）'
# .wslconfig（ADR-0008 Windows 侧半边）：断「落点 == 自当前机器事实的公式渲染」——断效果；
# 有意手调值改模板或公式吸收（ADR-0008），否则重跑 bootstrap 收敛
Assert 'WSL .wslconfig 与声明渲染一致' {
    (Get-Content -LiteralPath (Get-WslConfigPaths -RepoRoot $repo).Target -Raw -ErrorAction SilentlyContinue) -eq (Get-WslConfigRendered -RepoRoot $repo)
} '落点与声明渲染不符——重跑 bootstrap 收敛；有意手调值改模板或公式吸收（ADR-0008）'
# wsl.conf 声明键（ADR-0008 发行版侧半边；LDC ADR-0021 收编回 WDC）：[boot] systemd / [user] default
# （后者与 Get-WslDefaultUser 的 whoami 独立探测互证——两个来源）；Ubuntu 未就位 SKIP
if ((Get-WslDistros) -notcontains 'Ubuntu') {
    Write-Step 'wsl.conf 声明键' 'SKIP' 'Ubuntu 未就位（install-wsl.ps1 先行）'
} else {
    $conf = Invoke-WslBounded -ArgumentList @('-d', 'Ubuntu', '-e', 'cat', '/etc/wsl.conf') -TimeoutSeconds 60
    $script:WslConfText = if ($null -ne $conf) { (@($conf.Lines) -join "`n") -replace "`r", '' } else { '' }
    Assert 'wsl.conf [boot] systemd=true' {
        [regex]::IsMatch($script:WslConfText, '(?m)^\[boot\][ \t]*$[\s\S]*?^systemd=true[ \t]*$')
    } '重跑 bootstrap（setup-ubuntu root 阶段保护合并收敛，ADR-0008）'
    Assert 'wsl.conf [user] default=默认用户' {
        [regex]::IsMatch($script:WslConfText, ('(?m)^\[user\][ \t]*$[\s\S]*?^default=' + [regex]::Escape($wslUser) + '[ \t]*$'))
    } '重跑 bootstrap（setup-ubuntu root 阶段保护合并收敛，ADR-0008）'
}
# 发行版内 Linux 环境一切（包/语言栈/dotfiles/身份/docker/默认 shell）委托 LDC verify —— 断言面即
# LDC 单一实现（dev-env/工单32；wsl.conf/systemd 生效两键已随 ADR-0008/LDC ADR-0021 分面：前者归上方 WDC 断言，
# 后者 LDC 保留效果断言）；probe.sh 已退役
# CI 冒烟交界面化（v070-parity/工单02）下发行版内 LDC 本体未安装——其收敛验证归 LDC 容器冒烟，此处降级 SKIP
if ($env:GITHUB_ACTIONS) {
    Write-Step 'WSL LDC verify --quick' 'SKIP' 'CI 交界面化——发行版内 LDC 本体未装，收敛验证归 LDC 容器冒烟（v070-parity/工单02）'
} else {
    $verifySh = ConvertTo-WslPath (Join-Path $repo 'scripts\wsl\verify-ldc.sh')
    $ldc = Invoke-WslScript -Distro 'Ubuntu' -User $wslUser -Script $verifySh
    $ldc.Lines | ForEach-Object { Write-Host $_ }
    Assert 'WSL LDC verify --quick' { $ldc.Ok } 'LDC 断言未全绿——重跑 bootstrap（幂等）或发行版内 ldc sync'
}

Write-Phase '6/6 · 三域漂移'
if ($Quick) { Write-Step '漂移检查' 'SKIP' '-Quick 模式跳过' }
else {
    # verify-drift-elevation/工单01 方案A：未提权会话对含 HKLM/机器级单元的域评估不可靠（评估失败被记为「未处于」，整域假警报）——
    # 相关域降级 SKIP，退出码不因假警报红；提权重跑才计入 FAIL。域的相关性由 Test-WdcDomainNeedsElevation 单一来源声明。
    $unelevated = -not (Test-IsElevated)
    if ($unelevated) { Write-Step '提权状态' 'INFO' '未提权会话对含 HKLM/机器级单元的域评估不可靠——相关域降为 SKIP，提权重跑才计入' }
    try { $domains = Get-WdcDomains } catch { Write-Step '域清单' 'FAIL' $_.Exception.Message; exit 1 }
    foreach ($d in $domains) {
        $domain = $d
        if ($unelevated -and (Test-WdcDomainNeedsElevation -Domain $domain)) {
            Write-Step "$domain 漂移" 'SKIP' '含 HKLM/机器级单元——未提权评估不可靠（verify-drift-elevation/工单01），提权重跑验证'
            continue
        }
        Assert "$domain 漂移=0" {
            Test-WdcDomainInState -DomainFile (Join-Path $repo "configs\$domain.winget") -Label "$domain 漂移"
        } '见上方 INFO 行的退出码判读——未提权会话对 HKLM/机器级域评估不可靠（verify-drift-elevation/工单01），提权重跑才计入；真漂移用 winget configure 应用收敛'
    }
}

Write-Phase '汇总'
if ($script:Fail -eq 0) { Write-Step '机器断言' 'OK' '全部通过——与声明一致'; exit 0 }
Write-Step '机器断言' 'FAIL' "$($script:Fail) 项未通过"; exit 1

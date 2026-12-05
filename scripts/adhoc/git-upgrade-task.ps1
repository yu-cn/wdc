# WDC Git for Windows 升级任务（坑14 剧本）——由计划任务提权运行，脱离 agent 会话进程树
# 流程：等 bash/sh 清零（3×5s 连续静默，20 分钟上限）→ winget 升级 Git.Git → 落版本与收尾标记
# 用法：经 scripts/adhoc/git-upgrade-task-creator.ps1 登记一次性计划任务（HIGHEST 提权）后自动运行。
# 日志：本文件同目录 git-upgrade-schtasks.log（.gitignore 的 *.log 全局规则兜底，不入库）
# 原第 ③ 步「etc\gitconfig 校验/还原」已撤（legacy-debt 工单07）：成因是提权安装器读符号链接形态的
# ~/.gitconfig 报 Invalid argument（坑14③）——渲染拷贝后它是实体文件，此坎不复存在；该步内嵌的系统配置
# 快照（schannel 变体 11 项）见删除前版本 8217b61:scripts/adhoc/git-upgrade-task.ps1
$ErrorActionPreference = 'Continue'
$log = Join-Path $PSScriptRoot 'git-upgrade-schtasks.log'
function Log([string]$msg) {
    $line = ('[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $msg)
    Add-Content -Path $log -Value $line -Encoding UTF8
}

Log '=== task start ==='
$gitExe = 'C:\Program Files\Git\cmd\git.exe'
if (Test-Path $gitExe) { Log ('pre-version: ' + (& $gitExe --version 2>&1)) } else { Log 'pre-version: git.exe not found' }

# --- ① 等静默：bash/sh 清零且连续 3 个 5 秒采样无复发 ---
$deadline = (Get-Date).AddMinutes(20)
$quietStreak = 0
while ($true) {
    $b = @(Get-Process bash, sh -ErrorAction SilentlyContinue)
    if ($b.Count -eq 0) {
        $quietStreak++
        if ($quietStreak -ge 3) { Log 'quiet: 3x5s silence reached'; break }
    } else {
        $quietStreak = 0
        $names = ($b | ForEach-Object { $_.Id } ) -join ','
        Log ("blocked-by: bash/sh alive ($names)")
    }
    if ((Get-Date) -gt $deadline) { Log 'ABORT: quiet window not reached in 20min'; exit 2 }
    Start-Sleep -Seconds 5
}

# --- 升级（winget 自带静默；附注：安装器仍可能弹交互向导/报错框，用户点 OK 放行） ---
Log 'launching: winget upgrade Git.Git'
$out = & winget upgrade --id Git.Git --silent --disable-interactivity --accept-package-agreements --accept-source-agreements 2>&1
$code = $LASTEXITCODE
$out | ForEach-Object { Log ("winget| " + $_) }
Log ("winget exit code: $code")

# --- 收尾 ---
if (Test-Path $gitExe) { Log ('post-version: ' + (& $gitExe --version 2>&1)) } else { Log 'post-version: git.exe not found' }
Log '=== task done ==='

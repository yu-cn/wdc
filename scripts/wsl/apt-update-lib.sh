#!/usr/bin/env bash
# apt-update-lib.sh — apt 列表刷新的失败显形单一来源（wsl-tuning/工单05）
# setup-ubuntu.sh root 阶段调用；单测 scripts/wsl/test-apt-update.sh（PATH 桩替身 apt-get，不触网、不改系统）。
# 依赖调用方的 log()（setup-ubuntu.sh 与单测各自提供）。

apt_update() {
    # apt-get update：静默跑；失败则 LC_ALL=C 非静默复跑一次，把真实 Err: 落进日志并打定向提示。
    # -qq 只剩 E: 行，而「The repository '…' no longer has a Release file.」在任何取回失败后都会打——
    # 出网断链会被伪装成源端缺套件（2026-12-20 实录：mirrored 网络在宿主待机后断链，六源同报此行）。
    # 复跑钉 LC_ALL=C：分类只认 errno 文案，不随发行版内 locale 变。
    # 返回值：静默跑成功 0；否则 = 复跑的退出码（调用方 set -e 下即以其退出）
    # 静默跑丢弃 stderr：失败后非静默复跑会完整重现错误，留着只会让那几行误导性的 E: 在采集顺序上排到提示之后
    if apt-get update -qq 2>/dev/null; then return 0; fi
    local out rc=0
    out=$(mktemp)
    LC_ALL=C apt-get update 2>&1 | tee "$out" || rc=$?
    apt_failure_hint "$out"
    rm -f "$out"
    return "$rc"
}

apt_failure_hint() {
    # 失败输出 → 定向提示。只打日志本身读不出的两类，其余不打（真实 Err: 行已如实呈现）：
    #   connect 类 = WSL 出网断；resolve 类 = DNS 链断。$1=输出文件。返回 0=已打提示，1=未打
    local f="$1"
    if grep -q -E 'Network is unreachable|No route to host|Connection timed out|Connection refused|Connection reset by peer|Could not connect' "$f"; then
        log "HINT: WSL 出网断——.wslconfig 声明的 mirrored 网络在宿主待机/休眠后断链是已知形态（microsoft/WSL#12747）。处置：宿主 wsl --shutdown 后重跑（会终止发行版内全部进程，先自行保存）；宿主自身也不通则先修宿主网络"
        return 0
    fi
    if grep -q -E 'Could not resolve|Temporary failure resolving|Name or service not known' "$f"; then
        log "HINT: DNS 解析失败——发行版内 DNS 链（wsl.conf [network] / resolved / 上游解析服务）的问题，与 apt 源无关"
        return 0
    fi
    return 1
}

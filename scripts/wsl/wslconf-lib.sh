#!/usr/bin/env bash
# wslconf-lib.sh — wsl.conf 保护合并/保护摘除单一来源（ADR-0008；LDC ADR-0021 收编回 WDC）
# 从 setup-ubuntu.sh 抽出为可测库（v1 收官批 2026-11-22）：只管声明键（[boot] systemd /
# [user] default），其余段与键（如本机 DNS 姿态 [network]）保护不动。setup-ubuntu 与单测共源。
# 单测：scripts/wsl/test-wslconf-merge.sh（本地 WSL / CI 容器均可跑）

ensure_wslconf_key() {
    # 保护合并一枚声明键：段内首见替换、重复剔除、缺键段尾补、缺段文末补；其余行原样保留。
    # $1=段名（不含方括号） $2=键值行（k=v） $3=目标文件（默认 /etc/wsl.conf——单测传临时文件）
    # 写回走 cat > 原 inode（保留属主/权限，mktemp 是 0600）。返回 0=有变更已写回，1=无变更
    local sec="[$1]" kv="$2" f="${3:-/etc/wsl.conf}" tmp
    tmp=$(mktemp)
    awk -v sec="$sec" -v kv="$kv" -v k="${kv%%=*}" '
        function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
        BEGIN { insec = 0; done = 0 }
        {
            line = $0; sub(/\r$/, "", line)
            if (line ~ /^[ \t]*\[[^]]*\][ \t]*$/) {
                if (insec && !done) print kv
                insec = (trim(line) == sec); print line; next
            }
            if (insec && line ~ "^[ \t]*" k "[[:space:]]*=") {
                if (!done) print kv
                done = 1; next
            }
            print line
        }
        END {
            if (!done) {
                if (insec) print kv
                else { if (NR > 0) print ""; print sec; print kv }
            }
        }
    ' "$f" > "$tmp"
    if ! cmp -s "$f" "$tmp"; then
        cat "$tmp" > "$f"
        rm -f "$tmp"
        return 0
    fi
    rm -f "$tmp"
    return 1
}

remove_wslconf_key() {
    # 保护摘除一枚声明键（ensure_wslconf_key 的逆操作；legacy-debt 工单08，wdc exit -WithWsl 用）：
    #   只摘「值仍等于声明值」的键行——段内有该键但值不同（机器侧改过）则整键保护不动；
    #   键摘除后段内已无非空行（注释算内容）→ 连段头一并摘除，文末多余空行收敛。
    # $1=段名（不含方括号） $2=键值行（k=v） $3=目标文件（默认 /etc/wsl.conf——单测传临时文件）
    # 写回走 cat > 原 inode。返回 0=已摘除并写回，1=键本就不在（无变更），2=键在但值被机器侧改过（保护）
    local sec="[$1]" kv="$2" f="${3:-/etc/wsl.conf}" tmp state
    [ -f "$f" ] || return 1
    # 先判态（只读）：absent / kept / remove——状态走标准输出，不借 awk 退出码（与真错无法区分）
    state=$(awk -v sec="$sec" -v k="${kv%%=*}" -v v="${kv#*=}" '
        function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
        BEGIN { insec = 0; seen = 0; kept = 0 }
        {
            line = $0; sub(/\r$/, "", line)
            if (line ~ /^[ \t]*\[[^]]*\][ \t]*$/) { insec = (trim(line) == sec); next }
            if (insec && line ~ "^[ \t]*" k "[[:space:]]*=") {
                seen = 1; val = line; sub(/^[ \t]*[^=]*=/, "", val)
                if (trim(val) != trim(v)) kept = 1
            }
        }
        END { if (!seen) print "absent"; else if (kept) print "kept"; else print "remove" }
    ' "$f")
    case $state in
        remove) ;;
        absent) return 1 ;;
        *)      return 2 ;;
    esac
    tmp=$(mktemp)
    awk -v sec="$sec" -v k="${kv%%=*}" -v v="${kv#*=}" '
        function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
        # 段缓冲：段头 + 段内行；刷出时段内无非空行则整段（含段头）不输出。首个段头之前的内容原样保留
        function flush(   i) {
            if (hdr != "") { if (nb > 0) { print hdr; for (i = 1; i <= n; i++) print b[i] } }
            else { for (i = 1; i <= n; i++) print b[i] }
            hdr = ""; n = 0; nb = 0
        }
        BEGIN { hdr = ""; n = 0; nb = 0; insec = 0; out = 0 }
        {
            line = $0; sub(/\r$/, "", line)
            if (line ~ /^[ \t]*\[[^]]*\][ \t]*$/) { flush(); hdr = line; insec = (trim(line) == sec); next }
            if (insec && line ~ "^[ \t]*" k "[[:space:]]*=") {
                val = line; sub(/^[ \t]*[^=]*=/, "", val)
                if (trim(val) == trim(v)) next
            }
            b[++n] = line; if (line ~ /[^ \t]/) nb++
        }
        END { flush() }
    ' "$f" | awk '{ l[NR] = $0 } END { while (NR > 0 && l[NR] ~ /^[ \t]*$/) NR--; for (i = 1; i <= NR; i++) print l[i] }' > "$tmp"
    cat "$tmp" > "$f"
    rm -f "$tmp"
    return 0
}

wslconf_undeclare() {
    # 摘除 WDC 的两枚声明键并回报（legacy-debt 工单08）：每键一行机器可读标记，调用方只认标记不认散文——
    #   WDC_WSLCONF=<段>.<键>:removed|absent|kept   （absent=本就不在；kept=值被机器侧改过，保护不动）
    #   WDC_WSLCONF=file:removed                   （摘空——文件无非空行即删，与 ensure 侧「文件不在则整份创建」对称）
    # $1=目标文件（默认 /etc/wsl.conf） $2=默认用户名（[user] default 的声明值；空则不碰该键）
    local f="${1:-/etc/wsl.conf}" user="${2:-}" pair sec kv rc st
    [ "$user" = "-" ] && user=''   # 调用方占位（Invoke-WslScript 的参数表不容空串）
    for pair in "boot:systemd=true" "user:default=$user"; do
        sec="${pair%%:*}"; kv="${pair#*:}"
        [ -n "$user" ] || [ "$sec" != "user" ] || continue
        remove_wslconf_key "$sec" "$kv" "$f" && rc=0 || rc=$?
        case $rc in 0) st=removed ;; 1) st=absent ;; *) st=kept ;; esac
        printf 'WDC_WSLCONF=%s.%s:%s\n' "$sec" "${kv%%=*}" "$st"
    done
    if [ -f "$f" ] && ! grep -q '[^[:space:]]' "$f"; then
        rm -f "$f"
        printf 'WDC_WSLCONF=file:removed\n'
    fi
    return 0
}

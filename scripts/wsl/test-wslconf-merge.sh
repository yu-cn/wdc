#!/usr/bin/env bash
# test-wslconf-merge.sh — wsl.conf 保护合并 / 保护摘除单测（v1 收官批 2026-11-22；摘除面 legacy-debt 工单08）
# 用例覆盖 ADR-0008 四语义 + 守护面：首见替换/重复剔除/缺键段尾补/缺段文末补/未管理段保护/
# CRLF 容忍/幂等（无变更返回 1）/空文件；摘除面：只摘仍等于声明值的键/机器侧改值保护/键不在/
# 摘后空段连头摘/未管理段与注释保护/摘空整文件/CRLF/文件不存在/两键编排与机器可读标记。
# 本地 WSL 与 CI 容器均可跑（纯临时文件，不碰 /etc）
set -uo pipefail
SELF="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=scripts/wsl/wslconf-lib.sh
. "$SELF/wslconf-lib.sh"

PASS=0; FAIL=0
t() { # t <用例名> <输入（printf 串）> <段> <键值> <期望输出（printf 串）> <期望返回码>
    local name="$1" input="$2" sec="$3" kv="$4" want="$5" wantrc="$6" f got rc
    f=$(mktemp)
    printf '%b' "$input" > "$f"
    ensure_wslconf_key "$sec" "$kv" "$f"; rc=$?
    got=$(cat "$f"); rm -f "$f"
    local wantout; wantout=$(printf '%b' "$want")
    if [ "$got" = "$wantout" ] && [ "$rc" -eq "$wantrc" ]; then
        PASS=$((PASS+1)); echo "[OK] $name"
    else
        FAIL=$((FAIL+1)); echo "[FAIL] $name (rc=$rc 期望 $wantrc)"; echo "--- got ---"; printf '%s\n' "$got"; echo "--- want ---"; printf '%s\n' "$wantout"
    fi
}
r() { # r <用例名> <输入|<none>> <段> <键值> <期望输出|<none>> <期望返回码> —— remove_wslconf_key
    local name="$1" input="$2" sec="$3" kv="$4" want="$5" wantrc="$6" f got rc
    f=$(mktemp)
    if [ "$input" = "<none>" ]; then rm -f "$f"; else printf '%b' "$input" > "$f"; fi
    remove_wslconf_key "$sec" "$kv" "$f"; rc=$?
    if [ -f "$f" ]; then got=$(cat "$f"); rm -f "$f"; else got="<none>"; fi
    local wantout; wantout=$(printf '%b' "$want")
    if [ "$got" = "$wantout" ] && [ "$rc" -eq "$wantrc" ]; then
        PASS=$((PASS+1)); echo "[OK] $name"
    else
        FAIL=$((FAIL+1)); echo "[FAIL] $name (rc=$rc 期望 $wantrc)"; echo "--- got ---"; printf '%s\n' "$got"; echo "--- want ---"; printf '%s\n' "$wantout"
    fi
}
u() { # u <用例名> <输入|<none>> <默认用户> <期望标记行> <期望剩余内容|<none>> —— wslconf_undeclare（两键编排）
    local name="$1" input="$2" user="$3" wantmarks="$4" wantleft="$5" f marks got rc
    f=$(mktemp)
    if [ "$input" = "<none>" ]; then rm -f "$f"; else printf '%b' "$input" > "$f"; fi
    marks=$(wslconf_undeclare "$f" "$user"); rc=$?
    if [ -f "$f" ]; then got=$(cat "$f"); rm -f "$f"; else got="<none>"; fi
    local wantout wantm; wantout=$(printf '%b' "$wantleft"); wantm=$(printf '%b' "$wantmarks")
    if [ "$rc" -eq 0 ] && [ "$marks" = "$wantm" ] && [ "$got" = "$wantout" ]; then
        PASS=$((PASS+1)); echo "[OK] $name"
    else
        FAIL=$((FAIL+1)); echo "[FAIL] $name (rc=$rc)"; echo "--- marks got ---"; printf '%s\n' "$marks"; echo "--- marks want ---"; printf '%s\n' "$wantm"; echo "--- left got ---"; printf '%s\n' "$got"; echo "--- left want ---"; printf '%s\n' "$wantout"
    fi
}

# 1 首见替换（改值，声明值生效）
t '首见替换' '[boot]\nsystemd=false\n' boot 'systemd=true' '[boot]\nsystemd=true\n' 0
# 2 重复剔除（段内多键只留声明值一个）
t '重复剔除' '[boot]\nsystemd=false\nsystemd=true\n' boot 'systemd=true' '[boot]\nsystemd=true\n' 0
# 3 缺键段尾补（[boot] 段在但无键）
t '缺键段尾补' '[boot]\n' boot 'systemd=true' '[boot]\nsystemd=true\n' 0
# 4 缺段文末补（整段缺失——文末空行+段+键）
t '缺段文末补' '[boot]\nsystemd=true\n' user 'default=dev' '[boot]\nsystemd=true\n\n[user]\ndefault=dev\n' 0
# 5 未管理段保护（[network] 原样保留，合并 [boot] 不动它）
t '未管理段保护' '[boot]\nsystemd=false\n[network]\ngenerateResolvConf = false\n' boot 'systemd=true' \
  '[boot]\nsystemd=true\n[network]\ngenerateResolvConf = false\n' 0
# 6 CRLF 容忍（带 \r 的段头/键行正确识别与处理）
t 'CRLF 容忍' '[boot]\r\nsystemd=false\r\n' boot 'systemd=true' '[boot]\nsystemd=true\n' 0
# 7 幂等（已一致——返回 1 无变更）
t '幂等无变更' '[boot]\nsystemd=true\n' boot 'systemd=true' '[boot]\nsystemd=true\n' 1
# 8 空文件（直接段+键）
t '空文件' '' boot 'systemd=true' '[boot]\nsystemd=true\n' 0

# ---- 保护摘除（remove_wslconf_key；legacy-debt 工单08）----
# 9 只摘声明值键（逆操作；[user] default 摘除，[boot] 段与其后空行原样）
r '摘除声明值键' '[boot]\nsystemd=true\n\n[user]\ndefault=dev\n' user 'default=dev' '[boot]\nsystemd=true\n' 0
# 10 摘后空段连段头摘、文末空行收敛
r '摘后空段连头摘' '[boot]\nsystemd=true\n\n[user]\ndefault=dev\n' boot 'systemd=true' '[user]\ndefault=dev\n' 0
# 11 机器侧改值保护（键在、值不同——整键不动，返回 2）
r '摘键·机器侧改值保护' '[boot]\nsystemd=false\n' boot 'systemd=true' '[boot]\nsystemd=false\n' 2
# 12 键本就不在（返回 1，文件不动）
r '摘键·键不在无变更' '[boot]\nsystemd=false\n' user 'default=dev' '[boot]\nsystemd=false\n' 1
# 13 未管理段与注释保护（摘 [boot] 后只剩注释前言与 [network]）
r '摘键·未管理段与注释保留' '# wsl config\n[boot]\nsystemd=true\n[network]\ngenerateResolvConf = false\n' boot 'systemd=true' '# wsl config\n[network]\ngenerateResolvConf = false\n' 0
# 14 段内留有注释则段头保留（注释算内容）
r '摘键·段内注释保段' '[boot]\n# systemd 由 WDC 声明\nsystemd=true\n' boot 'systemd=true' '[boot]\n# systemd 由 WDC 声明\n' 0
# 15 摘空整文件（输出为空）
r '摘键·摘空整文件' '[boot]\nsystemd=true\n' boot 'systemd=true' '' 0
# 16 CRLF 容忍
r '摘键·CRLF 容忍' '[boot]\r\nsystemd=true\r\n' boot 'systemd=true' '' 0
# 17 文件不存在（返回 1）
r '摘键·文件不存在' '<none>' boot 'systemd=true' '<none>' 1
# 18 同名键在别的段不受影响（只摘目标段内的）
r '摘键·只认目标段' '[user]\nsystemd=true\n[boot]\nsystemd=true\n' boot 'systemd=true' '[user]\nsystemd=true\n' 0

# ---- 两键编排与机器可读标记（wslconf_undeclare）----
# 19 全量摘除 + 摘空删文件
u '编排·全量摘除删空文件' '[boot]\nsystemd=true\n[user]\ndefault=dev\n' dev \
  'WDC_WSLCONF=boot.systemd:removed\nWDC_WSLCONF=user.default:removed\nWDC_WSLCONF=file:removed\n' '<none>'
# 20 未管理段保留（文件不删）
u '编排·未管理段保留' '[boot]\nsystemd=true\n[network]\ngenerateResolvConf = false\n[user]\ndefault=dev\n' dev \
  'WDC_WSLCONF=boot.systemd:removed\nWDC_WSLCONF=user.default:removed\n' '[network]\ngenerateResolvConf = false\n'
# 21 机器侧改值保护 + 无默认用户名时不碰 [user] default（占位 -）
u '编排·改值保护与空用户名' '[boot]\nsystemd=false\n[user]\ndefault=dev\n' - \
  'WDC_WSLCONF=boot.systemd:kept\n' '[boot]\nsystemd=false\n[user]\ndefault=dev\n'
# 22 文件不存在（两键 absent，无 file 行）
u '编排·文件不存在' '<none>' dev 'WDC_WSLCONF=boot.systemd:absent\nWDC_WSLCONF=user.default:absent\n' '<none>'
# 23 只剩 [boot] 段：该键摘除、user 键 absent、摘空删文件
u '编排·单键摘除余键absent' '[boot]\nsystemd=true\n' dev 'WDC_WSLCONF=boot.systemd:removed\nWDC_WSLCONF=user.default:absent\nWDC_WSLCONF=file:removed\n' '<none>'

echo "=== wsl.conf 保护合并单测：$PASS 过 / $FAIL 败 ==="
[ "$FAIL" -eq 0 ]

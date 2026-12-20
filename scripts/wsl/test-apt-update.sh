#!/usr/bin/env bash
# test-apt-update.sh — apt 列表刷新失败显形单测（wsl-tuning/工单05）
# 用 PATH 桩替身 apt-get：带 -qq 按 quiet_rc 退出，否则吐 out 的内容并按 rc 退出——不触网、不改系统。
# 覆盖：静默跑成功不复跑 / 失败→LC_ALL=C 非静默复跑且退出码透传、真实 Err: 行回显 /
# connect 类→出网断提示 / resolve 类→DNS 提示 / 其余（404）不打提示 / 静默首跑的 stderr 不外泄。
# 本地 WSL 与 CI 容器均可跑
set -uo pipefail
SELF="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
log() { printf '%s\n' "$*"; }
# shellcheck source=scripts/wsl/apt-update-lib.sh
. "$SELF/apt-update-lib.sh"

STUB=$(mktemp -d)
trap 'rm -rf "$STUB"' EXIT
unset LC_ALL
cat > "$STUB/apt-get" <<'EOF'
#!/usr/bin/env bash
# 桩：记调用（实参 + LC_ALL）到 calls；-qq 往 stderr 吐一行并按 quiet_rc 退出，否则吐 out 并按 rc 退出
here="$(dirname "$0")"
printf '%s|LC_ALL=%s\n' "$*" "${LC_ALL:-}" >> "$here/calls"
case " $* " in
    *" -qq "*)
        echo "E: quiet-run-stderr-line" >&2
        exit "$(cat "$here/quiet_rc")" ;;
esac
cat "$here/out"
exit "$(cat "$here/rc")"
EOF
chmod +x "$STUB/apt-get"
export PATH="$STUB:$PATH"

PASS=0; FAIL=0
# c <用例名> <quiet_rc> <rc> <out（printf 串）> <期望 rc> <期望 calls（printf 串）> <期望提示片段|-> <期望回显 Err: 行数>
# 另断言：静默首跑的 stderr 不出现在输出里（复跑已完整重现，不留重复的 E: 行）
c() {
    local name="$1" qrc="$2" src="$3" out="$4" wantrc="$5" wantcalls="$6" wanthint="$7" wanterr="$8" got rc hints nh ne
    printf '%s' "$qrc" > "$STUB/quiet_rc"; printf '%s' "$src" > "$STUB/rc"; printf '%b' "$out" > "$STUB/out"; : > "$STUB/calls"
    hints=$(apt_update 2>&1); rc=$?
    got=$(cat "$STUB/calls"); [ -s "$STUB/calls" ] || got=''
    nh=$(printf '%s\n' "$hints" | grep -c '^HINT:'); ne=$(printf '%s\n' "$hints" | grep -c '^Err:')
    local ok hintok=false
    [ "$rc" -eq "$wantrc" ] && [ "$got" = "$(printf '%b' "$wantcalls")" ] && [ "$ne" -eq "$wanterr" ] && ok=0 || ok=1
    printf '%s\n' "$hints" | grep -q 'quiet-run-stderr-line' && ok=1
    if [ "$wanthint" = '-' ]; then [ "$nh" -eq 0 ] && hintok=true
    else [ "$nh" -eq 1 ] && printf '%s\n' "$hints" | grep -q -- "$wanthint" && hintok=true
    fi
    if [ "$ok" -eq 0 ] && [ "$hintok" = true ]; then
        PASS=$((PASS+1)); echo "[OK] $name"
    else
        FAIL=$((FAIL+1)); echo "[FAIL] $name (rc=$rc 期望 $wantrc；提示行 $nh；Err 行 $ne)"; echo "--- calls got ---"; printf '%s\n' "$got"; echo "--- hints got ---"; printf '%s\n' "$hints"
    fi
}

# 1 静默跑成功：一次调用、无复跑、无提示
c '静默跑成功不复跑' 0 0 '' 0 'update -qq|LC_ALL=\n' - 0

# 2 connect 类（2026-12-20 实录形态）：复跑 LC_ALL=C、退出码 100 透传、真实 Err: 回显、出网断提示
c '失败·connect→出网断提示' 100 100 "Err:7 http://archive.ubuntu.com/ubuntu resolute-updates Release\n  Cannot initiate the connection to archive.ubuntu.com:80 (2001:db8::1). - connect (101: Network is unreachable)\nE: The repository 'http://archive.ubuntu.com/ubuntu resolute-updates Release' no longer has a Release file.\n" \
  100 'update -qq|LC_ALL=\nupdate|LC_ALL=C\n' 'WSL 出网断' 1

# 3 resolve 类：DNS 提示
c '失败·resolve→DNS 提示' 100 100 "Err:1 http://archive.ubuntu.com/ubuntu resolute InRelease\n  Temporary failure resolving 'archive.ubuntu.com'\n" \
  100 'update -qq|LC_ALL=\nupdate|LC_ALL=C\n' 'DNS 解析失败' 1

# 4 其余类别（404）：真实 Err: 回显但不打提示
c '失败·404→不打提示' 100 100 "Err:1 http://archive.ubuntu.com/ubuntu resolute InRelease\n  404  Not Found [IP: 192.0.2.1]\nE: The repository 'http://archive.ubuntu.com/ubuntu resolute Release' does not have a Release file.\n" \
  100 'update -qq|LC_ALL=\nupdate|LC_ALL=C\n' - 1

# 5 退出码透传（非 100）
c '失败·退出码透传' 100 4 '' 4 'update -qq|LC_ALL=\nupdate|LC_ALL=C\n' - 0

echo "=== apt 刷新失败显形单测：$PASS 过 / $FAIL 败 ==="
[ "$FAIL" -eq 0 ]

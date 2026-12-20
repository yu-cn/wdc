#!/usr/bin/env bash
# setup-ubuntu.sh — WSL 侧薄委托（dev-env/工单32；LDC-0007 统筹：发行版内一切收敛走 LDC 单一实现）
# dev-env/工单41 边界最小核心化后只剩编排者最小面：apt 引导依赖（鸡生蛋：LDC 未 clone 时只有编排者
# 能装 git）+ LDC 定位 + 身份带过。包/语言栈/dotfiles/机器形态（默认 shell / docker 组；wsl.conf
# 归本 wrapper，ADR-0008）/验收全部归 LDC 单一实现（clone 到 ~/dev/ldc，仓库步与 ldc sync 同语义）。
# 由 install-wsl-env.ps1 调用，两种角色各跑一次：
#   root: apt 引导依赖 → LDC 定位（以默认用户身份）→ 委托 install-packages.sh（LDC_USER 传默认用户，ADR-0007）
#   user: 身份带过 → LDC 定位 → 委托 bootstrap.sh（root 阶段已核销自动跳过）
# 内部角色：__ensure_ldc（root 阶段以默认用户身份回调，定位 LDC）；__wslconf_undeclare（wdc exit -WithWsl
#   的 wsl.conf 声明键保护摘除，须 root——root 阶段保护合并的逆操作，同库 wslconf-lib.sh，legacy-debt 工单08）
set -euo pipefail

ROLE="${1:?用法: setup-ubuntu.sh <root|user|__ensure_ldc|__wslconf_undeclare> <user> [win身份文件路径|wsl.conf 目标文件] [LDC_SMOKE=1] [SKIP_LDC=1]}"
WDC_USER="${2:?}"
# 身份带过唯一动作点（LDC 对已存在的 .gitidentity 不覆盖——占位护栏不破坏）
IDENT_SRC="${3:-}"
# CI 冒烟降级开关（Windows 侧 install-wsl-env.ps1 依 $env:GITHUB_ACTIONS 传入）：
# WSL 发行版不继承宿主 env（仅 WSLENV 声明的跨界），CI 判定只能显式传参，不能在发行版内探测
LDC_SMOKE_REQ="${4:-}"
# CI 冒烟交界面化开关（v070-parity/工单02，Windows 侧同路传参）：LDC 本体安装验证让位给 LDC 容器冒烟——
# 只跑 WDC 最小面（身份带过），不 clone LDC、不委托安装/bootstrap
SKIP_LDC="${5:-}"
LDC_URL="https://github.com/yu-cn/ldc.git"

log() { printf '[setup-ubuntu] %s\n' "$*"; }

user_home() { getent passwd "$WDC_USER" | cut -d: -f6; }

ensure_ldc() {
    # LDC 定位（ADR-0007 契约1；$HOME 必须已是目标用户的 home）：~/dev/ldc 不存在则 clone；
    # 已存在则 fetch + pull --ff-only（与 ldc sync 仓库步同语义），分叉/本地领先中止交人工
    local dir="$HOME/dev/ldc" ahead=0 behind=0
    if [ -d "$dir" ] && [ ! -d "$dir/.git" ]; then
        log "ERROR: $dir 已存在但不是 git 仓库——不代删，人工处置后重跑"; exit 1
    fi
    if [ ! -d "$dir" ]; then
        log "clone LDC → $dir"
        # 无死链预清（legacy-debt 工单07 撤除；WDC 坑15 的 Windows 侧 fatal 不适用于 Linux）：git 对读不到的
        # 用户配置按缺席处理——~/.gitconfig 死链下 clone 照常成功（WSL 临时 HOME 实测 rc=0）；真到 LDC bootstrap
        # 那一步，install-dotfiles.sh 会把符号链接（含死链）替换为渲染拷贝（LDC ADR-0015）
        mkdir -p "$(dirname "$dir")"
        git clone "$LDC_URL" "$dir"
    fi
    if git -C "$dir" remote get-url origin >/dev/null 2>&1; then
        git -C "$dir" fetch --quiet
        # rev-list 输出 TAB 分隔（"ahead<TAB>behind"）——read 切分，勿按空格 %%/##
        local ahead=0 behind=0
        read -r ahead behind <<<"$(git -C "$dir" rev-list --left-right --count 'HEAD...origin/main' 2>/dev/null || printf '0 0')"
        if [ "$ahead" -gt 0 ] && [ "$behind" -gt 0 ]; then
            log "ERROR: ~/dev/ldc 与 origin/main 分叉（领先 $ahead / 落后 $behind）——人工处理（ldc 仓库内对齐）后重跑"; exit 1
        fi
        if [ "$ahead" -gt 0 ]; then
            log "ERROR: ~/dev/ldc 本地领先 $ahead 个提交未推送——人工处理（push 或对齐）后重跑"; exit 1
        fi
        if [ "$behind" -gt 0 ]; then
            git -C "$dir" pull --ff-only
            log "已拉取 LDC $behind 个提交"
        else
            log "LDC 已与 origin/main 一致"
        fi
    else
        log "LDC 无 origin 远端——跳过仓库同步"
    fi
}

if [ "$ROLE" = "__wslconf_undeclare" ]; then
    # 内部角色（legacy-debt 工单08）：摘除 WDC 的 wsl.conf 声明键——保护合并的逆操作，与合并同库同测
    # （wslconf-lib.sh）。本角色的 $3 = 目标文件（默认 /etc/wsl.conf；单测/演练传临时文件）；
    # $2 = 默认用户名（[user] default 的声明值；占位 '-' 表示未探到，此时不碰该键）
    if [ "$(id -u)" -ne 0 ]; then log "ERROR: 摘键须 root——wdc exit -WithWsl 以 root 调用本角色"; exit 1; fi
    # shellcheck source=/dev/null  # 动态 dirname 路径不可静态跟随（SC1091 抑制；lib 自身独立过检）
    . "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/wslconf-lib.sh"
    wslconf_undeclare "${3:-/etc/wsl.conf}" "$WDC_USER"
    exit 0
fi

if [ "$ROLE" = "__ensure_ldc" ]; then
    # 内部角色：root 阶段经 su -l 以默认用户身份调回本脚本，保证 clone 落在用户 home、owner 正确
    ensure_ldc
    exit 0
fi

if [ "$ROLE" = "root" ]; then
    # wsl.conf 保护合并（ADR-0008；LDC ADR-0021 收编回 WDC）：整文件归本 wrapper 单一实现——
    # 只管声明键（[boot] systemd / [user] default），其余段与键（如本机 DNS 姿态 [network]）保护不动；
    # 在委托 LDC 之前执行（fresh-machine 时序不变：systemd 未生效中间态由 LDC docker_skipped 自跳）。
    # SKIP_LDC（CI 冒烟）亦跑——WDC 自有面，无 LDC 依赖。
    # 实现抽至 wslconf-lib.sh（v1 收官批 2026-11-22：setup 与单测共源；键值目标文件参数化）
    # shellcheck source=/dev/null  # 动态 dirname 路径不可静态跟随（SC1091 抑制；lib 自身独立过检）
    . "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/wslconf-lib.sh"
    # shellcheck source=/dev/null  # 动态 dirname 路径不可静态跟随（SC1091 抑制；lib 自身独立过检）
    . "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/apt-update-lib.sh"
    if [ ! -f /etc/wsl.conf ]; then
        printf '[boot]\nsystemd=true\n\n[user]\ndefault=%s\n' "$WDC_USER" > /etc/wsl.conf
        log "wsl.conf 已创建（[boot] systemd / [user] default）——wsl --shutdown 后下次进入生效"
    else
        wslconf_changed=0
        ensure_wslconf_key boot 'systemd=true' && wslconf_changed=1
        ensure_wslconf_key user "default=$WDC_USER" && wslconf_changed=1
        if [ "$wslconf_changed" -eq 1 ]; then
            log "wsl.conf 已收敛声明键（[boot] systemd / [user] default；其余段保护不动）——wsl --shutdown 后下次进入生效"
        else
            log "wsl.conf 声明键已一致（保护合并幂等）"
        fi
    fi

    if [ "$SKIP_LDC" = "1" ]; then
        log "CI 冒烟交界面化（v070-parity/工单02）：LDC 本体安装验证让位给 LDC 容器冒烟——root 最小面无发行版内动作"
    else
        log "LDC 引导依赖（git curl ca-certificates gnupg——clone 与 LDC 厂商 apt 源的前置）"
        export DEBIAN_FRONTEND=noninteractive
        # 列表刷新的失败显形在 apt-update-lib.sh（-qq 会把出网断链伪装成「Release 文件丢失」，wsl-tuning/工单05）：
        # 复跑的退出码即本阶段退出码
        apt_update
        apt-get install -y -qq git curl ca-certificates gnupg >/dev/null

        log "LDC 定位（以 $WDC_USER 身份落 ~/dev/ldc）"
        su -l "$WDC_USER" -c "bash '$0' __ensure_ldc '$WDC_USER'"

        # 机器形态边界（ADR-0008 + LDC ADR-0021）：默认 shell + docker 组两件归 LDC
        # install-packages.sh（LDC_USER 契约传默认用户）；wsl.conf 归本 wrapper 上方保护合并；
        # docker 域的无 systemd 中间态跳过由 LDC docker_skipped() 自判定（本 wrapper 不再透传 env）
        log "root 委托 LDC install-packages.sh（apt 清单/gh/Docker/桌面应用域/机器形态两件按机器形态自动 SKIP；wsl.conf 归本 wrapper，ADR-0008）"
        LDC_USER="$WDC_USER" bash "$(user_home)/dev/ldc/scripts/install-packages.sh"
    fi

    log "root 阶段完成"
    exit 0
fi

# ---------------- user 阶段 ----------------
log "身份带过（从 Windows 侧带过，两侧一致；LDC 对已存在的 .gitidentity 不覆盖）"
if [ ! -e "$HOME/.gitidentity" ] && [ -n "$IDENT_SRC" ] && [ -f "$IDENT_SRC" ]; then
    cp "$IDENT_SRC" "$HOME/.gitidentity"
fi

if [ "$SKIP_LDC" = "1" ]; then
    log "CI 冒烟交界面化（v070-parity/工单02）：身份带过即止——LDC bootstrap 委托跳过（LDC 本体收敛归 LDC 容器冒烟）"
    exit 0
fi

# CI 冒烟语境（fresh-machine workflow）：身份刻意占位、永无桌面会话——LDC_SMOKE=1 让 LDC bootstrap
# 的待办语义降级不计（LDC ADR-0004 / LDC GLOSSARY「LDC_SMOKE」，66e0a59 同款）。只在 CI 设：
# 真机身份未填必须挡（git 拒提交护栏），桌面待办走下方既有的桌面域容忍分支。
# dev-env/工单32 委托上线（2026-10-24）后首次冒烟实录（WDC run 40216164784）：不设则占位身份 PENDING
# → exit 2 → 包装层按「真问题」拒绝容忍 → Stage 6 红。
# 首版按 GITHUB_ACTIONS 探测在 run 40217849824 复红——WSL 发行版不继承宿主 env，检测恒空；
# 改由调用方传参（见头部 LDC_SMOKE_REQ）。
if [ "$LDC_SMOKE_REQ" = "1" ]; then
    export LDC_SMOKE=1
fi

log "LDC 定位（~/dev/ldc，已存在则对齐 origin/main）"
ensure_ldc

log "user 委托 LDC bootstrap.sh（root 已核销自动跳过；无 GNOME 会话桌面域 SKIP；幂等）"
out=$(mktemp)
set +e
bash "$HOME/dev/ldc/bootstrap.sh" 2>&1 | tee "$out"
rc=${PIPESTATUS[0]}
set -e
# bootstrap 退出码 2 = 有待办手工步骤。语义判定走行尾 LDC_TODO 机器标记（ADR-0007 委托契约
# 2026-10-26：标记字面量属契约，变更与 LDC bootstrap.sh 同日双改；LDC fresh-container handoff
# job 断言标记在位——生产侧活测试）。严格容忍形态：待办集合恰为 {desktop}（WSL 无 GNOME 会话，
# 登录桌面重跑永不适用）才算预期消化；root 交接 / git 身份 / 任何未知新标记都是真问题，
# 如实透传非零——宁可误红不可静默吞待办。旧散文文案 grep（「桌面域：登录」等，dev-env/工单32）已退役
todos=$(grep -c 'LDC_TODO=' "$out" || true)
if [ "$rc" -eq 2 ] && [ "$todos" -eq 1 ] && grep -q 'LDC_TODO=desktop' "$out"; then
    log "bootstrap 待办=桌面域（WSL 无 GNOME 会话，预期内不适用）——视为完成"
    rc=0
fi
rm -f "$out"
if [ "$rc" -ne 0 ]; then
    log "ERROR: LDC bootstrap 退出码 $rc——明细见上方，修复后重跑（幂等）"
fi
exit "$rc"

# 05 WSL mirrored 网络在宿主待机后断链——Stage 6 的 apt 假象「Release 文件丢失」

Status: done
Type: bug

## 问题

2026-12-20（ASUS 会话，主人贴入 `wdc sync` 失败汇总）Stage 6 FAIL：root 阶段 `apt-get update -qq` 退出码 100，`<repo>/logs/elevated-*.log` 里只见六行 `E: The repository '…' no longer has a Release file.`（archive / security.ubuntu.com 的 resolute 四套 + download.docker.com + cli.github.com）——文案指向「源端缺套件」，把排障方向带偏。

真因（同会话发行版内复查）：去掉 `-qq` 复跑，每源的 `Err:` 都是 `Cannot initiate the connection to … connect (101: Network is unreachable)`；DNS 正常（`getent ahosts` / `resolvectl query` 均返回 A / AAAA），但 v4 网关 ARP `INCOMPLETE`、ping 网关与公网 100% 丢包、`curl` v4 / v6 全败——**WSL 出网整体断链**。宿主 Windows 自身 ping 同一网关与公网正常、直连 `archive.ubuntu.com` HTTP 200。WSL 内 eth0 的地址与默认网关同宿主 WLAN 当前值一致（不是换网后的地址陈旧），断的是 mirrored 的二层转发。

触发：宿主电源事件日志显示，WSL 上次启动（发行版内 uptime 约 26 小时）之后宿主进出 Modern Standby 十余次，最后一次唤醒距 bootstrap 开跑 22 秒。mirrored 网络在宿主待机 / 休眠恢复后丢连通是上游已知问题（[microsoft/WSL#12747](https://github.com/microsoft/WSL/issues/12747)），可靠解法是 `wsl --shutdown` 重建 VM。环境：WSL 3.1.0.0、Ubuntu 26.04.1 LTS（resolute）、`.wslconfig` 为声明渲染的 `networkingMode=mirrored` + `dnsTunneling=true`（ADR-0008，模板 `dotfiles/windows/wslconfig`）。12-12 同机 Stage 6 正常（26.7s OK）——非脚本回归。

影响：mirrored 是声明面（两机同受）、宿主待机是日常——Stage 6 会不定期复现，且现行日志把网络断链伪装成 apt 源问题；Stage 6 尾部的 INFO 提示「可试 -NoElevate 补跑（坑①逃生通道）」对断链无意义（再跑还是断）。通用修复 `wsl --shutdown` 会终止发行版内**全部**进程（实录：已有连续运行约 26 小时的 agent 会话类长驻进程）——只能由主人择时，agent 不得擅自执行。

诊断面缺口：`scripts/wsl/setup-ubuntu.sh` root 阶段的 `apt-get update -qq` 吞掉 `Ign:` / `Err:` 行、只剩 `E:`——真实原因（网络不可达 / 404 / 签名失效）要人工去掉 `-qq` 复跑才可见。

## 内容（主人 2026-12-20 裁定「按你建议来」，①②③ 全做；② 的实现并入 ①，取舍见 Comments）

- ① 失败路径显错：`apt-get update -qq` 失败时 `LC_ALL=C` 非静默复跑一次，把真实 `Err:` 落进日志（只在失败时多付一次尝试）。实现在 `scripts/wsl/apt-update-lib.sh` 的 `apt_update`。
- ② 定向提示：原设想的独立前置探针（探网关 / 公网端点）并入 ①——复跑后按 apt 自己的错误行分类：connect 类 → WSL 出网断（指路 `wsl --shutdown`）；resolve 类 → DNS 链断。其余类别不打提示，真实 `Err:` 行如实呈现。
- ③ `docs/agents/collaboration.md` 坑23（症状「Release 文件丢失」= 出网断链的假象，先分层定位再动源）。
- ④ 维持：`.wslconfig` 不回落 NAT——mirrored / dnsTunneling 是主人手调值入声明（wsl-tuning/工单01），不为一上游缺陷改声明面。

## 验收

- [x] 落地：`apt-update-lib.sh` + `setup-ubuntu.sh` root 阶段接线；`test-apt-update.sh` 5 用例接入 validate 9/9；坑23；CHANGELOG [Unreleased] 记账
- [x] 真机实证（断链态）：非提权直跑 `scripts/install-wsl-env.ps1`——真实 `Err:`（`connect (101: Network is unreachable)`）→ 六行 `E:` → `[setup-ubuntu] HINT: WSL 出网断——…` → `[FAIL] root 阶段 - 退出码 100`；静默首跑的 stderr 不再外泄
- [x] 成功路径的真机复验：主人 `wsl --shutdown` 重建后的首次 sync（`<repo>/logs/elevated-20261220-230542.log`）root 阶段 `apt_update` 静默通过——「LDC 引导依赖」后直接「LDC 定位」，无 WARN / HINT / 复跑；CI 冒烟待下次手动触发时自然覆盖

## Comments

- 2026-12-20（ASUS 会话，开单）：取证链：elevated 日志六行 `E:` → 发行版内非静默复跑 `apt-get update` → `ip neigh` / `ping` / `curl` 分层定位到二层 → 宿主 `ping` 与 `curl` 对照 → 电源事件日志对齐待机时间线。未做任何变更（`wsl --shutdown` 须主人择时）。同次 sync 的 Stage 3 失败另见 dev-env/工单46。
- 2026-12-20（ASUS 会话，落地与实证）：主人「按你建议来」。取舍：原票 ② 的独立前置探针并入 ①——探针要么依赖 curl（root 阶段尚未装）要么依赖 ping（网络可能禁 ICMP），镜像不同源时指向的站也未必是 apt 要去的站，误判会假红一条本来通的路；改成「失败后非静默复跑，再按 apt 自己的错误行分类」，不新增失败模式。复跑钉 `LC_ALL=C`：分类只认 errno 文案。首版真机回放暴露采集顺序问题——静默首跑的六行 `E:` 走 stderr，被 `Invoke-WslBounded` 的「先 stdout 后 stderr」排到提示之后、FAIL 之前，于是首跑 stderr 改为丢弃（复跑完整重现）。单测用 PATH 桩替身 `apt-get`，不触网。
- 2026-12-20（ASUS 会话，收口锚点）：`bffa483` push 后 CI validate run 50640760760 全绿。
- 2026-12-20（ASUS 会话，主人处置完成·收口核对）：主人 `wsl --shutdown` 后，WSL 网关邻居 `REACHABLE`、发行版内直连 `archive.ubuntu.com` HTTP 200；随后 `wdc sync`（172s）七阶段全绿、账本按 `966ed3e` 记账，成功路径同批得到真机复验。

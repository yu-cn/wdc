# 05 WSL mirrored 网络在宿主待机后断链——Stage 6 的 apt 假象「Release 文件丢失」

Status: needs-triage
Type: bug

## 问题

2026-12-20（ASUS 会话，主人贴入 `wdc sync` 失败汇总）Stage 6 FAIL：root 阶段 `apt-get update -qq` 退出码 100，`<repo>/logs/elevated-*.log` 里只见六行 `E: The repository '…' no longer has a Release file.`（archive / security.ubuntu.com 的 resolute 四套 + download.docker.com + cli.github.com）——文案指向「源端缺套件」，把排障方向带偏。

真因（同会话发行版内复查）：去掉 `-qq` 复跑，每源的 `Err:` 都是 `Cannot initiate the connection to … connect (101: Network is unreachable)`；DNS 正常（`getent ahosts` / `resolvectl query` 均返回 A / AAAA），但 v4 网关 ARP `INCOMPLETE`、ping 网关与公网 100% 丢包、`curl` v4 / v6 全败——**WSL 出网整体断链**。宿主 Windows 自身 ping 同一网关与公网正常、直连 `archive.ubuntu.com` HTTP 200。WSL 内 eth0 的地址与默认网关同宿主 WLAN 当前值一致（不是换网后的地址陈旧），断的是 mirrored 的二层转发。

触发：宿主电源事件日志显示，WSL 上次启动（发行版内 uptime 约 26 小时）之后宿主进出 Modern Standby 十余次，最后一次唤醒距 bootstrap 开跑 22 秒。mirrored 网络在宿主待机 / 休眠恢复后丢连通是上游已知问题（[microsoft/WSL#12747](https://github.com/microsoft/WSL/issues/12747)），可靠解法是 `wsl --shutdown` 重建 VM。环境：WSL 3.1.0.0、Ubuntu 26.04.1 LTS（resolute）、`.wslconfig` 为声明渲染的 `networkingMode=mirrored` + `dnsTunneling=true`（ADR-0008，模板 `dotfiles/windows/wslconfig`）。12-12 同机 Stage 6 正常（26.7s OK）——非脚本回归。

影响：mirrored 是声明面（两机同受）、宿主待机是日常——Stage 6 会不定期复现，且现行日志把网络断链伪装成 apt 源问题；Stage 6 尾部的 INFO 提示「可试 -NoElevate 补跑（坑①逃生通道）」对断链无意义（再跑还是断）。通用修复 `wsl --shutdown` 会终止发行版内**全部**进程（实录：已有连续运行约 26 小时的 agent 会话类长驻进程）——只能由主人择时，agent 不得擅自执行。

诊断面缺口：`scripts/wsl/setup-ubuntu.sh` root 阶段的 `apt-get update -qq` 吞掉 `Ign:` / `Err:` 行、只剩 `E:`——真实原因（网络不可达 / 404 / 签名失效）要人工去掉 `-qq` 复跑才可见。

## 内容（候选，待主人裁定）

- ① 失败路径显错：`apt-get update -qq` 非零退出时去掉 `-qq` 复跑一次，把真实 `Err:` 落进日志（只在失败时多付一次尝试）。
- ② Stage 6 前置连通性探针：WSL 内探网关 / 一个公网 HTTP 端点，失败即 FAIL 并定向提示——「WSL 出网断：mirrored 网络在宿主待机后失效（microsoft/WSL#12747），`wsl --shutdown` 后重跑；会终止发行版内全部进程，先自行保存」。
- ③ `docs/agents/collaboration.md` 增坑条（症状「Release 文件丢失」= 出网断链的假象，先分层定位再动源）。
- ④ 已排除：`.wslconfig` 回落 NAT——mirrored / dnsTunneling 是主人手调值入声明（wsl-tuning/工单01），不为一上游缺陷改声明面。

## 验收

- [ ] 主人裁定取舍（①②③ 可独立做）
- [ ] 落地后 validate 全绿；CHANGELOG [Unreleased] 记账
- [ ] 真机实证：断链态下 Stage 6 的日志可直接读出「网络不可达」与处置指引

## Comments

- 2026-12-20（ASUS 会话，开单）：取证链：elevated 日志六行 `E:` → 发行版内非静默复跑 `apt-get update` → `ip neigh` / `ping` / `curl` 分层定位到二层 → 宿主 `ping` 与 `curl` 对照 → 电源事件日志对齐待机时间线。未做任何变更（`wsl --shutdown` 须主人择时）。同次 sync 的 Stage 3 失败另见 dev-env/工单46。

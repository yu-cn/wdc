# 04 `.wslconfig` 重渲染覆盖 `.bak` 原件——备份语义与 dotfiles 对齐

Status: done
Type: task

## 问题

2026-12-05（LETH 会话，收敛 legacy-debt 批的 dotfiles 侧）重渲染 `.wslconfig` 时发现：模板只改了一行注释（工单01 引出的公式注释订正），`Install-WslConfig` 却把既有的 `~/.wslconfig.bak` 覆盖成了 WDC 自己上一次的渲染物——此前留存的原件备份就此丢失（内容未留档）。

根因：ADR-0008 写的是「变更备份 `.bak` 一次」，实现是无条件 `Copy-Item → .bak`（函数注释「备份 .bak 一次后重写」与代码不符）。fresh-machine 冒烟只走「首渲染 + 幂等跳过」，「已有落点再重渲染」这条路没有任何关卡覆盖——缺陷自 2026-11-14（wsl-tuning 工单01）起存在。

影响：① `wdc exit -WithWsl` 承诺的「`.wslconfig` 还原（.bak 原文件/无则删）」在重渲染过的机器上还原的是 WDC 旧渲染物；② 用户手调值若与公式结果不同，原件无处可寻。LETH 上的影响属推断：被顶掉的原件内容未留档（发现时已覆盖），声明按主人 2026-11-13 手调值逐值渲染（工单01：16 核/16GB、mirrored、dnsTunneling、autoMemoryReclaim、sparseVhd、virtiofs），据此判断实际差异不大；字节级原件不可追。

## 内容

`Install-WslConfig` 改为与 dotfiles（`install-dotfiles.ps1`）同款备份语义：

- `.bak` 本体 = 首次渲染前原文件，一经落位永不被重渲染覆盖；
- 重渲染前落点被机器侧改过（渲染账本 `rendered.sha256` 判定；账本无记录按机器侧从严）→ 另存编号备份 `.bak.1` / `.bak.2`，轮转上限 2、超出删最老并报告；
- 落点仍等于上次渲染的纯模板更新 → 直接覆盖、不产备份；
- 幂等路径补账本自愈；`wslconfig.ps1` 自行 dot-source `dotfiles-map.ps1`（install-wsl.ps1 此前未引）。

新增 `scripts/lib/test-wslconfig-backup.ps1`（两段式：外层在 `%TEMP%` 建沙箱并以沙箱化的 USERPROFILE / HOME / LOCALAPPDATA 起子 pwsh；内层先核对四条路径都在沙箱内再动手），接入 validate 2/3。

## 验收

- [x] 单测八场景 26 项全过（全新机 / 幂等 / 纯模板更新不产备份 / 机器侧改动存 .bak 本体 / 编号备份与轮转上限 / `.bak` 本体不被覆盖 / 有备份时的纯模板更新 / 账本丢失从严）
- [x] 真实落点未被测试触碰（运行前后 mtime 不变、沙箱清理干净）
- [x] validate 全绿

## Comments

- 2026-12-05 开票即归档（LETH 会话）。发现经过：按主人「把剩下的事情做完」收敛本机 dotfiles，重渲染 `.wslconfig`（去 CR 比对确认只差一行注释）后核对落点，发现 `.bak` 的内容与 mtime 变成了 WDC 的旧渲染物。卷影副本查询需提权未做——如需找回字节级原件，可在文件属性「以前的版本」里看一眼（系统保护未开则没有）。

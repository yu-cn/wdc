# 09 inventory-machine 裸 wsl.exe 调用收敛到有界调用纪律

Status: done
Type: task

## 问题

`scripts/inventory-machine.ps1` 有五处裸 `& wsl.exe … |` 管道捕获（WSL 小节：`-l -v`、`-l -q`、`cat /etc/wsl.conf`、`dpkg-query`、`ls`）。协作规矩要求「仓库内一律经 `scripts/lib/common.ps1` 的 `Wait-WdcProcess` / `Invoke-WslBounded` 调用，勿再写 `& wsl.exe … 2>&1`」——坑①的挂死条件（提权上下文 + PS 管道捕获）在这五处原样成立，且无超时。其中后四处所在的 WSL 小节是 2026-11-14（wsl-tuning 工单03）写的，晚于纪律（2026-10-22）。

`docs/wsl-and-ldc.md` 写「wsl.exe 全走有界调用纪律」，本脚本是目前唯一的例外。README「新开发机接入」第 3 步会让人跑它。

## 内容

五处改走 `Get-WslDistros` / `Invoke-WslBounded`（退出码与输出行经临时文件捕获、有界、关 stdin）。注意两点：

- `common.ps1` 带 `Set-StrictMode -Version Latest`，而盘点脚本是 `$ErrorActionPreference = 'Continue'` 的非严格写法——dot-source 前逐处核对未定义变量（`$LASTEXITCODE` 预置等），或把有界调用面拆成不带严格模式的独立 lib；
- 盘点是只读工具：改后输出格式保持（报告仍可按既有方式存档到 `.scratch/inventory-<机器名>-<日期>.md`）。

## 验收

- [x] 本机（非提权）实跑盘点，WSL 小节输出与改前一致
- [x] `git grep '& wsl.exe'` 在 `scripts/` 下仅剩 `common.ps1` 内部实现
- [x] validate 全绿

## Comments

- 2026-12-05 实施完毕（`9f8f86e`）。五处裸管道捕获改走 `Invoke-WslBounded` / `Get-WslDistros`（60s 上限、关 stdin、临时文件捕获）；读不到 `/etc/wsl.conf` 时明示一行（此前静默）。dot-source `common.ps1` 带入 `Set-StrictMode Latest`——WT profiles 段改 `-AsHashtable` 字典访问（可缺省键不抛）。
- 验证：改前基线 vs 改后，LETH 非提权实跑整份报告逐行一致，仅首行时间戳与 `wsl -l -v` 表格行的首部缩进不同（有界调用面统一 Trim，顺带避免 markdown 把缩进行渲染成代码块）；`git grep '& wsl.exe' -- scripts/` 零命中（`install-wsl.ps1` 两处 `Start-Process wsl.exe` 本就走 `Wait-WdcProcess` 有界等待、不捕获输出，不计）；pre-commit validate 全绿。

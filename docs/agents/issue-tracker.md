# Issue tracker：本地 Markdown 工单

本仓库的工单与规格以 markdown 文件形式存放在 `.scratch/` 下。

## 约定

- 一个特性一个目录：`.scratch/<feature-slug>/`
- 规格文件：`.scratch/<feature-slug>/spec.md`
- 实现工单一票一文件：`.scratch/<feature-slug>/issues/<NN>-<slug>.md`，从 `01` 起编号，永不合并为单个 tickets 文件
- 分诊状态记在工单文件顶部的 `Status:` 行（角色词表见 `triage-labels.md`）
- 评论与讨论历史追加在文件底部的 `## Comments` 标题下
- 完结归档：验收清单全部勾选（或结局已记录在 Comments）的工单，移入 `.scratch/<feature>/issues/done/` 保留原文件名；`done/` 不参与后续扫描，保持 frontier 干净

## 技能说「发布到 issue tracker」时

在 `.scratch/<feature-slug>/` 下新建文件（目录不存在则创建）。

## 技能说「取相关工单」时

读所指路径的文件。用户通常会直接给出路径或工单号。

票面 `Status:` 行与 `**Status:**` 两种写法均既存（归档票以 `done` / `wontfix` 为终态），新票沿用同批格式即可。

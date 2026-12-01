# EssOptionValue Changelog

本文件按日期倒序记录项目研究目的、最小可辨识研究对象、数学模型、关键机理与文献基础的实质变更。

| 版本日期 | 版本摘要 | 影响范围 | 证据或 Git 记录 | 后续动作 |
| --- | --- | --- | --- | --- |
| 2026-12-01 | 扩充至 52 篇核查英文期刊论文及原文和术语记录，修订节点概率与逐年折现、开工和投运约束、候选交流支路大 M 常数、代表年首末储能量与阶段末容量衰减，收窄期权价值和布局结论。 | `03_REFERENCE/`、`01_IDEA/`、`EssOptionValue_note.md`、稿件引用库与论文配置 | 推导第 3.1–3.7 节及 E01–E03 | 按当前方程实现 MATLAB 算例及大不列颠输入标定。 |
| 2026-12-01 | 完成单元 5 至单元 8 电池容量退化、输电建设工期滞后及英国统一电价选址偏差评估建模，确认目标期刊为 IEEE Transactions on Sustainable Energy、Applied Energy 或 Energy，按电力系统规划学术规范重写研究贡献与中英文稿件章节标题 | `EssOptionValue_note.md`、`01_IDEA/`、`02_PAPER/01_storage_option_value/`、`03_REFERENCE/Powerlit相关论文本地地址.md`、`tests/plot_storage_mechanism_curves.m` | 新增核查文献 R010 至 R013，导出造价交叉与期权价值对比曲线图，同步推送远程仓库 `main` 分支 | 依托 Codex 扩充 40 篇以上核查文献与专业术语表，复核完整推导并编写 MATLAB 加 Gurobi 多阶段随机规划算例代码 |
| 2026-11-28 | 确立面向英国输电网多阶段扩建规划的异构储能期权价值研究主线，由 2026-11-16 单一 33/11 kV 配电站故障转供草案调整为面向英国南北主干受限输电断面与多节点环网的多阶段随机输储扩建规划模型，完成前四单元理论推导、统一电力系统符号表与核心文献核查登记 | `EssOptionValue_note.md`、`01_IDEA/`、`02_PAPER/01_storage_option_value/`、`03_REFERENCE/Powerlit相关论文本地地址.md`、`03_REFERENCE/专业术语表.md` | 前四单元解析推导与两节点两阶段算术校核已登记于 `01_IDEA/derivation.md` 第 3.1 至 3.5 节，同步推送至远程仓库 `main` 分支 | 推进单元 5 电池循环与日历容量退化及输电建设工期差建模，扩充 `03_REFERENCE/` 经核查文献至 40 篇以上，随后在 `+EssOptionValue_core/` 实现多阶段随机 MILP 求解代码 |
| 2026-11-16 | 初始化仓库并建立基于 UKPN Aldreth 配电站故障转供灵活性延期评估的初始探索草案 | 历史初始提交 `e4f043b` 中的配网草案与压力测试脚本，已归档记录于 `01_IDEA/research_trace.yaml` 节点 `N06` | Git 历史提交 `e4f043bcb3d604ffd77cb19290c0d6338e094010` | 已转入主干输电网异构储能期权价值主线，原提交保留于 Git 版本历史备查 |

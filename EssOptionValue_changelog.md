# EssOptionValue Changelog

本文件按日期倒序记录项目研究目的、最小可辨识研究对象、数学模型、关键机理与文献基础的实质变更。

| 版本日期 | 版本摘要 | 影响范围 | 证据或 Git 记录 | 后续动作 |
| --- | --- | --- | --- | --- |
| 2026-12-02 | 融合独立专家审查意见完成编码前模型定稿，改用计及建设期利息的等额年化资本计费消除期末截断偏差，采用纯资源成本 $c^{\mathrm{curt}}=0$ 与单位吞吐运维费移除百万级逐小时充放电二进制变量，建立含 80% 退役健康度下界与站内电芯补装的分批次线性退化方程，补充含工期延建期权闭式解、环网功率转移分布因子变化判据与统一电价选址损失分解三大命题，建立英国 B6 安全断面与 M1/M2 双层政策对照，将算例入口重命名为 `case2bus_corridor`、`case6bus_meshed` 与 `case_gb_transmission`，扩充至 57 篇经 Crossref 核查的期刊文献并将全部对标原文纳入私有仓库跟踪。 | `01_IDEA/`、`EssOptionValue_note.md`、`03_REFERENCE/`、`02_PAPER/01_storage_option_value/`、`EssOptionValue_case*.m` | [derivation.md](01_IDEA/derivation.md) 第 3 至 4 节命题 1 至 3 及含 5 年工期三阶段折现手算校核 | 在 `+EssOptionValue_core/`、`+EssOptionValue_sota/` 与三个正式算例入口实现 MATLAB 加 Gurobi 求解流程。 |
| 2026-12-01 | 扩充至 52 篇核查英文期刊论文及原文和术语记录，修订节点概率与逐年折现、开工和投运约束、候选交流支路大 $M$ 常数、代表年首末储能量与阶段末容量衰减，收窄期权价值和布局结论。 | `03_REFERENCE/`、`01_IDEA/`、`EssOptionValue_note.md`、稿件引用库与论文配置 | Git 提交 `8204d9a` | 开展独立审稿审查并修正期末截断、逐小时整数变量与退化递推边界。 |
| 2026-12-01 | 完成单元 5 至单元 8 电池容量退化、输电建设工期滞后及英国统一电价选址偏差评估建模，确认目标期刊为 *IEEE Transactions on Sustainable Energy*、*Applied Energy* 或 *Energy*，按电力系统规划学术规范重写研究贡献与中英文稿件章节标题。 | `EssOptionValue_note.md`、`01_IDEA/`、`02_PAPER/01_storage_option_value/`、`03_REFERENCE/Powerlit相关论文本地地址.md`、`tests/plot_storage_mechanism_curves.m` | Git 提交 `5692154` | 扩充核查文献与专业术语表并审查完整数学模型。 |
| 2026-11-28 | 确立面向英国输电网多阶段扩建规划的异构储能期权价值研究主线，由 2026-11-16 单一 33/11 kV 配电站故障转供草案调整为面向英国南北主干受限输电断面与多节点环网的多阶段随机输储扩建规划模型，完成前四单元理论推导与核心文献核查登记。 | `EssOptionValue_note.md`、`01_IDEA/`、`02_PAPER/01_storage_option_value/`、`03_REFERENCE/Powerlit相关论文本地地址.md`、`03_REFERENCE/专业术语表.md` | Git 提交 `a92a908` | 推进电池容量退化、建设工期差与英国政策评估建模。 |
| 2026-11-16 | 初始化仓库并建立基于 UKPN Aldreth 配电站故障转供灵活性延期评估的初始探索草案。 | 历史初始提交 `e4f043b` 中的配网草案与压力测试脚本，已归档记录于 `01_IDEA/research_trace.yaml` 节点 `N06` | Git 提交 `e4f043b` | 已转入主干输电网异构储能期权价值主线，原提交保留于版本历史备查。 |

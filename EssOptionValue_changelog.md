# EssOptionValue Changelog

本文件按日期倒序记录项目研究目的、最小可辨识研究对象、数学模型、算例证据与文献基础的实质变更；模板版本历史记录在 `README.md`。

## 2026-12-07

- 将受阻时长、环网选址与监管评估统一到英国五区电网。MATLAB R2026b 与 Gurobi 14.0.0 共完成 60、32 和 40 次优化与回代求解，132 次均为 `OPTIMAL`。最大相对求解间隙为 5.71e-07，充放电重叠超过 $10^{-4}$ MW 的运行点为零。
- 在技术组标定高增长受阻负荷，在选址组采用 1200 MW 和 700 MW 两处苏格兰并网间隔。按 `E01` 至 `E04` 登记规则、条件与求解结果。
- 更新五幅正式图与八页讲稿。承接导语采用作者定稿，数值槽位读取三组实验结果表。

## 2026-12-04

- 同步 `project-template-lite` 2026.11.29 规范，归档并核对全部 57 篇英文期刊原文 PDF，按九个规定章节重建分章写作语料库，逐表复核全部三组正式算例共 132 次求解数据，统一计及 2 年长时储能工期的无退化临界时长 $4.02\text{ h}$、$3.79\text{ h}$ 与含补装临界时长 $3.13\text{ h}$、$2.92\text{ h}$。

  - 影响范围涵盖 `AGENTS.md`、`02_PAPER/AGENTS.md`、`03_REFERENCE/`、`01_IDEA/`、`+EssOptionValue_utils/`、`02_PAPER/01_storage_option_value/`、`EssOptionValue_note.md` 与 `README.md`。
  - 证据与版本记录见 [evidence_map.md](01_IDEA/evidence_map.md) 中 `E01` 至 `E04`、[写作语料.md](03_REFERENCE/corpus/01_storage_option_value/写作语料.md) 及 `03_REFERENCE/papers/` 下全部 57 份原文 PDF。
  - 后续动作为对照分章写作语料与证据索引在 `02_PAPER/01_storage_option_value/manuscript/paper_CN_draft.md` 中起草中文论文初稿。

## 2026-12-02

- 完成 MATLAB R2026b 与 Gurobi 14.0.0 接口连接，构建独立周期衔接的多日代表气象块并标定英国分区输电网络使用费参数，完成全部三组正式算例混合整数与线性规划求解、无整数运行层零同充同放检验及五幅正式独立子图导出。

  - 影响范围涵盖 `+EssOptionValue_core/`、`+EssOptionValue_sota/`、`+EssOptionValue_utils/`、`data/01_storage_option_value/`、`tests/check_section_4_2.m`、`01_IDEA/`、`EssOptionValue_note.md` 与 `02_PAPER/01_storage_option_value/latex/figures/`。
  - 证据与版本记录见 `result/01_storage_option_value/` 各算例 `run_manifest.json`、`costs.csv` 与 `figures/`。
  - 后续动作为核对全算例导出表格与稿件写作语料。

- 融合审稿审查意见完成编码前数学模型定稿，采用计及建设期资金时间价值的等额年化资本计费消除期末截断偏差，采用纯资源成本 $c^{\mathrm{curt}}=0$ 与正值单位吞吐运维费移除逐小时充放电二进制变量，建立含 80% 退役健康度下界与站内电芯补装的分批次线性退化方程，补充含工期延建期权闭式解、环网功率转移分布因子变化判据与统一电价选址损失分解三项命题。

  - 影响范围涵盖 `01_IDEA/`、`EssOptionValue_note.md`、`03_REFERENCE/`、`02_PAPER/01_storage_option_value/` 与 `EssOptionValue_case*.m`。
  - 证据与版本记录见 [derivation.md](01_IDEA/derivation.md) 第 3 至 4 节命题 1 至命题 3 及三阶段折现解析校核。
  - 后续动作为在 `+EssOptionValue_core/`、`+EssOptionValue_sota/` 与三个正式算例入口实现 MATLAB 加 Gurobi 求解流程。

## 2026-12-01

- 扩充至 52 篇核查英文期刊论文及原文和术语记录，修订节点概率与逐年折现、开工和投运约束、候选交流支路大 $M$ 常数、代表年首末储能量与阶段末容量衰减，收窄期权价值和布局结论。

  - 影响范围涵盖 `03_REFERENCE/`、`01_IDEA/`、`EssOptionValue_note.md` 与 `02_PAPER/01_storage_option_value/`。
  - 证据与版本记录对应 Git 提交 `8204d9a`。
  - 后续动作为复核期末残值截断、逐小时整数变量与退化递推边界。

- 完成电池容量退化、输电建设工期滞后及英国统一电价选址偏差评估建模，确认目标期刊为 *IEEE Transactions on Sustainable Energy*、*Applied Energy* 或 *Energy*，确定中英文稿件章节标题。

  - 影响范围涵盖 `EssOptionValue_note.md`、`01_IDEA/`、`02_PAPER/01_storage_option_value/`、`03_REFERENCE/Powerlit相关论文本地地址.md` 与 `tests/plot_storage_mechanism_curves.m`。
  - 证据与版本记录对应 Git 提交 `5692154`。
  - 后续动作为扩充核查文献与专业术语表并审查数学模型。

## 2026-11-28

- 确立面向英国输电网多阶段扩建规划的异构储能期权价值研究主线，由单一 33/11 kV 配电站故障转供草案调整为面向英国南北主干受限输电断面与多母线交流环网的多阶段随机输储扩建规划模型。

  - 影响范围涵盖 `EssOptionValue_note.md`、`01_IDEA/`、`02_PAPER/01_storage_option_value/` 与 `03_REFERENCE/`。
  - 证据与版本记录对应 Git 提交 `a92a908`。
  - 后续动作为推进电池容量退化、建设工期差与英国市场政策评估建模。

## 2026-11-16

- 初始化仓库并建立基于 UKPN Aldreth 配电站故障转供灵活性延期评估的初始探索草案。

  - 影响范围涵盖历史初始提交中的配网草案与测试脚本，已归档记录于 `01_IDEA/research_trace.yaml` 节点 `N06`。
  - 证据与版本记录对应 Git 提交 `e4f043b`。
  - 后续动作为转入主干输电网异构储能期权价值研究主线。

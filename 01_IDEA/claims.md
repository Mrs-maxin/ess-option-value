# 可验证研究结论

研究目的见 [story.md](story.md)，计算条件见 [derivation.md](derivation.md)，证据和算例入口见 [evidence_map.md](evidence_map.md)。

| 编号 | 可验证判断 | 证据编号 | 当前证据状态及边界 | 论文位置 |
| --- | --- | --- | --- | --- |
| C1 | 在给定送受端输电能力和阻塞功率序列的条件下，送端储能需要足够的起始可充电空间，受端储能需要足够的起始可放电电量。对相同内部能量功率比，单位功率和能量造价确定技术成本交叉点。能否推迟建线还取决于线路投运时间以及储能、弃风和切负荷费用。 | E01 | 已由理论推导支持。零工期、单位效率的两节点两阶段手算中，2 h 工况下锂电和长时技术的期权价值为 44、34 百万英镑，8 h 工况下分别为 0、16 百万英镑。推导第 3.4 节给出费用及再放电条件。 | 储能容量模型、算例 1 |
| C2 | 单联络线满载外送时，送端储能充电可利用当地过剩风电，受端储能放电可补充当地供电。多节点环网中，改变风电装机和负荷的不确定性幅度后，比较各母线分技术装机量、受限线路潮流、弃风量和未供电量。 | E02 | 单联络线结论已由理论推导支持。多节点布局相对变化与其幅度尚未验证，需检验受限线路、分支概率及发电和切负荷费用。 | 选址分析、算例 2 |
| C3 | 分阶段比较含衰减的储能运行上限及后续线路开工时点。固定早期投资后，容量衰减可能改变运行费用和后续投资。采用相同储能总功率和投运时点，在受限电网内评价给定商业选址与集中最优之间的总成本差。 | E03 | 阶段末容量非负与可行域包含关系已由理论推导支持。线路开工时点的变化方向、英国储能布局与费用差尚未验证。 | 工期和老化、英国系统算例 |

## 比较条件及判据

- E01 以阻塞功率峰值、阻塞电量、储能技术成本和逐阶段线路时间为比较量。手算以技术可用与禁止两方案的总成本差定义期权价值。采用年内不同初始储能量或含工期的工况时重新计算。
- E02 保持网络、调度目标、基准源荷和候选设备，改变场景树中风电和负荷的幅度或联合分布。在每项计算中登记输入及变化的支路潮流和可用能量容量。
- E03 在同一套衰减参数下复核无衰减规划所得的早期投资；在同一网络和规划费用下比较集中规划和商业选址。给定储能总功率的情况下，相对差值只在集中方案期权价值为正时报告。英国布局需要以实际并网数据、地点相关费用与给定批发电价为依据。

## 论文配置与证据状态

交接字段见 [项目合同](../.cursor/contracts/project-template-handoff.schema.yaml)。当前为理论核查和算例设计阶段。

| claimId | evidenceId | primaryInnovationAxis | noveltyMode | technicalObjectType | manuscriptUse | lifecycleStage | evidenceState | evidenceBoundary |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| C1 | E01 | discovery-mechanism | one-to-hundred | model-formulation | conditional | zero-to-one-explore | theory-supported | 给定两节点工况的功率、能量界和零工期手算。 |
| C2 | E02 | discovery-mechanism | one-to-hundred | model-formulation | conditional | zero-to-one-explore | unverified | 单联络线方向关系已有推导。环网和英国配置比较待计算。 |
| C3 | E03 | engineering-decision-loop | mixed | model-formulation | conditional | zero-to-one-explore | unverified | 阶段衰减方程和成本比较的可行域关系已有推导。建线时点与英国费用差待计算。 |

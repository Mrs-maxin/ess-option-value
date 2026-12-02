# 可验证研究结论与成立边界

研究目的见 [story.md](story.md)，数学模型与命题证明见 [derivation.md](derivation.md)，算例入口与结果映射见 [evidence_map.md](evidence_map.md)。

| 编号 | 可验证科学判断与解析关系 | 证据编号 | 当前证据状态及严格适用边界 | 论文对应章节 |
| --- | --- | --- | --- | --- |
| C1 | 在输电线路存在跨阶段建设工期而模块化储能可快速投运的两母线系统中，储能延缓建线的系统期权价值上界由低增长分支概率、折现权重与线路年金共同确定；计入交流侧充放电效率差异与 80% 健康度下界下的电芯补装支出后，送端消纳与受端保供的单位功率年化成本临界时长 $H_{\mathrm{abs}}^*$、$H_{\mathrm{sup}}^*$ 均较无退化基准向短时长方向移动，长时连续受阻工况下忽略循环衰减会高估短时锂电池的延建期权价值。 | E01 | 命题 1 闭式解与效率非对称临界时长公式已由理论推导支持。在 $r=3.5\%$、线路工期 5 年的三阶段算术校核中，$H=2\text{ h}$ 时锂电池与长时储能期权价值分别为 $257.94$ 与 $220.72$ 百万英镑，$H=8\text{ h}$ 时分别变为 $0.00$ 与 $182.71$ 百万英镑；完整 8760 h 连续时序与分批次动态衰减算例尚未验证。 | 第 2.3、3.1 节与算例 1 |
| C2 | 在连通交流环网中，受限支路 $\ell$ 对候选储能母线 $k$ 的有功缓解效率与功率转移分布因子幅值 $|\varphi_{\ell,k}|$ 成正比，新建交流支路 $m$ 投运前后的分布因子差值符号决定储能与新建线路呈跨期替代关系还是协同互补关系；固定源荷期望均值并改变末期风电装机与峰值负荷相对离差比例 $\sigma_{\mathrm W}/\sigma_{\mathrm D}$ 时，最优配置在送端风电消纳型长时储能与受端负荷支撑及高负向灵敏度枢纽母线储能之间发生定量转移。 | E02 | 命题 2 环网潮流灵敏度与矩阵求逆引理判据已由理论推导支持。多节点环网在不同 $\sigma_{\mathrm W}/\sigma_{\mathrm D}$ 取值下的分母线分技术装机比例、受限支路潮流及建线时点变化幅度尚未验证。 | 第 3.2 节与算例 2 |
| C3 | 在英国全国单一区域批发电价与分区输电网络使用费并存条件下，忽略内部支路限额的商业选址等价于按综合区位收费系数由低到高填满母线接入配额，其相对集中协同规划的期权价值损失一阶正比于静态输电费排序与动态阻塞影子价格加权分布因子之间的偏差；对比纯商业自由选址方案 M1 与叠加 Ofgem 8 h 长时储能保底及 Gate 2 分区配额方案 M2，可定量分离南部短时电池集聚造成的系统成本增量与现行监管政策的挽回比例。 | E03 | 福利等价单母线选址子模型与命题 3 影子价格分解已由理论推导支持。英国南北主干电网算例下 M1 与 M2 相对集中最优方案的期望总成本差值、线路开工时点偏移及并网配额灵敏度尚未验证。 | 第 3.3 节与算例 3 |

## 比较条件与核验判据

- E01 固定跨区通道峰值受阻功率、无扩建再调度燃料成本基准与场景转移概率，统一采用计及建设期资金时间价值的等额年化资本费用；在 `EssOptionValue_case2bus_corridor.m` 中逐一对比无储能随机规划、仅允许锂电池、仅允许长时储能、异构协同配置及忽略容量退化五组方案。
- E02 保持网络拓扑、机组边际成本与末期风荷期望均值 $\mu_{\mathrm W}$、$\mu_{\mathrm D}$ 不变，固定 $\sigma_{\mathrm D}$ 并改变 $\sigma_{\mathrm W}$；在 `EssOptionValue_case6bus_meshed.m` 中核对各母线 $\varphi_{\ell,k}$、$\varphi'_{\ell,k}$ 与实际最优装机位置、弃风电量及切负荷电量之间的对应关系。
- E03 在 `EssOptionValue_case_gb_transmission.m` 中对苏格兰至英格兰 B6 交流安全断面与并联高压直流通道联合建模，在同一场景树与纯资源成本目标函数下评估集中规划最优解、忽略退化早期投资回代解、纯商业选址回代解 M1 及叠加 8 h 长时保底与分区配额回代解 M2，并检验结果对母线接入配额上限 $\bar P_i^{\mathrm{bay}}$ 的灵敏度。

## 论文配置与证据状态登记

交接字段规范见 [project-template-handoff.schema.yaml](../.cursor/contracts/project-template-handoff.schema.yaml)。当前处于理论推导完备与算例编码启动阶段。

| claimId | evidenceId | primaryInnovationAxis | noveltyMode | technicalObjectType | manuscriptUse | lifecycleStage | evidenceState | evidenceBoundary |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| C1 | E01 | discovery-mechanism | one-to-hundred | model-formulation | conditional | zero-to-one-explore | theory-supported | 命题 1、效率非对称临界时长及含 5 年工期三阶段折现手算已完成，连续 8760 h 数值实验待运行。 |
| C2 | E02 | discovery-mechanism | one-to-hundred | model-formulation | conditional | zero-to-one-explore | unverified | 命题 2 环网功率转移分布因子替代与互补条件已推导，六母线环网 $\sigma_{\mathrm W}/\sigma_{\mathrm D}$ 数值结果待计算。 |
| C3 | E03 | engineering-decision-loop | mixed | model-formulation | conditional | zero-to-one-explore | unverified | 福利等价商业选址模型与命题 3 一阶损失分解已推导，英国主干网 M1 与 M2 成本差待计算。 |

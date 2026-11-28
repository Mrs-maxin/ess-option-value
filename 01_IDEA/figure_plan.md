# 算例图表规划

## 一、规划原则与文献参照

本文件在编写正式 MATLAB 绘图代码前规划算例故事与正文图件。图表设计参照 Konstantelos 与 Strbac 2015 年 IEEE TPWRS、Qiu 等人 2017 年 IEEE TPWRS、Falugi 等人 2018 年 IEEE TPWRS 以及 Sepulveda 等人 2021 年 Nature Energy 的结果展示方式，横纵坐标直接采用持续放电时长、不确定性波动幅度、装机功率、能量容量、弃风切负荷电量与期望系统总成本等物理与经济量。标量对比优先采用标准三线表，连续参数变化规律与分阶段选址结构采用折线图与分组柱状图。

## 二、项目配色、线型与标记规范

| 项目 | 选定内容 |
| --- | --- |
| 方案状态与选定日期 | 本文异构储能协同规划方法默认采用中国红 `#C3272B`，对比基准采用色盲友好且黑白灰度可辨识的蓝、灰、青绿配色 |
| 折线图网格线设置 | 默认同时关闭 x、y 轴主次网格线，`figure_profile.lineGrid = "off"` |
| 图窗与图例样式 | 图窗 `Theme = "light"`，纯白底色，无边框透明图例，`.fig` 保存前强制设置 `Visible = 'on'` |
| 字体规范 | 英文、数字及物理单位采用 Times New Roman，中文采用 Microsoft YaHei，混排采用 TeX `\fontname` 分组包裹，双栏论文单栏图字号 10 pt |

| 方法或类别 | `methodStyle` 键 | 图例名称 | HEX 与 MATLAB RGB | 线型 `LineStyle` | 标记 `Marker` | 灰度与填充图案 |
| --- | --- | --- | --- | --- | --- | --- |
| 本文异构储能随机规划方法 | `proposed` | 本文方法 / Proposed method | `#C3272B`，`[195 39 43]/255` | `-` | `s` | 灰度 `0.20`，填充 `/` |
| 无储能多阶段随机规划基准 | `stoch_no_ess` | 无储能随机规划 / Stochastic TEP without ESS | `#4D4D4D`，`[77 77 77]/255` | `--` | `o` | 灰度 `0.45`，填充 `\` |
| 单一短时锂电池随机规划基准 | `stoch_bess_only` | 单一短时锂电规划 / BESS-only planning | `#1F77B4`，`[31 119 180]/255` | `-.` | `^` | 灰度 `0.55`，填充 `.` |
| 忽略容量退化的规划变体 | `proposed_without_degradation` | 忽略电池容量退化 / Neglecting degradation | `#D95F02`，`[217 95 2]/255` | `--` | `v` | 灰度 `0.65`，填充 `+` |
| 统一电价商业自发选址基准 | `market_uncoordinated` | 统一电价商业选址 / Uniform-price siting | `#2CA02C`，`[44 160 44]/255` | `:` | `d` | 灰度 `0.75`，填充 `x` |

## 三、算例故事总体安排

| 项目 | 当前内容 |
| --- | --- |
| 对应结论编号 `claimId` | C1, C2, C3 |
| 系统与运行条件 | 算例 1 采用送受端两节点及三节点环网系统，对比日内短时尖峰阻塞与跨多小时连续强风阻塞；算例 2 采用简化的英国南北多节点主干输电网，叠加多阶段海上风电与南部电气化负荷增长场景树 |
| 需要直观看到的工程问题 | 单一短时锂电池在连续强风阻塞下储能量饱和导致弃风居高不下，忽略循环衰减引发第 2 阶段被迫提前新建输电线路，南部商业短时电池集中接入无法缓解北部外送断面阻塞 |
| 所考察的核心量 | 系统期权价值 $\text{OV}_{\text{ESS}}$、各母线短时与长时储能装机功率 $\bar{P}_{s,i,n}$ 及能量容量 $\bar{E}_{s,i,n}$、分阶段新建线路概率、弃风电量与切负荷电量 |
| 代表性对比方法 | 确定性平均路径规划、无储能随机规划 `Konstantelos2015` 基准、仅含单一锂电的随机规划 `Qiu2017` 类基准、英国统一电价南部短时电池固定比例布局方案 |
| 图件递进顺序 | 图 1 展示连续阻塞时长与造价交叉驱动的短长时储能期权价值转变；图 2 展示源荷不确定性波动幅度比例 $\sigma_{\text{W}} / \sigma_{\text{D}}$ 驱动的南北空间与时长迁移曲线；图 3 展示电池容量退化及统一电价选址偏差下的系统期权价值与分阶段建线率对比 |
| 文献依据 | 参照 `03_REFERENCE/Powerlit相关论文本地地址.md` 中 R001、R002、R004、R006、R008 的图表组织方式 |

## 四、正文候选图清单

| figurePlanId | claimId | 读者问题 `readerQuestion` | 工程对象 `engineeringObject` | 图中直接可见的结果 `visibleResult` | 对比方法 `comparedMethods` | 在算例故事中的作用 `storyContribution` | 物理量与单位 | 图型 | 数据文件 | 状态 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `FP-C1` | C1 | 单次连续阻塞小时数增加时，短时锂离子电池与长时储能延缓输电扩建的期权价值在何处发生交叉转换 | 受限输电断面与候选短长时储能系统 | 阻塞小时数低于 $D^*$ 时短时锂电期权价值更高，高于 $D^*$ 后短时锂电期权价值下降至零而长时储能维持正期权价值 | 本文异构组合方法、单一短时锂电方案、单一长时储能方案 | 验证成本交叉临界时长判据并解释短时电池无法化解北海连续强风阻塞的原因 | 连续阻塞时长 h，系统期权价值 百万英镑 | 折线图 | `result/01_storage_option_value/case33bw/figures/FP_C1_plot_data.csv` | scaffold |
| `FP-C2` | C2 | 当风电装机预测波动幅度 $\sigma_{\text{W}}$ 相对负荷预测波动幅度 $\sigma_{\text{D}}$ 增大时，最优储能空间选址与持续放电时长如何迁移 | 北部送端风电母线、南部受端负荷母线及环网并联支路 | 随 $\sigma_{\text{W}}$ 增大，最优装机由南部受端短中时储能平滑过渡至北部送端长时储能，系统总期权价值单调上升 | 本文方法、固定送端配置、固定受端配置 | 为英国 NESO 在不同未来能源情景预测置信度下核定南北分区储能并网配额提供定量曲线 | 风电不确定性幅度 %，装机功率 MW，期权价值 百万英镑 | 双子图折线与堆叠面积图 | `result/01_storage_option_value/case123/figures/FP_C2_plot_data.csv` | scaffold |
| `FP-C3` | C3 | 忽略电池循环衰减以及采用全国统一电价下的南部商业短时电池布局，会造成多少系统期权价值流失与提前建线支出 | 多阶段输电扩建路径与英国南北分区储能布局 | 忽略衰减方案在第 2 阶段建线率上升且实际成本超支，统一电价南部 2 h 电池布局仅保留集中最优规划期权价值的一小部分 | 本文方法、忽略电池容量退化方案、统一电价商业选址方案、无储能随机规划 | 完成工程决策闭合，量化市场空间信号缺失与电池老化对电网扩建规划的实际代价 | 折现期望总成本 百万英镑，期权价值 百万英镑，第 2 阶段建线概率 % | 分组柱状图 | `result/01_storage_option_value/project/figures/FP_C3_plot_data.csv` | scaffold |

## 五、导出审计字段预登记

| figurePlanId | contractVersion | claimId | evidenceRole | sciQuestion | physicsReproduction | metric | dataDescription | visualEncoding | targetLayout | command | keyParams | randomSeed |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `FP-C1` | `2026.07.12` | C1 | `sota-comparison` | 阻塞持续时间如何改变短时锂电与长时储能的延缓建线期权价值 | `not_applicable` | 系统期权价值 $\text{OV}_{\text{ESS}}$，单位百万英镑，越大越优 | 各连续阻塞时长 $H \in [1, 16]\text{ h}$ 下的最优期望总成本差值 | 中国红实线方块为异构组合，蓝点划线三角为短时锂电，灰虚线圆圈为单一长时储能 | `single-column` | `EssOptionValue_case33bw(pwd, "01_storage_option_value")` | $c_{\text{BESS}}^{\text{P}}, c_{\text{BESS}}^{\text{E}}, c_{\text{LDES}}^{\text{P}}, c_{\text{LDES}}^{\text{E}}, C_{ij}^{\text{L}}$ | `not_applicable` |
| `FP-C2` | `2026.07.12` | C2 | `sensitivity-ablation` | 源荷不确定性波动幅度比例如何决定南北母线异构储能装机配比 | `not_applicable` | 北部与南部母线最优储能装机功率 MW 及期权价值 百万英镑 | 固定 $\sigma_{\text{D}} = 15\%$，$\sigma_{\text{W}}$ 由 $5\%$ 增至 $40\%$ 的优化解序列 | 实线方块与虚线圆圈区分送端与受端装机及长短时容量 | `single-column` | `EssOptionValue_case123(pwd, "01_storage_option_value")` | $\sigma_{\text{D}} = 0.15, \sigma_{\text{W}} \in [0.05, 0.40]$ | `not_applicable` |
| `FP-C3` | `2026.07.12` | C3 | `sota-comparison` | 容量衰减与统一电价选址错位对英国输电延缓期权价值的削弱幅度 | `not_applicable` | 全场景树折现期望总成本与系统期权价值保留率 | 五种规划或选址方案在同一多阶段场景树下的期望投资与运行成本分解 | 分组填充柱形配合黑白可辨识斜线与点阵图案 | `double-column` | `EssOptionValue("01_storage_option_value")` | $\gamma_{\text{BESS}}^{\text{cyc}}$, 输电建设滞后阶段数 1 | `not_applicable` |

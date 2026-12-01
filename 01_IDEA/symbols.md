# 统一电力系统标准符号表

本文件维护全项目推导、研究笔记、MATLAB 代码与论文稿件统一采用的 IEEE 电力系统标准符号。新增公式、变量或评价指标前先核对本表，修改符号定义或单位时同步更新 [derivation.md](derivation.md)、[EssOptionValue_note.md](../EssOptionValue_note.md) 与 [EssOptionValue_changelog.md](../EssOptionValue_changelog.md)。

## 一、使用规则

1. 支路电气量与节点电气量统一采用 IEEE Transactions on Power Systems 通用记号。支路有功潮流正方向定义为由首端母线 $i$ 流向末端母线 $j$。
2. 投资决策变量区分场景树节点当期新增投建量与沿祖先路径累加得到的可用容量状态量。
3. 运行层时间索引 $t \in \mathcal{T}$ 保持原始时间先后顺序，用于准确递推跨时段储能量 $E_{s,i,n,t}$。

## 二、集合与索引

| 符号 | 含义 | 类型 | 维度或范围 | 代码变量映射 | 备注 |
| --- | --- | --- | --- | --- | --- |
| $n \in \mathcal{N}$ | 场景树状态节点索引与全部状态节点集合 | 正整数集合 | $n = 1, \dots, |\mathcal{N}|$ | `nodeIdx`, `scenarioNodes` | 根节点固定为 $n = 1$ |
| $\mathcal{A}_n$ | 根节点 $1$ 至节点 $n$ 唯一路径上的全部祖先节点集合 | 集合 | $\mathcal{A}_n \subseteq \mathcal{N}$ | `ancestorNodes{n}` | 包含节点 $n$ 自身；计及一阶段建设工期滞后时取 $\mathcal{A}_n \setminus \{n\}$ |
| $\omega \in \Omega$ | 从根节点延伸至叶节点的场景路径索引与集合 | 正整数集合 | $\omega = 1, \dots, |\Omega|$ | `pathIdx`, `scenarioPaths` | 仅在对比路径式非预期性约束时使用 |
| $i, j \in \mathcal{B}$ | 电网母线索引与母线集合 | 正整数集合 | $i, j = 1, \dots, |\mathcal{B}|$ | `busIdx`, `buses` | 参考相角母线设 $\theta_{\text{ref},n,t} = 0$ |
| $ij \in \mathcal{L}_0$ | 既有已投运输电支路集合 | 有序母线对集合 | 按测试网架确定 | `existingBranches` | 并联多回支路附加回路编号区分 |
| $ij \in \mathcal{L}^+$ | 候选新建输电支路集合 | 有序母线对集合 | 按扩建规划方案集确定 | `candidateBranches` | 每条候选支路最多新建一次 |
| $g \in \mathcal{G}, \mathcal{G}_i$ | 常规发电机组索引、全网机组集合及接入母线 $i$ 的机组集合 | 正整数集合 | 按测试网架确定 | `genIdx`, `gensAtBus{i}` | 含燃气轮机等可控常规电源 |
| $s \in \mathcal{S}$ | 候选储能技术类别索引与集合 | 离散类别集合 | $\mathcal{S} = \{\text{BESS}, \text{LDES}\}$ | `storageTechs` | 区分短时锂离子电池与长时储能 |
| $t \in \mathcal{T}$ | 按原始时间先后顺序排列的运行小时索引与集合 | 正整数集合 | $t = 1, \dots, T$ | `timeIdx`, `horizonHours` | 严禁打乱原始时序次序 |

## 三、模型参数

| 符号 | 含义 | 类型 | 单位 | 代码变量映射 | 备注 |
| --- | --- | --- | --- | --- | --- |
| $\Delta t$ | 运行层离散时间步长 | 实数标量 | h | `dtHours` | 标准取值为 $1\text{ h}$ |
| $\pi_n$ | 场景树状态节点 $n$ 的无条件发生概率 | 实数参数 | 无量纲 | `nodeProb(n)` | 同一阶段全体节点概率之和等于 $1$ |
| $\delta_n$ | 节点 $n$ 所在规划阶段折算至基准年的现值折现因子 | 实数参数 | 无量纲 | `discountFactor(n)` | 由年折现率与阶段起始年份计算 |
| $\tau_n$ | 节点 $n$ 所在阶段内代表运行序列折算为全阶段累计运行成本的等效权重 | 实数参数 | 无量纲或年数 | `stageOperWeight(n)` | 连接代表序列运行支出与阶段总运行支出 |
| $C_{ij}^{\text{L}}$ | 候选输电支路 $ij \in \mathcal{L}^+$ 的单次新建固定投资成本 | 实数参数 | £ | `lineCapex(l)` | 算例汇总表可按百万英镑展示 |
| $c_s^{\text{P}}$ | 第 $s$ 类储能单位额定有功功率投资造价 | 实数参数 | £/MW | `essPowerCapex(s)` | 对应变流器、升压变及水轮透平功率部件 |
| $c_s^{\text{E}}$ | 第 $s$ 类储能单位额定能量容量投资造价 | 实数参数 | £/MWh | `essEnergyCapex(s)` | 对应电芯模组、储罐、盐穴或库容部件 |
| $c_g^{\text{gen}}$ | 常规机组 $g$ 的单位有功电量边际发电成本 | 实数参数 | £/MWh | `genMarginalCost(g)` | 反映燃料与碳排放边际支出 |
| $c^{\text{curt}}$ | 单位弃风电量惩罚成本 | 实数参数 | £/MWh | `windCurtailCost` | 对应可再生能源受阻重调度补偿单价 |
| $c^{\text{shed}}$ | 单位非自愿切负荷电量惩罚成本 | 实数参数 | £/MWh | `loadShedCost` | 对应失负荷价值 VoLL |
| $r_{ij}, x_{ij}$ | 输电支路 $ij$ 的串联电阻与串联电抗 | 实数参数 | p.u. | `branchR(l)`, `branchX(l)` | 标幺值统一归算至系统功率基准 $S_{\text{base}}$ |
| $\bar{P}_{ij}$ | 输电支路 $ij$ 的热稳定有功功率传输限额 | 实数参数 | MW | `branchFlowMax(l)` | 正反向对称限额 $[-\bar{P}_{ij}, \bar{P}_{ij}]$ |
| $M_{ij}$ | 候选新建支路 $ij$ 直流潮流方程线性化松弛常数 | 实数参数 | MW | `bigM(l)` | 按最大可行相角差除以 $x_{ij}$ 紧致取值 |
| $A_{i,ij}$ | 母线与输电支路关联矩阵元素 | 整数参数 | $\{-1, 0, +1\}$ | `busBranchIncidence` | 支路自母线 $i$ 流出取 $+1$，流入取 $-1$ |
| $\bar{P}_g^{\text{G}}$ | 常规机组 $g$ 的额定最大有功出力上限 | 实数参数 | MW | `genPMax(g)` | 常规机组发电出力上界 |
| $\bar{P}_{i,n,t}^{\text{W}}$ | 节点 $n$ 时刻 $t$ 母线 $i$ 的风电最大可用有功出力 | 实数参数 | MW | `windAvailMW(i,n,t)` | 由装机容量与小时级气象出力系数相乘给定 |
| $P_{i,n,t}^{\text{D}}$ | 节点 $n$ 时刻 $t$ 母线 $i$ 的有功负荷需求 | 实数参数 | MW | `loadDemandMW(i,n,t)` | 包含基准负荷与新增电气化负荷 |
| $D_s$ | 第 $s$ 类储能额定持续放电时长 | 实数参数 | h | `essDurationHours(s)` | 固定能量功率比模式下满足 $\Delta \bar{E}_{s,i,n} = D_s \Delta \bar{P}_{s,i,n}$ |
| $D^*$ | 无容量衰减假设下短时锂电池与长时储能单位功率综合造价相等的临界持续放电时长 | 实数导出量 | h | `crossoverDurationHours` | $D^* = \left(c_{\text{LDES}}^{\text{P}} - c_{\text{BESS}}^{\text{P}}\right) / \left(c_{\text{BESS}}^{\text{E}} - c_{\text{LDES}}^{\text{E}}\right)$ |
| $D_{\text{deg}}^*$ | 计入锂电池容量衰减补偿系数 $\rho_{\text{deg}}$ 后的有效造价交叉临界持续放电时长 | 实数导出量 | h | `degCrossoverDurationHours` | $D_{\text{deg}}^* = \left(c_{\text{LDES}}^{\text{P}} - c_{\text{BESS}}^{\text{P}}\right) / \left((1 + \rho_{\text{deg}}) c_{\text{BESS}}^{\text{E}} - c_{\text{LDES}}^{\text{E}}\right)$ |
| $\eta_s^{\text{ch}}, \eta_s^{\text{dis}}$ | 第 $s$ 类储能充电转换效率与放电转换效率 | 实数参数 | 无量纲 | `etaCharge(s)`, `etaDischarge(s)` | 取值区间 $(0, 1]$ |
| $H$ | 单次连续输电阻塞事件的持续小时数 | 正整数参数 | h | `congestionHours` | $H = t_2 - t_1 + 1$ |
| $\sigma_{\text{W}}, \sigma_{\text{D}}$ | 场景树中远期风电可用装机与尖峰负荷相对基准均值的波动幅度比例 | 实数参数 | 无量纲或 % | `sigmaWind`, `sigmaDemand` | 用于源荷双侧不确定性比重参数变化分析 |
| $d_{k,n}$ | 投资节点 $k \in \mathcal{A}_n$ 至当前状态节点 $n$ 经历的规划阶段间隔数 | 非负整数参数 | 阶段数 | `stageSpan(k,n)` | $k = n$ 时 $d_{n,n} = 0$ |
| $\gamma_s^{\text{cyc}}, \gamma_s^{\text{cal}}$ | 第 $s$ 类储能单位吞吐电量循环衰减系数与单阶段日历衰减率 | 实数参数 | 1/MWh、1/阶段 | `cycleDegradRate(s)`, `calDegradRate(s)` | 用于第 3.6 节容量衰减线性约束 |
| $\rho_{\text{deg}}$ | 规划期内维持锂电池目标可用能量容量所需的等效能量扩容或补建折算比例 | 非负实数导出量 | 无量纲 | `degEnergyCostMultiplier` | 无衰减时 $\rho_{\text{deg}} = 0$，存在衰减时 $\rho_{\text{deg}} > 0$ |
| $\bar{P}_i^{\text{bay}}$ | 母线或分区 $i$ 变电站升压间隔允许接入的最大储能总额定有功功率配额 | 实数参数 | MW | `maxBayStorageMW(i)` | 对应英国 NESO Gate 2 并网准入间隔容量上限 |
| $c_i^{\text{conn}}$ | 母线 $i$ 储能单位额定功率并网接入与年化过网费折现单价 | 实数参数 | £/MW | `busConnTariffCost(i)` | 反映英国南北差异化输电网络使用费与接入成本 |
| $\bar{P}_{\text{total}}^{\text{quota}}$ | 全网规划期内给定的储能并网总功率配额基准 | 实数参数 | MW | `totalStorageQuotaMW` | 用于集中最优选址与统一电价商业选址同规模对照 |

## 四、决策变量与状态变量

| 符号 | 含义 | 类型 | 维度或单位 | 代码变量映射 | 备注 |
| --- | --- | --- | --- | --- | --- |
| $u_{ij,n}^{\text{L}}$ | 节点 $n$ 当期是否核准新建候选支路 $ij \in \mathcal{L}^+$ | 二进制变量 | $\{0, 1\}$ | `uLineBuild` | 取 $1$ 表示当期新建，取 $0$ 表示不建 |
| $z_{ij,n}^{\text{L}}$ | 节点 $n$ 处候选支路 $ij \in \mathcal{L}^+$ 的累计可用投运状态 | 二进制状态量 | $\{0, 1\}$ | `zLineActive` | 沿祖先节点集合累加并受上界 $1$ 约束 |
| $\Delta \bar{P}_{s,i,n}$ | 节点 $n$ 在母线 $i$ 当期新增投建第 $s$ 类储能的额定有功功率 | 非负连续变量 | MW | `dEssPowerCap` | 模块化储能当期新增功率容量 |
| $\Delta \bar{E}_{s,i,n}$ | 节点 $n$ 在母线 $i$ 当期新增投建第 $s$ 类储能的额定能量容量 | 非负连续变量 | MWh | `dEssEnergyCap` | 模块化储能当期新增能量容量 |
| $\bar{P}_{s,i,n}$ | 节点 $n$ 在母线 $i$ 处第 $s$ 类储能的累计可用额定有功功率 | 非负连续状态量 | MW | `essPowerCapAvail` | 沿祖先路径累加新增装机功率 |
| $\bar{E}_{s,i,n}$ | 节点 $n$ 在母线 $i$ 处第 $s$ 类储能的累计可用额定能量容量 | 非负连续状态量 | MWh | `essEnergyCapAvail` | 计及容量退化时扣除历史循环与日历衰减量 |
| $P_{g,n,t}^{\text{G}}$ | 节点 $n$ 时刻 $t$ 常规机组 $g$ 的有功发电出力 | 非负连续变量 | MW | `pGen` | 受机组出力上限 $\bar{P}_g^{\text{G}}$ 约束 |
| $P_{i,n,t}^{\text{curt}}$ | 节点 $n$ 时刻 $t$ 母线 $i$ 的弃风有功功率 | 非负连续变量 | MW | `pWindCurtail` | 满足 $0 \le P_{i,n,t}^{\text{curt}} \le \bar{P}_{i,n,t}^{\text{W}}$ |
| $P_{i,n,t}^{\text{shed}}$ | 节点 $n$ 时刻 $t$ 母线 $i$ 的非自愿切负荷有功功率 | 非负连续变量 | MW | `pLoadShed` | 满足 $0 \le P_{i,n,t}^{\text{shed}} \le P_{i,n,t}^{\text{D}}$ |
| $P_{s,i,n,t}^{\text{ch}}, P_{s,i,n,t}^{\text{dis}}$ | 节点 $n$ 时刻 $t$ 母线 $i$ 第 $s$ 类储能的充电有功功率与放电有功功率 | 非负连续变量 | MW | `pEssCharge`, `pEssDischarge` | 分别受累计可用功率 $\bar{P}_{s,i,n}$ 约束 |
| $E_{s,i,n,t}$ | 节点 $n$ 时刻 $t$ 末母线 $i$ 第 $s$ 类储能的储能量 | 非负连续变量 | MWh | `eEssStored` | 满足 $0 \le E_{s,i,n,t} \le \bar{E}_{s,i,n}$ |
| $P_{ij,n,t}$ | 节点 $n$ 时刻 $t$ 输电支路 $ij$ 的有功潮流 | 连续实数变量 | MW | `pBranchFlow` | 由 $i$ 流向 $j$ 为正 |
| $\Delta P_{ij,t}$ | 无约束送电需求超出既有输电断面限额 $\bar{P}_{ij}$ 的有功过载功率 | 非负导出量 | MW | `overloadPowerMW` | 用于连续阻塞能量积分推导 |
| $V_{i,n,t}, \theta_{i,n,t}$ | 节点 $n$ 时刻 $t$ 母线 $i$ 的电压幅值与电压相角 | 连续实数变量 | p.u.、rad | `vMag`, `vAngle` | 直流潮流下设 $V_{i,n,t} \approx 1.0\text{ p.u.}$ |

## 五、目标函数与评价指标

| 符号 | 含义 | 单位 | 代码变量映射 |
| --- | --- | --- | --- |
| $C_n^{\text{inv}}$ | 场景树节点 $n$ 的当期输电新建与储能投建总投资成本 | £ | `nodeInvCost(n)` |
| $C_n^{\text{oper}}$ | 场景树节点 $n$ 代表运行序列内的发电、弃风与切负荷运行成本 | £ | `nodeOperCost(n)` |
| $J$ | 全场景树概率加权折现期望系统总成本目标函数值 | £ | `expectedTotalCost` |
| $J_{\text{stoch, no-ESS}}^*$ | 禁止新建储能即固定 $\Delta \bar{P}_{s,i,n} = 0$ 时的多阶段随机规划最优期望总成本 | £ | `optCostStochNoEss` |
| $J_{\text{stoch, with-ESS}}^*$ | 允许优化配置储能时的多阶段随机规划最优期望总成本 | £ | `optCostStochWithEss` |
| $J_{\text{det, no-ESS}}^*, J_{\text{det, with-ESS}}^*$ | 单一确定性平均预测路径下无储能与允许配置储能的最优系统总成本 | £ | `optCostDetNoEss`, `optCostDetWithEss` |
| $\text{OV}_{\text{ESS}}$ | 储能系统在多阶段不确定性扩建规划中的系统级期权价值，$\text{OV}_{\text{ESS}} = J_{\text{stoch, no-ESS}}^* - J_{\text{stoch, with-ESS}}^*$ | £ | `optionValueEss` |
| $J_{\text{central}}^*, J_{\text{market}}^*$ | 相同储能总规模下电网集中最优异构选址与统一电价南部短时电池自发选址的多阶段期望系统总成本 | £ | `optCostCentral`, `optCostMarketSiting` |
| $\text{OV}_{\text{central}}, \text{OV}_{\text{market}}$ | 集中最优异构选址与统一电价自发选址各自实现的系统期权价值 | £ | `ovCentral`, `ovMarketSiting` |
| $\eta_{\text{loss}}$ | 统一电价空间与时长选址偏差造成的系统期权价值流失率，$\eta_{\text{loss}} = (\text{OV}_{\text{central}} - \text{OV}_{\text{market}}) / \text{OV}_{\text{central}}$ | % | `ovLossRatioPct` |

## 六、常用缩写

| 缩写 | 英文全称 | 中文含义 | 首次出现位置 |
| --- | --- | --- | --- |
| EssOptionValue | Energy Storage System Option Value | 项目代码与工程目录统一简称 | `README.md` |
| ESS | Energy Storage System | 储能系统 | `EssOptionValue_note.md` |
| BESS | Battery Energy Storage System | 电池储能系统，本文中特指短时电化学锂离子电池储能 | `EssOptionValue_note.md` |
| LDES | Long-Duration Energy Storage | 长时储能，含抽水蓄能、压缩空气储能与液流电池等低边际能量造价技术 | `EssOptionValue_note.md` |
| TEP | Transmission Expansion Planning | 输电扩建规划 | `01_IDEA/story.md` |
| MILP | Mixed-Integer Linear Programming | 混合整数线性规划 | `01_IDEA/derivation.md` |
| OV | Option Value | 期权价值 | `01_IDEA/derivation.md` |
| VoLL | Value of Lost Load | 失负荷价值 | `01_IDEA/symbols.md` |
| NESO | National Energy System Operator | 英国国家能源系统运营商 | `EssOptionValue_note.md` |
| Ofgem | Office of Gas and Electricity Markets | 英国天然气和电力市场办公室 | `EssOptionValue_note.md` |

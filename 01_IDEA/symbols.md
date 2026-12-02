# 模型符号与单位

本表按 [derivation.md](derivation.md) 的方程出现次序登记集合、参数、决策变量与评价指标。交流母线电压相角以 rad 计，交流支路串联电抗归算至统一系统功率基准 $S_{\mathrm{base}}$，支路有功潮流以首端流向末端为正。储能充放电有功功率在电网交流侧计量，储能量与能量容量在设备内部计量。

## 一、集合、索引与时间结构

| 符号 | 定义 | 单位或条件 | MATLAB 变量名 |
| --- | --- | --- | --- |
| $n\in\mathcal N$，$p(n)$ | 场景树状态节点与父节点 | 根节点取 $1$，$p(1)=0$ 表示初始阶段之前 | `scenarioNodes`, `parentNode` |
| $\mathcal A_n$ | 根节点至节点 $n$ 的祖先路径节点集合 | 含节点 $n$ 自身 | `ancestorNodes` |
| $\mathcal K_n(L)$ | 祖先路径上已达到建设工期 $L$ 的开工节点集合 | $\{k\in\mathcal A_n\mid a_n-a_k\ge L\}$ | `commissionedAncestors` |
| $\mathcal K_n^{\mathrm{act}}(s)$ | 节点 $n$ 处已完成建设且处于设备经济寿命内的第 $s$ 类储能投运批次集合 | $\{k\in\mathcal K_n(L_s)\mid a_n+Y_n-(a_k+L_s)\le T_s^{\mathrm{life}}\}$ | `activeStorageCohorts` |
| $i,j\in\mathcal B$，$z(i)$ | 母线索引、母线集合及母线所属输电收费分区 | 每个连通交流子网指定一个参考母线 | `buses`, `tnuosZoneOfBus` |
| $\ell$ 或 $ij\in\mathcal L_0^{\mathrm{AC}},\mathcal L_+^{\mathrm{AC}}$ | 既有交流支路与候选新建交流支路集合 | 同路径多回并联支路独立编号并按序排列 | `existingAcBranches`, `candidateAcBranches` |
| $m\in\mathcal L_0^{\mathrm{DC}},\mathcal L_+^{\mathrm{DC}}$ | 既有可控高压直流联络线与候选新建高压直流通道集合 | 换流站有功功率可控 | `existingDcLinks`, `candidateDcLinks` |
| $\mathcal L_{\mathrm{B6}}$ | 组成英国苏格兰至英格兰 B6 跨区断面的交流支路集合 | 按 NESO 年度报告断面定义给定 | `b6InterfaceBranches` |
| $g\in\mathcal G,\mathcal G_i$ | 常规发电机组索引、全网机组集合及接入母线 $i$ 的机组集合 | 按网架输入给定 | `generators`, `gensAtBus` |
| $s\in\mathcal S$ | 储能技术类型索引与集合 | 涵盖短时锂离子电池 $\mathrm{BESS}$ 与长时储能 $\mathrm{LDES}$ | `storageTechs` |
| $b\in\mathcal B_{\mathrm{rep}}$，$t=1,\ldots,T_b$ | 按原始时间顺序排列的代表运行周或全年时序块及块内时段索引 | 单一时段步长 $\Delta t$ 以 h 计，$T=\sum_b\omega_b T_b\Delta t=8760\text{ h}$ | `repBlocks`, `blockHours`, `dtHours` |
| $a_n,Y_n,Y_{\mathrm{hor}}$ | 节点 $n$ 所属阶段起始年份、阶段持续年数与总规划期年数 | 年，$a_1=0$，采用匹配建设工期的不等长阶段划分 | `stageStartYear`, `stageYears`, `horizonYears` |
| $L_\ell^{\mathrm L},L_s$ | 候选输电工程与第 $s$ 类储能的建设工期 | 年，非负 | `lineLeadYears`, `storageLeadYears` |
| $T_\ell^{\mathrm L},T_s^{\mathrm{life}}$ | 输电工程经济寿命与第 $s$ 类储能功率变换及电站本体经济寿命 | 年，正数 | `lineLifeYears`, `storageLifeYears` |

## 二、概率、折现、造价与网络参数

| 符号 | 定义 | 单位或条件 | MATLAB 变量名 |
| --- | --- | --- | --- |
| $q_{n\mid p(n)},\pi_n$ | 父节点至子节点的条件转移概率与节点无条件发生概率 | 无量纲，$\pi_1=1$，同阶段节点概率和等于 $1$ | `transitionProb`, `nodeProb` |
| $r,\delta_n,W_n$ | 年实际社会折现率、阶段初现值因子与阶段内各运行年年末折现因子之和 | 无量纲，$\delta_n=(1+r)^{-a_n}$，$W_n=\sum_{y=1}^{Y_n}(1+r)^{-(a_n+y)}$ | `discountRate`, `discountFactor`, `operationDiscountWeight` |
| $\omega_b$ | 代表时序块 $b$ 在单个代表年内的重复权重 | 无量纲，完整 8760 h 序列取 $|\mathcal B_{\mathrm{rep}}|=1,\omega_1=1$ | `blockAnnualWeight` |
| $C_\ell^{\mathrm L},c_s^{\mathrm{Pch}},c_s^{\mathrm{Pdis}},c_s^{\mathrm E},c_s^{\mathrm{aug}}$ | 候选输电工程资本支出、储能充电功率单价、放电功率单价、初始内部能量单价与电芯补装单价 | £、£/MW、£/MW、£/MWh、£/MWh；对称变流器记 $c_s^{\mathrm P}=c_s^{\mathrm{Pch}}+c_s^{\mathrm{Pdis}}$ | `lineCapex`, `essChargePowerCapex`, `essDischargePowerCapex`, `essEnergyCapex`, `essAugEnergyCapex` |
| $c_\ell^{\mathrm{LFOM}},c_s^{\mathrm{PFOM}}$ | 输电工程年固定运维费用与储能单位功率年固定运维费用 | £/年、£/(MW·年) | `lineFixedOm`, `essFixedOmPerMW` |
| $A_\ell^{\mathrm L},a_s^{\mathrm P},a_s^{\mathrm E}$ | 计及建设期资金时间价值与固定运维后的输电工程年化费用、储能单位功率年化费用与单位能量年化费用 | £/年、£/(MW·年)、£/(MWh·年) | `lineAnnualCost`, `essPowerAnnualCost`, `essEnergyAnnualCost` |
| $c_g^{\mathrm{gen}},c_s^{\mathrm{thr}},c^{\mathrm{curt}},c^{\mathrm{shed}}$ | 常规机组发电边际成本、储能交流侧单位吞吐变动运维费、弃风附加惩罚系数与切负荷单位成本 | £/MWh；纯资源成本基准取 $c^{\mathrm{curt}}=0,c_s^{\mathrm{thr}}>0$ | `genMarginalCost`, `essThroughputCost`, `windCurtailCost`, `loadShedCost` |
| $x_{ij},S_{\mathrm{base}},b_{ij}$ | 交流支路标幺串联电抗、系统功率基准与有功潮流相角系数 | p.u.、MVA、MW/rad，$b_{ij}=S_{\mathrm{base}}/x_{ij}$ | `branchX`, `baseMVA`, `branchFlowPerRad` |
| $\bar P_\ell,\bar F_{\mathrm{B6},n},A_{i,\ell}$ | 支路有功功率限额、节点 $n$ 处 B6 断面安全输电能力限值与母线支路关联矩阵元素 | MW、MW、无量纲 | `branchFlowMax`, `b6TransferLimitMW`, `busBranchIncidence` |
| $\underline\Theta_{ij},\overline\Theta_{ij},M_{ij}^-,M_{ij}^+$ | 候选交流支路未投运时的两端相角差下界、上界及正负向大 $M$ 常数 | rad、rad、MW、MW | `angleDiffLower`, `angleDiffUpper`, `bigMMinus`, `bigMPlus` |
| $\mathbf X,\varphi_{\ell,i},\varphi'_{\ell,i}$ | 参考母线降阶节点电抗矩阵、扩建前与候选支路投运后的支路对母线功率转移分布因子 | rad/MW、无量纲、无量纲 | `reducedReactanceMatrix`, `ptdfBase`, `ptdfExpanded` |
| $\bar P_g^{\mathrm G},\bar P_{i,n,b,t}^{\mathrm W},P_{i,n,b,t}^{\mathrm D}$ | 常规机组有功出力上限、风电可用有功功率与母线有功负荷需求 | MW | `genPMax`, `windAvailMW`, `loadDemandMW` |
| $\eta_s^{\mathrm{ch}},\eta_s^{\mathrm{dis}},\eta_s^{\mathrm{rt}}$ | 充电效率、放电效率与往返效率 | $(0,1]$，$\eta_s^{\mathrm{rt}}=\eta_s^{\mathrm{ch}}\eta_s^{\mathrm{dis}}$ | `etaCharge`, `etaDischarge`, `etaRoundTrip` |
| $\underline D_s,\overline D_s$ | 按额定交流放电功率定义的持续放电时长下界与上界 | h | `storageDurationMin`, `storageDurationMax` |
| $\gamma_s^{\mathrm{cal}},\gamma_s^{\mathrm{cyc}},\varepsilon_s^{\mathrm{EoL}}$ | 按批次原始能量容量计的年日历衰减率、单位内部等效吞吐电量循环衰减系数与退役健康度下限比例 | 年$^{-1}$、MWh/MWh、$(0,1)$，锂电池典型取 $\varepsilon_{\mathrm{BESS}}^{\mathrm{EoL}}=0.80$ | `calDegradRate`, `cycleDegradRate`, `eolRetentionFloor` |
| $H,H_{\mathrm{abs}}^*,H_{\mathrm{sup}}^*$ | 单次连续受阻事件时长、送端消纳过剩风电临界时长与受端顶峰保供临界时长 | h | `congestionHours`, `crossoverAbsorbHours`, `crossoverSupplyHours` |
| $\sigma_{\mathrm W},\sigma_{\mathrm D}$ | 固定期望均值下场景树末期风电装机与峰值负荷相对基准均值的条件标准差比例 | 无量纲 | `sigmaWind`, `sigmaDemand` |
| $\bar P_i^{\mathrm{bay}},\tau_{z(i)}^{\mathrm{TNUoS}},c_i^{\mathrm{conn}}$ | 母线或分区储能并网功率配额上限、输电网络使用费年费率与单位新增功率一次性并网工程费 | MW、£/(MW·年)、£/MW | `maxBayStorageMW`, `tnuosAnnualRatePerMW`, `connCapexPerMW` |

## 三、决策变量与运行状态变量

| 符号 | 定义 | 单位或范围 | MATLAB 变量名 |
| --- | --- | --- | --- |
| $u_{\ell,n}^{\mathrm L},z_{\ell,n}^{\mathrm L}$ | 候选交流或直流支路 $\ell$ 在节点 $n$ 的开工二进制决策与在运状态 | $\{0,1\}$ | `uLineBuild`, `zLineActive` |
| $\Delta\bar P_{s,i,n},\Delta\bar E_{s,i,n}$ | 节点 $n$ 决定开工的新增储能额定交流功率与原始内部能量容量 | MW、MWh，连续非负 | `dEssPowerCap`, `dEssEnergyCap` |
| $\Delta\bar E_{s,i,k,n}^{\mathrm{aug}}$ | 节点 $n$ 阶段初对在役批次 $k$ 实施的站内电芯补装能量容量 | MWh，连续非负 | `dEssAugEnergyCap` |
| $\bar P_{s,i,n}$ | 节点 $n$ 处处于经济寿命内的在运储能额定交流功率总和 | MW | `essPowerCapAvail` |
| $\bar E_{s,i,k,n}^{\mathrm{beg}},\bar E_{s,i,k,n}^{\mathrm{end}},\bar E_{s,i,n}$ | 在役批次 $k$ 在阶段初、阶段末的剩余内部能量容量及阶段运行采用的站级可用能量容量 | MWh | `essCohortEnergyBeg`, `essCohortEnergyEnd`, `essEnergyCapAvail` |
| $Q_{s,i,k,n},Q_{s,i,n}$ | 在役批次 $k$ 在阶段 $n$ 承担的内部等效吞吐电量与站级总内部等效吞吐电量 | MWh | `essCohortThroughput`, `essStageThroughput` |
| $P_{s,i,n,b,t}^{\mathrm{ch}},P_{s,i,n,b,t}^{\mathrm{dis}},E_{s,i,n,b,t}$ | 储能交流侧充电有功功率、放电有功功率与时段末内部储能量 | MW、MW、MWh | `pEssCharge`, `pEssDischarge`, `eEssStored` |
| $P_{g,n,b,t}^{\mathrm G},P_{i,n,b,t}^{\mathrm{curt}},P_{i,n,b,t}^{\mathrm{shed}}$ | 常规机组有功出力、风电弃风有功功率与非自愿切负荷功率 | MW | `pGen`, `pWindCurtail`, `pLoadShed` |
| $P_{\ell,n,b,t},\theta_{i,n,b,t}$ | 交流或直流支路有功潮流与交流母线电压相角 | MW、rad | `pBranchFlow`, `vAngle` |

## 四、目标函数、对偶乘子与期权评价指标

| 符号 | 定义 | 单位 |
| --- | --- | --- |
| $\lambda_{i,n,b,t},\lambda_{n,b,t}^{\mathrm{uncon}},\mu_{\ell,n,b,t}$ | 受限网络母线有功平衡对偶乘子、忽略内部支路限额的单母线出清统一电价与受限支路潮流上限影子价格 | £/MWh |
| $C_n^{\mathrm{cap}},C_n^{\mathrm{oper}},C_n^{\mathrm{aug}},J$ | 节点 $n$ 在运资产年化资本与固定运维费用、代表年运行费用、阶段初电芯补装支出及全场景树折现期望系统总成本 | £/年、£/年、£、£ |
| $C_n^{\mathrm{tar}},C_n^{\mathrm{conn}}$ | 商业选址子问题中的代表年输电网络使用费总额与阶段初新增并网工程支出 | £/年、£ |
| $J_{\mathrm{stoch,no-ESS}}^*,J_{\mathrm{stoch,with-ESS}}^*,\mathrm{OV}_{\mathrm{ESS}}$ | 同一场景树下禁止新增储能的最优期望总成本、允许新增储能的最优期望总成本及储能系统期权价值 | £ |
| $J_{\mathrm{central}}^*,J_{\mathrm{M1}}^*,J_{\mathrm{M2}}^*$ | 集中协同规划最优总成本、纯商业统一电价自由技术选址回代总成本与叠加长时储能保底及分区配额后的回代总成本 | £ |
| $\Delta\mathrm{OV}_{\mathrm{loss}},\eta_{\mathrm{loss}}$ | 商业选址方案相对集中规划最优方案的系统总成本增量及期权价值损失比例 | £、% |

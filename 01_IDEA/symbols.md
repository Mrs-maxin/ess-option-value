# 模型符号与单位

符号按 [推导](derivation.md) 的模型使用顺序登记。母线电压相角以 rad 计，交流支路电抗归算至同一系统功率基准，支路潮流以首端至末端为正。储能有功功率在交流侧计量，能量在设备内部计量。以下变量名供后续 MATLAB 实现使用。

## 一、集合、索引和时间

| 符号 | 定义 | 单位或条件 | MATLAB 变量名 |
| --- | --- | --- | --- |
| $n\in\mathcal N$，$p(n)$ | 场景树节点与其父节点 | 根节点为 1，$p(1)=0$ 指根节点之前 | `scenarioNodes`, `parentNode` |
| $\mathcal A_n$ | 从根节点至 $n$ 的路径节点集合 | 含 $n$ | `ancestorNodes` |
| $\mathcal K_n(L)$ | 路径上达到建设工期 $L$ 的开工节点 | $k\in\mathcal A_n,\ a_n-a_k\ge L$ | `commissionedAncestors` |
| $i,j\in\mathcal B$ | 母线与母线集合 | 既有交流网连通时选一个参考母线 | `buses` |
| $\ell$ 或 $ij$，$\mathcal L_0,\mathcal L^+$ | 支路编号、既有与候选支路集合 | 每回并联线路独立编号，交流与直流支路分别标记 | `existingBranches`, `candidateBranches` |
| $g\in\mathcal G,\mathcal G_i$ | 常规发电机组及母线机组集合 | 按网架数据给定 | `gensAtBus` |
| $s\in\mathcal S$ | 储能技术索引与集合 | 依算例包括锂离子电池、长时储能等 | `storageTechs` |
| $t=1,\ldots,T$，$\Delta t$ | 代表年运行时段与步长 | 步长以 h 计。$t=0$ 表示序列初始状态 | `horizonHours`, `dtHours` |
| $a_n,Y_n$ | 节点阶段起始年份距基准的整年数及阶段长度 | 年。$a_1=0$。基础模型的代表年运行重复 $Y_n$ 次 | `stageStartYear`, `stageYears` |
| $L_{ij}^{\mathrm L},L_s$ | 候选支路和储能技术建设工期 | 年，非负 | `lineLeadYears`, `storageLeadYears` |

## 二、概率、造价与运行参数

| 符号 | 定义 | 单位或条件 | MATLAB 变量名 |
| --- | --- | --- | --- |
| $q_{n\mid p(n)},\pi_n$ | 子节点条件概率与无条件节点概率 | 无量纲，$\pi_1=1$ | `transitionProb`, `nodeProb` |
| $r,\delta_n,W_n$ | 年实际折现率、阶段初投资折现因子、阶段内各年运行折现因子之和 | 无量纲。$W_n=\sum_{y=1}^{Y_n}(1+r)^{-(a_n+y)}$ | `discountRate`, `discountFactor`, `operationDiscountWeight` |
| $C_{ij}^{\mathrm L},c_s^{\mathrm P},c_s^{\mathrm E}$ | 候选线路投资、储能单位额定功率与单位内部能量容量造价 | £、£/MW、£/MWh | `lineCapex`, `essPowerCapex`, `essEnergyCapex` |
| $c_g^{\mathrm{gen}},c^{\mathrm{curt}},c^{\mathrm{shed}}$ | 发电边际费用、单位弃风费用及切负荷费用 | £/MWh。按目标函数费用范围标定 | `genMarginalCost`, `windCurtailCost`, `loadShedCost` |
| $x_{ij},S_{\mathrm{base}},b_{ij}$ | 交流支路串联电抗、系统功率基准和直流潮流系数 | p.u.、MVA、MW/rad。数值上 $b_{ij}=S_{\mathrm{base}}/x_{ij}$ | `branchX`, `baseMVA`, `branchFlowPerRad` |
| $\bar P_{ij},A_{i,\ell}$ | 有功传输限额、母线与支路关联矩阵元素 | MW、无量纲。流出为 $+1$，流入为 $-1$ | `branchFlowMax`, `busBranchIncidence` |
| $\underline\Theta_{ij},\overline\Theta_{ij},M_{ij}^-,M_{ij}^+$ | 候选交流支路未投运时的相角差下、上界与残差两侧大 M 常数 | rad、rad、MW、MW | `angleDiffLower`, `angleDiffUpper`, `bigMMinus`, `bigMPlus` |
| $\bar P_g^{\mathrm G},\bar P_{i,n,t}^{\mathrm W},P_{i,n,t}^{\mathrm D}$ | 常规机组最大有功出力、风电可用有功出力、有功负荷需求 | MW | `genPMax`, `windAvailMW`, `loadDemandMW` |
| $\eta_s^{\mathrm{ch}},\eta_s^{\mathrm{dis}}$ | 充电效率、放电效率 | $(0,1]$ | `etaCharge`, `etaDischarge` |
| $\underline D_s,\overline D_s$ | 新增储能按额定交流输出功率计算的持续放电时长范围 | h。固定时长时上下界相同 | `storageDurationMin`, `storageDurationMax` |
| $D,D^*,D_{\mathrm{deg}}^*$ | 内部能量容量与交流额定功率之比、用初始造价及含补装支出的交叉比值 | h。交流持续放电时长为 $\eta_s^{\mathrm{dis}}D$ | `energyPowerRatio`, `crossoverDurationHours`, `degCrossoverDurationHours` |
| $\gamma_s^{\mathrm{cal}},\gamma_s^{\mathrm{cyc}}$ | 按原始容量计的日历年衰减率、每单位内部吞吐电量对应的循环容量衰减 | 年$^{-1}$、MWh 容量损失/MWh 吞吐电量。两者非负 | `calDegradRate`, `cycleDegradRate` |
| $\rho_{\mathrm{deg}}$ | 造价比较中补装能量费用现值相对初始能量造价的比例 | 无量纲，非负 | `degEnergyCostMultiplier` |
| $\mathcal I,H,\Delta P_{ij,t}$ | 连续阻塞时段集合、持续时间和需由储能处理的超出断面能力的功率 | $H=\lvert\mathcal I\rvert\Delta t$，h。功率以 MW 计 | `congestionHours`, `overloadPowerMW` |
| $\sigma_{\mathrm W},\sigma_{\mathrm D}$ | 风电装机和负荷情景相对各自基准的波动幅度 | 无量纲 | `sigmaWind`, `sigmaDemand` |
| $U_i,\bar P_i^{\mathrm{bay}}$ | 充放电状态约束的有限功率界、母线或分区容量情景的接入上限 | MW | `storagePowerUpper`, `maxBayStorageMW` |

## 三、决策与状态

| 符号 | 定义 | 单位或范围 | MATLAB 变量名 |
| --- | --- | --- | --- |
| $u_{ij,n}^{\mathrm L},z_{ij,n}^{\mathrm L}$ | 线路是否于节点 $n$ 开工、该阶段是否投运 | $\{0,1\}$ | `uLineBuild`, `zLineActive` |
| $\Delta\bar P_{s,i,n},\Delta\bar E_{s,i,n}$ | 当期决定开工的新增额定功率和额定内部能量容量 | MW、MWh | `dEssPowerCap`, `dEssEnergyCap` |
| $\bar P_{s,i,n},N_{s,i,n}$ | 累计已投运额定功率、已投运各批次原始内部能量容量之和 | MW、MWh | `essPowerCapAvail`, `essNominalEnergyOnline` |
| $\bar E_{s,i,n}^{\mathrm{beg}},\bar E_{s,i,n}^{\mathrm{end}},\bar E_{s,i,n}$ | 阶段初和阶段末可用能量容量及运行采用的容量上限 | MWh。$\bar E_{s,i,n}=\bar E_{s,i,n}^{\mathrm{end}}$ | `essEnergyCapStart`, `essEnergyCapEnd`, `essEnergyCapAvail` |
| $P_{s,i,n,t}^{\mathrm{ch}},P_{s,i,n,t}^{\mathrm{dis}},h_{s,i,n,t}$ | 交流侧充电、放电有功功率及充电状态 | MW、MW、$\{0,1\}$ | `pEssCharge`, `pEssDischarge`, `essChargeMode` |
| $E_{s,i,n,t},Q_{s,i,n}$ | 时段末储能量、全阶段内部等效吞吐电量 | MWh。$E_{s,i,n,0}$ 为代表年初储能量 | `eEssStored`, `essStageThroughput` |
| $P_{g,n,t}^{\mathrm G},P_{i,n,t}^{\mathrm{curt}},P_{i,n,t}^{\mathrm{shed}}$ | 发电、弃风和非自愿切负荷功率 | MW | `pGen`, `pWindCurtail`, `pLoadShed` |
| $P_{\ell,n,t},\theta_{i,n,t}$ | 支路有功潮流、母线相角 | MW、rad | `pBranchFlow`, `vAngle` |

## 四、目标函数和比较指标

| 符号 | 定义 | 单位 |
| --- | --- | --- |
| $\lambda_{n,t}$ | 商业配置采用的全国统一批发电价 | £/MWh |
| $C_n^{\mathrm{stor}},C_n^{\mathrm{conn}},C_n^{\mathrm{tar}}$ | 商业配置的阶段初储能和并网支出及代表年输电使用费 | £ |
| $C_n^{\mathrm{inv}}, C_n^{\mathrm{oper}},J$ | 阶段初投资、代表年运行成本、折现期望系统总成本 | £ |
| $J_{\mathrm{stoch,no-ESS}}^*,J_{\mathrm{stoch,with-ESS}}^*$ | 同一场景树下禁止、允许新增储能时的最优总成本 | £ |
| $\mathrm{OV}_{\mathrm{ESS}}$ | 禁止新增与允许新增储能的最优总成本差 | £ |
| $J_{\mathrm{central}}^*,J_{\mathrm{market}}^*$ | 同一储能总功率规模及投运时点下集中最优配置和固定商业选址评估所得总成本 | £ |
| $\mathrm{OV}_{\mathrm{central}},\mathrm{OV}_{\mathrm{market}}$ | 共同无新增储能基准成本与对应方案总成本之差 | £，强制配置时可为负 |
| $\Delta\mathrm{OV}_{\mathrm{loss}},\eta_{\mathrm{loss}}$ | 固定商业选址与集中最优的总成本差，以及该差值相对集中方案期权价值的比例 | £、%。相对差值在 $\mathrm{OV}_{\mathrm{central}}>0$ 时定义 |

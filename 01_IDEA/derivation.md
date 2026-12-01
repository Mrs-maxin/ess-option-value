# 数学模型与机理推导

## 一、关键符号摘要

全部符号、单位、取值范围与代码变量映射统一登记于 [symbols.md](symbols.md)。下表列出本文件推导直接调用的核心符号。

| 符号 | 含义 | 类型 | 单位 | 代码变量 |
| --- | --- | --- | --- | --- |
| $n \in \mathcal{N}, \mathcal{A}_n$ | 场景树状态节点与根节点至节点 $n$ 的祖先节点集合 | 集合索引 | 无量纲 | `scenarioNodes`, `ancestorNodes` |
| $u_{ij,n}^{\text{L}}, z_{ij,n}^{\text{L}}$ | 候选输电支路 $ij$ 当期新建二进制决策与累计已投运状态 | 整数变量 | $\{0, 1\}$ | `uLineBuild`, `zLineActive` |
| $\Delta \bar{P}_{s,i,n}, \Delta \bar{E}_{s,i,n}$ | 母线 $i$ 当期新增第 $s$ 类储能额定功率与额定能量容量 | 连续变量 | MW、MWh | `dEssPowerCap`, `dEssEnergyCap` |
| $P_{ij,n,t}, \theta_{i,n,t}$ | 支路 $ij$ 有功潮流与母线 $i$ 电压相角 | 连续变量 | MW、rad | `pBranchFlow`, `vAngle` |
| $P_{s,i,n,t}^{\text{ch}}, P_{s,i,n,t}^{\text{dis}}, E_{s,i,n,t}$ | 储能充电有功功率、放电有功功率与时段末储能量 | 连续变量 | MW、MW、MWh | `pEssCharge`, `pEssDischarge`, `eEssStored` |
| $J, \text{OV}_{\text{ESS}}$ | 全场景树折现期望系统总成本与储能系统期权价值 | 评价指标 | £ | `expectedTotalCost`, `optionValueEss` |

---

## 二、基本建模假设

| 编号 | 假设内容 | 使用位置 | 建模前提与适用边界 | 证据状态 |
| --- | --- | --- | --- | --- |
| A1 | 高压主干输电网采用直流潮流方程计算支路有功潮流 | 潮流约束方程 | 高压架空输电线路串联电抗远大于串联电阻 $x_{ij} \gg r_{ij}$，母线电压幅值接近 $1.0\text{ p.u.}$，支路两端电压相角差较小满足 $\sin(\theta_i - \theta_j) \approx \theta_i - \theta_j$；不适用于低电抗电阻比配电馈线或电压崩溃校核 | 已由理论推导支持 |
| A2 | 多年期风电装机与尖峰负荷增长不确定性离散化为有限阶段场景树，各节点转移概率已知 | 目标函数与状态转移 | 规划周期按五年或阶段节点离散化，同阶段未分叉前所有后续路径共享同一父节点状态，满足非预期性条件 | 已由理论推导支持 |
| A3 | 输电线路新建投资具有不可逆性与离散整回投建特性，可计入整阶段建设工期滞后；模块化储能功率与能量容量可按连续非负增量分期扩建 | 投资状态累积方程 | 主干架空线与海底直流工程存在单回最小建设规模与五至八年核准施工周期；电化学电池模组单站规模相对主干电网输送容量可连续调节且一年内建成投运 | 已由理论推导支持 |
| A4 | 运行层小时索引 $t \in \mathcal{T}$ 保持原始时间先后顺序，禁止采用打乱时序的负荷持续曲线 | 储能量跨时段递推方程 | 跨多小时乃至跨日阻塞下储能量触顶或见底时刻依赖连续充放电积分次序 | 已由理论推导支持 |
| A5 | 同一储能技术 $s$ 的新增投资成本由单位功率单价 $c_s^{\text{P}}$ 与单位能量单价 $c_s^{\text{E}}$ 线性叠加构成 | 投资成本与临界时长推导 | 短时锂离子电池满足低功率单价与高能量单价，抽水蓄能、压缩空气或液流电池等长时储能满足高功率单价与低能量单价，满足 $c_{\text{LDES}}^{\text{P}} > c_{\text{BESS}}^{\text{P}}$ 且 $c_{\text{BESS}}^{\text{E}} > c_{\text{LDES}}^{\text{E}}$ | 已由理论推导支持 |
| A6 | 集中式电网规划者以全系统投资成本、常规发电燃料成本、弃风惩罚与切负荷惩罚的折现期望总和最小为目标 | 基准规划与期权评估 | 对应社会福利最大化或全系统成本最小化基准；私人商业选址偏差由忽略支路限额的选址子模型生成并回代评估 | 已由理论推导支持 |

---

## 三、核心模型与机理推导

### 3.1 场景树节点式紧凑表达与非预期性条件

在多阶段随机扩建规划中，规划者在任一当前阶段做出建线与配储决策时未知未来不确定性落入哪一条具体分支。若沿用场景路径索引 $\omega \in \Omega$ 为每条路径单独定义第 1 阶段建线变量 $u_{ij,1,\omega}^{\text{L}}$，必须在模型中附加显式非预期性等式约束 $u_{ij,1,\omega_1}^{\text{L}} = u_{ij,1,\omega_2}^{\text{L}}$，防止优化求解器针对不同未来分支提前做出相异的当期决策。

本研究采用 IEEE Transactions on Power Systems 通用的场景树节点式紧凑表达。对场景树中每一个分叉状态点赋予唯一节点索引 $n \in \mathcal{N}$，根节点记为 $n = 1$。每个状态节点 $n$ 仅定义唯一一组当期新增投建变量 $u_{ij,n}^{\text{L}}$、$\Delta \bar{P}_{s,i,n}$ 与 $\Delta \bar{E}_{s,i,n}$。从根节点 $1$ 沿唯一树路径到达节点 $n$ 所经过的全部节点集合记为祖先集合 $\mathcal{A}_n$ 且包含节点 $n$ 自身。所有从父节点分叉出的子节点共享同一个父节点投资变量，无需额外书写非预期性等式即可在变量定义层面严格阻止超前预知未来信息。

### 3.2 节点式多阶段随机输储协同扩建标准方程组

#### 1. 目标函数

最小化整棵场景树全部状态节点的概率加权折现投资支出与等效阶段运行支出之和。

$$\min J = \sum_{n \in \mathcal{N}} \pi_n \delta_n \left( C_n^{\text{inv}} + \tau_n C_n^{\text{oper}} \right)$$

$$C_n^{\text{inv}} = \sum_{ij \in \mathcal{L}^+} C_{ij}^{\text{L}} u_{ij,n}^{\text{L}} + \sum_{i \in \mathcal{B}} \sum_{s \in \mathcal{S}} \left( c_s^{\text{P}} \Delta \bar{P}_{s,i,n} + c_s^{\text{E}} \Delta \bar{E}_{s,i,n} \right)$$

$$C_n^{\text{oper}} = \sum_{t \in \mathcal{T}} \left( \sum_{g \in \mathcal{G}} c_g^{\text{gen}} P_{g,n,t}^{\text{G}} + \sum_{i \in \mathcal{B}} c^{\text{curt}} P_{i,n,t}^{\text{curt}} + \sum_{i \in \mathcal{B}} c^{\text{shed}} P_{i,n,t}^{\text{shed}} \right) \Delta t$$

#### 2. 投资状态累积、不可逆性与建设工期滞后约束

任意状态节点 $n$ 处可投入运行的候选支路状态与储能额定容量由祖先集合 $\mathcal{A}_n$ 内的历次新增投建量累加确定。

$$z_{ij,n}^{\text{L}} = \sum_{k \in \mathcal{A}_n} u_{ij,k}^{\text{L}}, \quad z_{ij,n}^{\text{L}} \le 1, \quad u_{ij,n}^{\text{L}} \in \{0, 1\}, \quad \forall n \in \mathcal{N}, \, \forall ij \in \mathcal{L}^+$$

$$\bar{P}_{s,i,n} = \sum_{k \in \mathcal{A}_n} \Delta \bar{P}_{s,i,k}, \quad \bar{E}_{s,i,n} = \sum_{k \in \mathcal{A}_n} \Delta \bar{E}_{s,i,k}, \quad \forall n \in \mathcal{N}, \, \forall i \in \mathcal{B}, \, \forall s \in \mathcal{S}$$

$$\Delta \bar{P}_{s,i,n} \ge 0, \quad \Delta \bar{E}_{s,i,n} = D_s \Delta \bar{P}_{s,i,n}, \quad \forall n \in \mathcal{N}, \, \forall i \in \mathcal{B}, \, \forall s \in \mathcal{S}$$

当评估自由优化功率能量配比方案时，放宽固定时长等式 $\Delta \bar{E}_{s,i,n} = D_s \Delta \bar{P}_{s,i,n}$ 为独立非负变量或允许持续时长区间下限约束。由于 $u_{ij,k}^{\text{L}} \in \{0, 1\}$ 且 $\Delta \bar{P}_{s,i,k} \ge 0$，任意上游节点建成的线路与储能容量在全部下游子节点中保持非减，数学上准确表征资产不可逆性。若输电线路存在一个规划阶段的建设工期滞后而模块化储能当期建成投运，仅需将候选支路状态方程的求和索引集合替换为不含当前节点的祖先集合 $\mathcal{A}_n \setminus \{n\}$。

$$z_{ij,n}^{\text{L}} = \sum_{k \in \mathcal{A}_n \setminus \{n\}} u_{ij,k}^{\text{L}}, \quad \forall n \in \mathcal{N}, \, \forall ij \in \mathcal{L}^+$$

#### 3. 母线有功功率平衡与候选支路大 $M$ 直流潮流约束

对任意节点 $n \in \mathcal{N}$、母线 $i \in \mathcal{B}$ 与时刻 $t \in \mathcal{T}$，常规机组出力、风电实际消纳有功功率与异构储能净放电功率之和减去流出该母线的支路有功潮流，等于扣除切负荷后的实际供电有功负荷。

$$\sum_{g \in \mathcal{G}_i} P_{g,n,t}^{\text{G}} + \left( \bar{P}_{i,n,t}^{\text{W}} - P_{i,n,t}^{\text{curt}} \right) + \sum_{s \in \mathcal{S}} \left( P_{s,i,n,t}^{\text{dis}} - P_{s,i,n,t}^{\text{ch}} \right) - \sum_{ij \in \mathcal{L}_0 \cup \mathcal{L}^+} A_{i,ij} P_{ij,n,t} = P_{i,n,t}^{\text{D}} - P_{i,n,t}^{\text{shed}}$$

$$0 \le P_{g,n,t}^{\text{G}} \le \bar{P}_g^{\text{G}}, \quad 0 \le P_{i,n,t}^{\text{curt}} \le \bar{P}_{i,n,t}^{\text{W}}, \quad 0 \le P_{i,n,t}^{\text{shed}} \le P_{i,n,t}^{\text{D}}$$

既有输电支路 $ij \in \mathcal{L}_0$ 直接服从直流潮流相角差方程与热稳定有功功率限额。

$$P_{ij,n,t} = \frac{\theta_{i,n,t} - \theta_{j,n,t}}{x_{ij}}, \quad -\bar{P}_{ij} \le P_{ij,n,t} \le \bar{P}_{ij}, \quad \forall ij \in \mathcal{L}_0$$

候选新建支路 $ij \in \mathcal{L}^+$ 若直接写成双线性乘积 $P_{ij,n,t} = z_{ij,n}^{\text{L}} (\theta_{i,n,t} - \theta_{j,n,t}) / x_{ij}$ 会引入整数变量与连续相角变量的非线性乘积项；若不加松弛直接保留等式并仅将潮流上下界设为 $\pm z_{ij,n}^{\text{L}} \bar{P}_{ij}$，则当支路未建即 $z_{ij,n}^{\text{L}} = 0$ 时会由 $P_{ij,n,t} = 0$ 错误强制未连通母线相角相等 $\theta_{i,n,t} = \theta_{j,n,t}$。引入大 $M_{ij}$ 常数将双线性切换关系精确等价转化为线性不等式组。

$$-M_{ij} \left( 1 - z_{ij,n}^{\text{L}} \right) \le P_{ij,n,t} - \frac{\theta_{i,n,t} - \theta_{j,n,t}}{x_{ij}} \le M_{ij} \left( 1 - z_{ij,n}^{\text{L}} \right), \quad \forall ij \in \mathcal{L}^+$$

$$-z_{ij,n}^{\text{L}} \bar{P}_{ij} \le P_{ij,n,t} \le z_{ij,n}^{\text{L}} \bar{P}_{ij}, \quad \forall ij \in \mathcal{L}^+$$

当 $z_{ij,n}^{\text{L}} = 1$ 时，$1 - z_{ij,n}^{\text{L}} = 0$，上式恢复直流潮流等式并开放传输限额 $\bar{P}_{ij}$；当 $z_{ij,n}^{\text{L}} = 0$ 时，支路潮流固定为 $P_{ij,n,t} = 0$，同时松弛区间 $[-M_{ij}, M_{ij}]$ 解除两端母线相角差耦合。

#### 4. 储能有功限值与按原始时序递推的储能量守恒约束

$$0 \le P_{s,i,n,t}^{\text{ch}} \le \bar{P}_{s,i,n}, \quad 0 \le P_{s,i,n,t}^{\text{dis}} \le \bar{P}_{s,i,n}, \quad \forall s \in \mathcal{S}, \, \forall i \in \mathcal{B}, \, \forall n \in \mathcal{N}, \, \forall t \in \mathcal{T}$$

$$E_{s,i,n,t} = E_{s,i,n,t-1} + \left( \eta_s^{\text{ch}} P_{s,i,n,t}^{\text{ch}} - \frac{1}{\eta_s^{\text{dis}}} P_{s,i,n,t}^{\text{dis}} \right) \Delta t$$

$$0 \le E_{s,i,n,t} \le \bar{E}_{s,i,n}, \quad E_{s,i,n,0} = E_{s,i,n,T}$$

---

### 3.3 系统级技术期权价值定义与非负性推导

依据 Konstantelos 与 Strbac 在 IEEE Transactions on Power Systems 中确立的系统级柔性技术评估准则，保持场景树概率参数、网络拓扑与源荷时序完全一致，分别求解以下两个优化问题。

1. 禁止新建储能基准问题。附加线性约束 $\Delta \bar{P}_{s,i,n} = 0, \, \Delta \bar{E}_{s,i,n} = 0, \, \forall s, i, n$，系统仅能通过新建候选输电支路或承受弃风与切负荷应对源荷演化，记全局最优目标函数值为 $J_{\text{stoch, no-ESS}}^*$。
2. 允许配置储能规划问题。放开 $\Delta \bar{P}_{s,i,n} \ge 0, \, \Delta \bar{E}_{s,i,n} \ge 0$，允许规划者在任意场景树节点按需投建储能以推迟或替代输电新建工程，记全局最优目标函数值为 $J_{\text{stoch, with-ESS}}^*$。

储能系统在不确定性电网扩建中的期权价值定义为两项最优期望系统总成本之差。

$$\text{OV}_{\text{ESS}} = J_{\text{stoch, no-ESS}}^* - J_{\text{stoch, with-ESS}}^*$$

禁止配置储能问题的任意可行解均构成允许配置储能问题的可行解，最小化问题放宽可行域后最优值单调不增，恒有 $J_{\text{stoch, with-ESS}}^* \le J_{\text{stoch, no-ESS}}^*$，从而 $\text{OV}_{\text{ESS}} \ge 0$ 恒成立。当确定性平均预测路径模型给出零配储即 $J_{\text{det, no-ESS}}^* - J_{\text{det, with-ESS}}^* = 0$ 而多阶段随机模型给出 $\text{OV}_{\text{ESS}} > 0$ 时，差额全部来源于利用第 1 阶段模块化储能消除近期瓶颈并规避第 2 阶段低增长分支下不可逆输电投资搁浅的等待期权收益。

上述正延缓期权价值的产生依赖至少满足以下两项工程边界条件之一。

1. 第 1 阶段近期输电断面已出现过载弃风或保供缺口，同时第 2 阶段及后续源荷增长幅度存在高低分叉不确定性。
2. 不可逆输电扩建工程相对模块化储能存在至少一个决策阶段的建设工期滞后，迫使无储能基准方案在不确定性揭晓前提前决策建线。

---

### 3.4 断面连续阻塞积分约束与异构储能造价交叉临界时长推导

考察送端母线 $i$ 向受端母线 $j$ 送电的既有输电断面，热稳定有功限额为 $\bar{P}_{ij}$。设在连续阻塞时段 $t \in \{t_1, \dots, t_2\}$ 共 $H = t_2 - t_1 + 1$ 小时内，无约束送电需求持续超出 $\bar{P}_{ij}$，记时刻 $t$ 的有功过载功率为 $\Delta P_{ij,t} > 0$。

连续阻塞期间输电支路始终满载运行于 $P_{ij,t} = \bar{P}_{ij}$，送端储能无空余输电通道向受端放电腾空储能量，只能单向连续充电。若第 1 阶段不新建候选输电线路即 $z_{ij,1}^{\text{L}} = 0$，依靠送端母线 $i$ 配置额定功率 $\bar{P}_s$、持续放电时长 $D_s = \bar{E}_s / \bar{P}_s$ 的储能完全吸收该次阻塞过剩风电，必须同时满足尖峰功率上界与单次连续阻塞电量积分上界。

$$\bar{P}_s \ge \max_{t \in \{t_1, \dots, t_2\}} \Delta P_{ij,t}$$

$$\bar{E}_s = D_s \bar{P}_s \ge \eta_s^{\text{ch}} \sum_{t = t_1}^{t_2} \Delta P_{ij,t} \Delta t$$

若储能在受端母线 $j$ 顶峰放电替代跨断面受电以消除切负荷，则对应能量积分条件写为下式。

$$\bar{E}_s = D_s \bar{P}_s \ge \frac{1}{\eta_s^{\text{dis}}} \sum_{t = t_1}^{t_2} \Delta P_{ij,t} \Delta t$$

将 $\Delta \bar{E}_{s,i,n} = D_s \Delta \bar{P}_{s,i,n}$ 代入单节点新增储能投资函数，得到单位额定有功功率综合投资造价随持续放电时长 $D$ 变化的线性表达式。

$$\frac{C_{s,n}^{\text{inv}}}{\Delta \bar{P}_{s,n}} = c_s^{\text{P}} + c_s^{\text{E}} D$$

短时锂离子电池 BESS 与长时储能 LDES 满足 $c_{\text{LDES}}^{\text{P}} > c_{\text{BESS}}^{\text{P}}$ 且 $c_{\text{BESS}}^{\text{E}} > c_{\text{LDES}}^{\text{E}}$。令两类储能单位功率综合投资造价相等，解得造价交叉临界持续放电时长 $D^*$。

$$c_{\text{BESS}}^{\text{P}} + c_{\text{BESS}}^{\text{E}} D^* = c_{\text{LDES}}^{\text{P}} + c_{\text{LDES}}^{\text{E}} D^* \implies D^* = \frac{c_{\text{LDES}}^{\text{P}} - c_{\text{BESS}}^{\text{P}}}{c_{\text{BESS}}^{\text{E}} - c_{\text{LDES}}^{\text{E}}}$$

为核验上述功率与能量双重约束对期权价值的控制作用，设定两节点两阶段校核算例参数如下表所示，取 $\eta_s^{\text{ch}} = \eta_s^{\text{dis}} = 1$，$\delta_n = 1$。

| 参数名称 | 符号 | 取值与单位 | 备注 |
| --- | --- | --- | --- |
| 候选支路新建固定投资 | $C_{ij}^{\text{L}}$ | 160 百万英镑 | 建成后所在阶段及后续阻塞成本降为 0 |
| 第 1 阶段近期断面阻塞损失与尖峰过载 | $\tau_1 C_1^{\text{oper}}, \Delta P_{ij}^{\text{peak}}$ | 90 百万英镑、200 MW | 保持总阻塞损失与尖峰过载功率恒定 |
| 第 2 阶段高低增长分支概率与阻塞损失 | $\pi_2, \pi_3$ | 各为 0.5；高分支 500 百万英镑，低分支 0 百万英镑 | 确定性平均阻塞损失为 250 百万英镑 |
| 短时锂电池功率与能量造价 | $c_{\text{BESS}}^{\text{P}}, c_{\text{BESS}}^{\text{E}}$ | 0.06 百万英镑/MW、0.06 百万英镑/MWh | 电芯模组边际能量成本较高 |
| 长时储能功率与能量造价 | $c_{\text{LDES}}^{\text{P}}, c_{\text{LDES}}^{\text{E}}$ | 0.20 百万英镑/MW、0.015 百万英镑/MWh | 临界交叉时长 $D^* = (0.20 - 0.06)/(0.06 - 0.015) = 3.11\text{ h}$ |

无储能条件下，第 1 阶段直接建线总成本为 160 百万英镑，等待至第 2 阶段按需建线期望总成本为 $90 + 0.5 \times 160 = 170$ 百万英镑，故 $J_{\text{stoch, no-ESS}}^* = 160$ 百万英镑；确定性平均路径下两类储能最优配置量均为零。改变单次连续阻塞小时数 $H$ 后的全局最优结果对比如下表。

| 连续阻塞工况 | 单次过载积分电量 | 仅允许锂电池最优期望总成本与期权价值 | 仅允许长时储能最优期望总成本与期权价值 | 联合优化技术选型结果 |
| --- | --- | --- | --- | --- |
| 日内短时尖峰阻塞，$H = 2\text{ h} < D^*$ | 400 MWh | 投建 200 MW / 400 MWh 耗资 36 百万英镑，$J^* = 116$ 百万英镑，$\text{OV}_{\text{BESS}} = 44$ 百万英镑 | 投建 200 MW / 400 MWh 耗资 46 百万英镑，$J^* = 126$ 百万英镑，$\text{OV}_{\text{LDES}} = 34$ 百万英镑 | 选用 $2\text{ h}$ 锂离子电池推迟建线 |
| 北海连续强风阻塞，$H = 8\text{ h} > D^*$ | 1600 MWh | 任意功率能量组合下单位 MWh 造价 0.0675 百万英镑高于单位 MWh 减损收益 0.05625 百万英镑，最优投建量为 0，$J^* = 160$ 百万英镑，$\text{OV}_{\text{BESS}} = 0$ 百万英镑 | 投建 200 MW / 1600 MWh 耗资 64 百万英镑，$J^* = 144$ 百万英镑，$\text{OV}_{\text{LDES}} = 16$ 百万英镑 | 锂电池退出最优解，选用 $8\text{ h}$ 长时储能推迟建线 |

---

### 3.5 送受端选址非对称关系、源荷不确定性比重与环网相角耦合

在受限输电支路 $ij$ 两端，送端母线 $i$ 部署储能仅能在 $P_{ij,n,t} = \bar{P}_{ij}$ 阻塞期通过 $P_{s,i,n,t}^{\text{ch}} > 0$ 削减本地弃风 $P_{i,n,t}^{\text{curt}}$，待非阻塞时段 $P_{ij,n,t} < \bar{P}_{ij}$ 再经输电线外送；当受端晚高峰负荷上升且支路已满载向南送电时，送端放电功率受支路上限 $\bar{P}_{ij}$ 阻隔无法抵达母线 $j$ 削减切负荷 $P_{j,n,t}^{\text{shed}}$。反之，受端母线 $j$ 部署储能可在低负荷非阻塞时段提前蓄能并在尖峰时段本地放电消除 $P_{j,n,t}^{\text{shed}}$，在送端连续强风满载外送期间则无法越过满载支路额外消纳母线 $i$ 的过剩风电。

记场景树中北部风电可用出力分支相对基准均值的波动幅度为 $\sigma_{\text{W}}$，南部负荷分支相对基准均值的波动幅度为 $\sigma_{\text{D}}$。当 $\sigma_{\text{W}} \gg \sigma_{\text{D}}$ 时，场景树高惩罚分支由连续强风弃风主导，最优期权配置向送端母线长时储能集中；当 $\sigma_{\text{D}} \gg \sigma_{\text{W}}$ 时，高惩罚分支由受端尖峰失负荷主导，最优期权配置向受端母线短中时储能集中；两者量级相当时形成南北异构组合配置。

进一步扩展至含并联通道的多节点环网时，并联支路有功潮流受基尔霍夫电压定律对应的节点相角差方程耦合。

$$P_{ij,n,t} = \frac{\theta_{i,n,t} - \theta_{j,n,t}}{x_{ij}}, \quad \forall ij \in \mathcal{L}_0$$

电抗较小或额定限额较低的支路率先达到 $\bar{P}_{ij}$ 时，相角差被约束，致使同断面并联大容量支路无法继续增加送电功率。在相角转移分布因子高灵敏度母线配置储能调节净注入有功功率，可重分配环路相角差并释放并联支路剩余传输容量。

---

### 3.6 输电建设工期滞后与电池容量衰减线性耦合推导

#### 1. 建设工期不对称与在建过渡期期权关系

新建 400 kV 架空输电线路与海底高压直流通道通常需要五至八年审批与施工周期，对应多阶段场景树中滞后一个完整规划阶段方可投运；模块化电池与部分长时储能系统可在一年至两年内建成并于当期阶段投入运行。

在节点式场景树中，候选输电支路投运状态 $z_{ij,n}^{\text{L}}$ 仅对不含当前节点 $n$ 的上游祖先集合 $\mathcal{A}_n \setminus \{n\}$ 求和，储能可用功率容量 $\bar{P}_{s,i,n}$ 则包含当期节点 $n$ 新增投建量。

$$z_{ij,n}^{\text{L}} = \sum_{k \in \mathcal{A}_n \setminus \{n\}} u_{ij,k}^{\text{L}}, \quad \bar{P}_{s,i,n} = \sum_{k \in \mathcal{A}_n} \Delta \bar{P}_{s,i,k}$$

上述求和时间域差集使根节点的线路投建满足 $z_{ij,1}^{\text{L}} = 0$。即便第 1 阶段尚无断面过载，无储能基准为了在第 2 阶段高增长分支获得可用线路 $z_{ij,2}^{\text{L}} = 1$，仍可能被迫在不确定性明朗前的根节点提前令 $u_{ij,1}^{\text{L}} = 1$；而配置模块化储能的规划者可在第 1 阶段零支出等待，或在确认进入高增长分支节点 $n = 2$ 后同步启动线路建设 $u_{ij,2}^{\text{L}} = 1$ 并当期投建模块化储能承担五年施工期内的过渡消纳任务。

#### 2. 日历与吞吐电量耦合线性容量衰减方程

电化学锂离子电池在电芯固体电解质界面膜生长与电极活性物质损耗作用下，同时经历随服役年限累积的日历容量衰减与随充放电深度累积的循环容量衰减。原始雨流计数法包含非凸极值识别运算，无法直接嵌入大规模混合整数线性规划求取全局最优解。参照 Qiu 等人 2017 年 IEEE TPWRS 与 Xu 等人 2018 年 IEEE TSG 的线性化退化建模思路，将节点 $n$ 处第 $s$ 类储能的实际可用能量容量上限 $\bar{E}_{s,i,n}$ 表示为历史新增能量容量的日历保持项减去上游祖先节点累计吞吐电量造成的循环损耗项。

$$\bar{E}_{s,i,n} = \sum_{k \in \mathcal{A}_n} \left( 1 - \gamma_s^{\text{cal}} d_{k,n} \right) \Delta \bar{E}_{s,i,k} - \sum_{k \in \mathcal{A}_n \setminus \{n\}} \gamma_s^{\text{cyc}} \tau_k \sum_{t \in \mathcal{T}} \frac{1}{2} \left( \eta_s^{\text{ch}} P_{s,i,k,t}^{\text{ch}} + \frac{1}{\eta_s^{\text{dis}}} P_{s,i,k,t}^{\text{dis}} \right) \Delta t, \quad \bar{E}_{s,i,n} \ge 0$$

其中 $d_{k,n}$ 为投资节点 $k$ 至当前节点 $n$ 跨越的阶段间隔数。短时锂离子电池满足 $\gamma_{\text{BESS}}^{\text{cal}} > 0, \, \gamma_{\text{BESS}}^{\text{cyc}} > 0$，上游阶段调用电池消纳阻塞电量越频繁，下游阶段剩余可用能量上限 $\bar{E}_{\text{BESS},i,n}$ 下降越多；抽水蓄能、压缩空气及全钒液流电池等长时储能的水库、盐穴与电解液储罐能量介质在规划期内近似满足 $\gamma_{\text{LDES}}^{\text{cal}} \approx 0, \, \gamma_{\text{LDES}}^{\text{cyc}} \approx 0$。

#### 3. 容量衰减导致的有效临界交叉时长左移与三阶段算例校核

记多阶段延缓建线窗口内，为补偿锂电池容量衰减以维持等效可用能量规模所需的折现补建或初始超配能量成本比例为 $\rho_{\text{deg}} > 0$，锂电池单位额定功率的全周期等效造价上升为 $c_{\text{BESS}}^{\text{P}} + (1 + \rho_{\text{deg}}) c_{\text{BESS}}^{\text{E}} D$。令其与零衰减长时储能造价相等，导出计及退化后的有效临界持续放电时长 $D_{\text{deg}}^*$。

$$D_{\text{deg}}^* = \frac{c_{\text{LDES}}^{\text{P}} - c_{\text{BESS}}^{\text{P}}}{(1 + \rho_{\text{deg}}) c_{\text{BESS}}^{\text{E}} - c_{\text{LDES}}^{\text{E}}} < D^*$$

沿用第 3.4 节造价参数 $c_{\text{BESS}}^{\text{P}} = 0.06$ 百万英镑/MW、$c_{\text{BESS}}^{\text{E}} = 0.06$ 百万英镑/MWh、$c_{\text{LDES}}^{\text{P}} = 0.20$ 百万英镑/MW、$c_{\text{LDES}}^{\text{E}} = 0.015$ 百万英镑/MWh，当折现能量补建比例 $\rho_{\text{deg}} = 0.30$ 时，有效临界时长由无退化时的 $D^* = 3.11\text{ h}$ 左移缩减至 $D_{\text{deg}}^* = 2.22\text{ h}$。

在三阶段五节点场景树上校核连续 $H = 3\text{ h}$、尖峰过载 $\Delta P_{ij}^{\text{peak}} = 200\text{ MW}$、单次过载积分电量 $600\text{ MWh}$ 工况。第 1 阶段根节点 $n = 1$ 阻塞损失为 75 百万英镑；第 2 阶段分叉为概率 0.5 的高增长路径节点 $n = 2$ 与概率 0.5 的低增长路径节点 $n = 3$，其中 $n = 2$ 阻塞损失为 80 百万英镑并延续至第 3 阶段节点 $n = 4$ 产生 300 百万英镑重度阻塞，低增长路径第 2、3 阶段阻塞均为 0。新建输电线路投资 $C_{ij}^{\text{L}} = 140$ 百万英镑且存在 1 个阶段建设工期滞后；锂电池经第 1 阶段五年高频循环后进入第 2 阶段可用能量容量衰减 $30\%$ 即缩减 $180\text{ MWh}$，长时储能可用容量保持恒定。全局最优结果对比如下表。

| 评估模型与技术方案 | 第 1 阶段决策 | 第 2 阶段高增长节点 $n = 2$ 决策与运行后果 | 全树期望总成本 | 系统期权价值 |
| --- | --- | --- | --- | --- |
| 无储能随机规划基准 | 不建线，承受 75 百万英镑阻塞 | 启动建线 $u_{ij,2}^{\text{L}} = 1$ 耗资 140 百万英镑，施工滞后期内承受 80 百万英镑阻塞，第 3 阶段线路投运消除后续阻塞 | $75 + 0.5 \times (80 + 140) = 185$ 百万英镑 | 基准值 0 |
| 忽略退化模型配置 $3\text{ h}$ 锂电池 | 投建 200 MW / 600 MWh 锂电池耗资 48 百万英镑，消除第 1 阶段阻塞 | 误判第 2 阶段仍具 600 MWh 容量可全额消除施工期阻塞，同步启动建线 $u_{ij,2}^{\text{L}} = 1$ | 账面预期 $48 + 70 = 118$ 百万英镑 | 高估为 67 百万英镑 |
| 忽略退化方案在真实衰减下的实际结果 | 投建 200 MW / 600 MWh 锂电池耗资 48 百万英镑 | 第 2 阶段可用容量降至 420 MWh，若不补建承受 24 百万英镑残余阻塞，若补建 180 MWh 电芯另支 10.8 百万英镑，同步建线耗资 140 百万英镑 | 无补建 130 百万英镑；最优补电芯 123.4 百万英镑；整机补建 125.2 百万英镑 | 实际降至 55 至 61.6 百万英镑 |
| 计及退化模型配置 $3\text{ h}$ 零衰减长时储能 | 投建 200 MW / 600 MWh 长时储能耗资 49 百万英镑，消除第 1 阶段阻塞 | 第 2 阶段维持 600 MWh 满容量消除全部 80 百万英镑施工期阻塞，同步启动建线 $u_{ij,2}^{\text{L}} = 1$ | $49 + 0.5 \times 140 = 119$ 百万英镑 | 真实实现 66 百万英镑，优于全部锂电池方案 |

---

### 3.7 英国电网并网配额约束与统一电价选址错位期权流失量化

#### 1. B6 输电断面平衡市场双重重调度成本与海底直流工期映射

英国苏格兰送端母线 $i$ 至英格兰受端母线 $j$ 的 B6 主干输电断面热稳定输送限额约为 $3.6\text{ GW}$ 至 $6.3\text{ GW}$，候选 Eastern Green Link 海底高压直流扩建单回容量 $2\text{ GW}$ 且建设周期达五至八年。当北部风电可用有功功率超出断面限额时，系统同时发生北部弃风补偿支出 $c^{\text{curt}} P_{i,n,t}^{\text{curt}}$ 与南部燃气机组顶峰替代发电支出 $c_g^{\text{gen}} P_{g,n,t}^{\text{G}}$，运行成本函数 $C_n^{\text{oper}}$ 在母线有功平衡约束下直接累加上述双端重调度总支出。

#### 2. Gate 2 变电站稀缺并网间隔配额与长时储能 8 小时保底门槛

对应英国 NESO Gate 2 并网改革中的变电站升压间隔容量限制，在各母线或区域施加累计接入储能额定有功功率上限 $\bar{P}_i^{\text{bay}}$；对应英国政府与 Ofgem 于 2025 年 3 月确立的长时储能收益上下限保底准入标准，将候选长时储能持续放电时长下限设为 $D_{\text{LDES}} \ge 8\text{ h}$。

$$\sum_{s \in \mathcal{S}} \bar{P}_{s,i,n} \le \bar{P}_i^{\text{bay}}, \quad \forall i \in \mathcal{B}, \, \forall n \in \mathcal{N}$$

$$\Delta \bar{E}_{\text{LDES},i,n} \ge 8 \Delta \bar{P}_{\text{LDES},i,n}, \quad \forall i \in \mathcal{B}, \, \forall n \in \mathcal{N}$$

当北部送端母线间隔上限 $\bar{P}_i^{\text{bay}}$ 紧张且被短时锂离子电池先行占满时，长时储能可用并网空间受挤压，跨多小时风电阻塞下的系统期权价值随之下降。

#### 3. 全国统一电价商业选址生成方法与期权价值流失率指标

为避免人为武断指定商业储能位置并免除复杂的双层发电商竞价博弈，模型采用两步无阻塞市场选址加受限网架回代评估方法由优化子问题求解生成统一电价方案，并在英国实证算例中与 NESO 公开并网队列统计比例交叉对照。

1. **电网集中最优异构规划问题**。保留全部支路热稳定有功限额 $\bar{P}_{ij}$，允许优化器在全网母线与短长时储能间自由配置，求得最优期望系统总成本 $J_{\text{central}}^*$，对应最大可实现期权价值 $\text{OV}_{\text{central}} = J_{\text{stoch, no-ESS}}^* - J_{\text{central}}^*$。
2. **统一电价商业选址两步评估问题**。第一步模拟英国日前全国单一出清电价忽略网架内部阻塞的制度特征，放宽支路有功限额约束将其简化为全网单母线功率平衡选址子模型，计入英国北高南低的母线并网与输电网络使用费单价 $c_i^{\text{conn}}$，由优化器直接求出商业选址解 $\left(\Delta \bar{P}_{s,i,n}^{\text{mkt}}, \Delta \bar{E}_{s,i,n}^{\text{mkt}}\right)$；第二步将该选址解固定代入恢复全部支路热稳定限额 $\bar{P}_{ij}$ 与直流潮流方程的受限电网扩建模型，求取电网实际承担的建线与重调度期望总成本 $J_{\text{market}}^*$，得到实际保留的系统期权价值 $\text{OV}_{\text{market}} = J_{\text{stoch, no-ESS}}^* - J_{\text{market}}^*$。

由于第二步固定的选址方案属于集中最优规划可行域内的特定可行解，恒有 $J_{\text{market}}^* \ge J_{\text{central}}^*$。定义空间与时长选址偏差造成的系统期权价值流失额 $\Delta \text{OV}_{\text{loss}}$ 与期权价值流失率 $\eta_{\text{loss}}$ 如下。

$$\Delta \text{OV}_{\text{loss}} = \text{OV}_{\text{central}} - \text{OV}_{\text{market}} = J_{\text{market}}^* - J_{\text{central}}^* \ge 0, \quad \eta_{\text{loss}} = \frac{\text{OV}_{\text{central}} - \text{OV}_{\text{market}}}{\text{OV}_{\text{central}}} \times 100\%$$

---

## 四、模型变换记录

| 步骤 | 原始形式 | 变换后形式 | 使用原因 | 对结论的影响 |
| --- | --- | --- | --- | --- |
| S1 | 交流最优潮流非线性三角函数方程 | 直流潮流线性相角差方程 $P_{ij,n,t} = (\theta_{i,n,t} - \theta_{j,n,t}) / x_{ij}$ | 保证多阶段多场景含离散建线决策的扩建规划问题保持凸线性子结构并可求得全局最优解 | 忽略支路有功网损与无功电压约束，结论限定于高压主干输电网有功容量扩建评估 |
| S2 | 候选支路状态与相角差双线性乘积 $P_{ij,n,t} = z_{ij,n}^{\text{L}} (\theta_{i,n,t} - \theta_{j,n,t}) / x_{ij}$ | 大 $M_{ij}$ 线性不等式松弛组 | 消除 0-1 变量与连续电压相角变量的非线性乘积项，转化为标准 MILP | 选取不小于网络最大可行相角差对应潮流的 $M_{ij}$ 时与原双线性逻辑严格等价，无松弛误差 |
| S3 | 基于场景路径 $\omega \in \Omega$ 的重复决策变量与显式非预期性等式 | 基于场景树状态节点 $n \in \mathcal{N}$ 与祖先集合 $\mathcal{A}_n$ 的紧凑变量结构 | 缩减早期阶段冗余决策变量与等式约束数量，同时通过替换 $\mathcal{A}_n \setminus \{n\}$ 直接表达建设工期滞后 | 与路径式非预期性模型数学等价，缩减 MILP 约束矩阵规模 |

---

## 五、与代码的对应关系

| 推导对象 | 代码位置 | 说明 |
| --- | --- | --- |
| 项目级汇总入口 | `EssOptionValue.m` | 读取 `02_PAPER/01_storage_option_value/config/case_list.json` 并串联运行登记算例 |
| 基准算例入口 | `EssOptionValue_case33bw.m` | 当前为模板预置入口，后续替换为两节点与三节点环网多阶段输储扩建算例 |
| 扩展算例入口 | `EssOptionValue_case123.m` | 当前为模板预置入口，后续替换为多节点环网及英国南北简化主网算例 |
| 多阶段随机 MILP 模型与期权指标 | `+EssOptionValue_core/` | 待实现场景树构建、直流潮流与储能递推矩阵组装、Gurobi 求解及 $\text{OV}_{\text{ESS}}$ 计算 |
| 确定性规划与固定时长对比基准 | `+EssOptionValue_sota/` | 待实现确定性平均路径规划、仅允许单一短时锂电池规划及商业自发选址固定方案评估 |
| IO、流程与白底图表导出工具 | `+EssOptionValue_utils/` | 模板内置工作流跟踪、`run_manifest.json` 写出与 IEEE 标准白底绘图工具 |

---

## 六、推导复核记录

| 项目 | 当前记录 |
| --- | --- |
| 公式变量与代码变量的对应关系 | 已在 `01_IDEA/symbols.md` 建立全部集合、参数、变量和指标到 MATLAB 变量名的映射关系，待编写 `+EssOptionValue_core/` 函数时逐一落实 |
| 近似或松弛对结论的影响 | 大 $M_{ij}$ 线性化在 $M_{ij}$ 上界合法时为精确等价变换；直流潮流忽略有功损耗与电压幅值偏移，适用于高压跨区输电有功阻塞评估 |
| 与对比方法共享的假设 | 本文异构储能随机规划模型与无储能基准、单一短时锂电基准、确定性平均路径基准共享完全相同的网络参数、造价参数、小时级源荷曲线和求解器最优间隙容差 |
| 审稿复现时需要追溯的入口和结果 | 算例代码实现后由 `EssOptionValue("01_storage_option_value")` 统一生成 `result/01_storage_option_value/<case>/run_manifest.json` 与正式图表证据包 |

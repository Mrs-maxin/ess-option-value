# 多阶段随机输电与异构储能协同扩建模型及理论推导

## 一、研究对象与符号

本模型在多阶段源荷不确定性场景树上协同优化候选交流输电线路与高压直流联络线的开工时点，以及各母线短时锂离子电池和长时储能的额定功率、能量容量与中期电芯补装规模。运行层按保留时间先后顺序的小时级序列计算支路有功潮流、内部储能量递推、常规机组顶替出力、弃风有功功率与非自愿切负荷。全部集合、参数与变量单位见 [symbols.md](symbols.md)，研究目的与范围边界见 [story.md](story.md)。

## 二、建模条件与适用范围

| 编号 | 模型采用的条件 | 对物理计算与结果解释的影响 |
| --- | --- | --- |
| A1 | 高压交流主干网采用无损直流潮流方程，可控高压直流联络线按两端换流站有功注入与通道限额独立建模，跨区关键断面施加故障后安全输电能力上限。 | 准确表征主干环网基尔霍夫电压相角耦合与并联支路有功分流；英国苏格兰至英格兰 B6 断面限值直接引用 NESO 按安全与质量标准核定的故障后输电能力，不另行展开故障后预防与校正控制迭代。 |
| A2 | 多年期风电装机与电气化负荷增长离散化为不等长多阶段场景树，阶段边界与储能及输电工程建设工期匹配。 | 共享同一历史路径的场景引用同一组节点决策变量，严格满足非预期性；快速部署锂电池、中等工期长时储能与长工期输电工程在不同阶段投运生效。 |
| A3 | 输电工程与储能电站本体按计及建设期资金时间价值的等额年化资本费用及年固定运维费用在役计费，阶段初电芯补装按现值计费。 | 在有限规划期内自动等价于在投运时点计入资本现值并扣除规划期末按经济折旧计算的剩余寿命残值，消除 40 年寿命输电线路与 15 年寿命锂电池之间的期末截断偏差。 |
| A4 | 两母线与中等规模环网采用完整 8760 h 连续时序；大规模主干电网采用包含多日连续强风受阻周与冬季连续静风严寒周的多周连续代表时序块并连接块首末储能量。 | 完整保留跨多小时乃至跨日连续阻塞期间的储能量单向累积边界，避免负荷持续曲线或独立单日循环等式高估短时储能调节能力。 |
| A5 | 纯资源成本基准下风电弃风本身燃料成本取零，北部受阻弃风引起的全系统代价由南部常规火电机组顶替发电成本与切负荷惩罚自然体现，储能计入微小正值单位吞吐变动运维费。 | 消除英国平衡市场风电补贴转移支付与火电报价的重复计费，并在不引入任何逐小时充放电二进制变量的前提下保证大多数运行点自动满足充放电互补。 |
| A6 | 储能分投运批次跟踪日历老化与循环吞吐容量损失，在变流器寿命期内施加退役健康度下限 $\varepsilon_s^{\mathrm{EoL}}$，允许通过站内补装电芯恢复能量容量。 | 阻止模型将锂电池免费消耗至零剩余容量，消除已耗尽历史批次对后续新装电芯的跨批次误扣，保持运行子问题与主问题的线性规划可解性。 |

## 三、多阶段随机协同扩建规划模型

### 3.1 不等长场景树与非预期性表示

设场景树根节点为 $1$，非根节点 $n\in\mathcal N\setminus\{1\}$ 的唯一父节点为 $p(n)$，从根节点至节点 $n$ 的有序路径集合记为 $\mathcal A_n$ 且包含 $n$。给定父节点条件下转入子节点 $n$ 的条件概率为 $q_{n\mid p(n)}$，根节点无条件概率 $\pi_1=1$，其余节点满足

$$\pi_n=\pi_{p(n)}q_{n\mid p(n)},\qquad \sum_{n:p(n)=k}q_{n\mid k}=1.$$

节点 $n$ 所属规划阶段在距基准时点第 $a_n$ 年年初开启，持续 $Y_n$ 个整年，总规划期长度为 $Y_{\mathrm{hor}}$ 年。为准确区分零至 1 年工期的模块化锂离子电池、2 年工期的压缩空气或液流长时储能以及 5 年以上工期的跨区 400 kV 架空线与海底高压直流工程，模型采用不等长阶段划分，例如取 $[0,2)$、$[2,5)$、$[5,10)$ 与 $[10,20)$ 年或 $[0,5)$、$[5,10)$ 与 $[10,25)$ 年，并将末阶段设为不新开长工期工程的在运结算阶段。按节点定义决策变量即可隐式施加非预期性约束，参照 [R001、R004](../03_REFERENCE/Powerlit相关论文本地地址.md)。

给定固定期望均值下的场景树分支，定义风电装机与峰值负荷在末期阶段 $e_{\max}$ 相对各自期望均值的无量纲不确定性波动幅度为

$$\sigma_{\mathrm W}=\frac{1}{\mu_{\mathrm W}}\sqrt{\sum_{n\in\mathcal N_{e_{\max}}}\pi_n\bigl(\bar P_n^{\mathrm{W,cap}}-\mu_{\mathrm W}\bigr)^2},\qquad
\sigma_{\mathrm D}=\frac{1}{\mu_{\mathrm D}}\sqrt{\sum_{n\in\mathcal N_{e_{\max}}}\pi_n\bigl(\bar P_n^{\mathrm{D,peak}}-\mu_{\mathrm D}\bigr)^2},$$

其中 $\mu_{\mathrm W}=\sum_{n\in\mathcal N_{e_{\max}}}\pi_n\bar P_n^{\mathrm{W,cap}}$ 与 $\mu_{\mathrm D}=\sum_{n\in\mathcal N_{e_{\max}}}\pi_n\bar P_n^{\mathrm{D,peak}}$ 在参数灵敏度比较中保持恒定。

### 3.2 等额年化资本费用与目标函数

设年实际社会折现率为 $r>0$，节点 $n$ 阶段初现值因子与阶段内 $Y_n$ 个运行年的年末折现权重分别为

$$\delta_n=(1+r)^{-a_n},\qquad W_n=\sum_{y=1}^{Y_n}(1+r)^{-(a_n+y)}.$$

对建设工期为 $L_\ell^{\mathrm L}$、经济寿命为 $T_\ell^{\mathrm L}$、开工资本支出为 $C_\ell^{\mathrm L}$ 的候选输电工程，计及建设期资金时间价值 $(1+r)^{L_\ell^{\mathrm L}}$ 与年固定运维费用 $c_\ell^{\mathrm{LFOM}}$ 后的等额年化费用为

$$A_\ell^{\mathrm L}=C_\ell^{\mathrm L}(1+r)^{L_\ell^{\mathrm L}}\frac{r}{1-(1+r)^{-T_\ell^{\mathrm L}}}+c_\ell^{\mathrm{LFOM}}.$$

同理，第 $s$ 类储能单位额定功率与单位原始内部能量容量的等额年化费用分别为

$$a_s^{\mathrm P}=\bigl(c_s^{\mathrm{Pch}}+c_s^{\mathrm{Pdis}}\bigr)(1+r)^{L_s}\frac{r}{1-(1+r)^{-T_s^{\mathrm{life}}}}+c_s^{\mathrm{PFOM}},\qquad
a_s^{\mathrm E}=c_s^{\mathrm E}(1+r)^{L_s}\frac{r}{1-(1+r)^{-T_s^{\mathrm{life}}}}.$$

对任意投运年份 $c_k=a_k+L_x<Y_{\mathrm{hor}}$，在规划期剩余在运年份内累加折现年金满足等比恒等式

$$\sum_{y=c_k+1}^{Y_{\mathrm{hor}}}(1+r)^{-y}C_x(1+r)^{L_x}\frac{r}{1-(1+r)^{-T_x}}
=(1+r)^{-a_k}C_x\left[1-\frac{(1+r)^{-(Y_{\mathrm{hor}}-c_k)}-(1+r)^{-T_x}}{1-(1+r)^{-T_x}}\right],$$

右侧括号第二项恰好为资产在规划期末 $Y_{\mathrm{hor}}$ 按经济折旧折算的剩余寿命残值比例。因此按在运状态计收等额年金与固定运维费，能够消除不同寿命资产在有限规划期末的截断扭曲，且与 [R001、R004](../03_REFERENCE/Powerlit相关论文本地地址.md) 的目标函数形式保持一致。

集中式输储协同扩建规划以全场景树折现期望系统总成本最小为目标

$$\min J=\sum_{n\in\mathcal N}\pi_n\Bigl[W_n\bigl(C_n^{\mathrm{cap}}+C_n^{\mathrm{oper}}\bigr)+\delta_n C_n^{\mathrm{aug}}\Bigr],$$

其中在运资产年化费用、代表年运行费用与阶段初电芯补装现值费用分别为

$$
\begin{aligned}
C_n^{\mathrm{cap}}&=\sum_{\ell\in\mathcal L_+^{\mathrm{AC}}\cup\mathcal L_+^{\mathrm{DC}}}A_\ell^{\mathrm L}z_{\ell,n}^{\mathrm L}
+\sum_{i\in\mathcal B}\sum_{s\in\mathcal S}\sum_{k\in\mathcal K_n^{\mathrm{act}}(s)}\bigl(a_s^{\mathrm P}\Delta\bar P_{s,i,k}+a_s^{\mathrm E}\Delta\bar E_{s,i,k}\bigr),\\
C_n^{\mathrm{oper}}&=\sum_{b\in\mathcal B_{\mathrm{rep}}}\omega_b\sum_{t=1}^{T_b}\Delta t\left(
\sum_{g\in\mathcal G}c_g^{\mathrm{gen}}P_{g,n,b,t}^{\mathrm G}
+\sum_{i\in\mathcal B}\sum_{s\in\mathcal S}c_s^{\mathrm{thr}}\bigl(P_{s,i,n,b,t}^{\mathrm{ch}}+P_{s,i,n,b,t}^{\mathrm{dis}}\bigr)
+\sum_{i\in\mathcal B}c^{\mathrm{curt}}P_{i,n,b,t}^{\mathrm{curt}}
+\sum_{i\in\mathcal B}c^{\mathrm{shed}}P_{i,n,b,t}^{\mathrm{shed}}
\right),\\
C_n^{\mathrm{aug}}&=\sum_{i\in\mathcal B}\sum_{s\in\mathcal S}\sum_{k\in\mathcal K_n^{\mathrm{act}}(s)}c_s^{\mathrm{aug}}\Delta\bar E_{s,i,k,n}^{\mathrm{aug}}.
\end{aligned}
$$

在全社会纯资源成本基准下取 $c^{\mathrm{curt}}=0$，北部风电受阻弃电的真实经济损失通过南部高边际成本燃气机组增发 $\sum_g c_g^{\mathrm{gen}}P_{g,n,b,t}^{\mathrm G}$ 自动计入；仅在考核可再生能源强制消纳罚款的灵敏度算例中赋予 $c^{\mathrm{curt}}>0$。

### 3.3 建设工期滞后、在役批次与对称破除约束

记 $\mathcal K_n(L)=\{k\in\mathcal A_n\mid a_n-a_k\ge L\}$ 为节点 $n$ 处已完成建设的祖先开工节点集合，储能经济寿命内在役批次集合为 $\mathcal K_n^{\mathrm{act}}(s)=\{k\in\mathcal K_n(L_s)\mid a_n+Y_n-(a_k+L_s)\le T_s^{\mathrm{life}}\}$。候选输电支路与各母线储能容量满足

$$\sum_{k\in\mathcal A_n}u_{\ell,k}^{\mathrm L}\le 1,\qquad
z_{\ell,n}^{\mathrm L}=\sum_{k\in\mathcal K_n(L_\ell^{\mathrm L})}u_{\ell,k}^{\mathrm L},\qquad
u_{\ell,k}^{\mathrm L}\in\{0,1\},\quad\forall\ell\in\mathcal L_+^{\mathrm{AC}}\cup\mathcal L_+^{\mathrm{DC}},$$

$$\bar P_{s,i,n}=\sum_{k\in\mathcal K_n^{\mathrm{act}}(s)}\Delta\bar P_{s,i,k},\qquad
\Delta\bar P_{s,i,k}\ge 0,\qquad
\underline D_s\Delta\bar P_{s,i,k}\le\eta_s^{\mathrm{dis}}\varepsilon_s^{\mathrm{EoL}}\Delta\bar E_{s,i,k},\qquad
\eta_s^{\mathrm{dis}}\Delta\bar E_{s,i,k}\le\overline D_s\Delta\bar P_{s,i,k}.$$

上式倒数第二项要求储能即使退化至健康度下限 $\varepsilon_s^{\mathrm{EoL}}$ 时，其交流侧额定功率连续放电时长仍不低于技术或政策下限 $\underline D_s$。对连接相同首末母线且参数相同的多回并联候选线路 $\ell_1,\ell_2$，施加对称破除不等式

$$u_{\ell_2,n}^{\mathrm L}\le\sum_{k\in\mathcal A_n}u_{\ell_1,k}^{\mathrm L},$$

消去分支定界树中的等价排列解。若某节点开工的新建工程满足 $a_n+L\ge Y_{\mathrm{hor}}$，其开工变量直接固定为零。

### 3.4 母线有功平衡、紧大 $M$ 直流潮流与跨区断面约束

对任意节点 $n$、代表块 $b$、时段 $t$ 与母线 $i\in\mathcal B$，母线有功功率平衡方程为

$$\sum_{g\in\mathcal G_i}P_{g,n,b,t}^{\mathrm G}
+\bigl(\bar P_{i,n,b,t}^{\mathrm W}-P_{i,n,b,t}^{\mathrm{curt}}\bigr)
+\sum_{s\in\mathcal S}\bigl(P_{s,i,n,b,t}^{\mathrm{dis}}-P_{s,i,n,b,t}^{\mathrm{ch}}\bigr)
-\sum_{\ell\in\mathcal L_0^{\mathrm{AC}}\cup\mathcal L_+^{\mathrm{AC}}\cup\mathcal L_0^{\mathrm{DC}}\cup\mathcal L_+^{\mathrm{DC}}}A_{i,\ell}P_{\ell,n,b,t}
=P_{i,n,b,t}^{\mathrm D}-P_{i,n,b,t}^{\mathrm{shed}},$$

$$0\le P_{g,n,b,t}^{\mathrm G}\le\bar P_{g,n}^{\mathrm G},\qquad
0\le P_{i,n,b,t}^{\mathrm{curt}}\le\bar P_{i,n,b,t}^{\mathrm W},\qquad
0\le P_{i,n,b,t}^{\mathrm{shed}}\le P_{i,n,b,t}^{\mathrm D}.$$

既有交流支路 $\ell=(i,j)\in\mathcal L_0^{\mathrm{AC}}$ 采用 $b_{ij}=S_{\mathrm{base}}/x_{ij}$ 建立直流潮流与容量限额

$$P_{\ell,n,b,t}=b_{ij}\bigl(\theta_{i,n,b,t}-\theta_{j,n,b,t}\bigr),\qquad
-\bar P_\ell\le P_{\ell,n,b,t}\le\bar P_\ell.$$

候选交流支路 $\ell=(i,j)\in\mathcal L_+^{\mathrm{AC}}$ 采用析取大 $M$ 约束

$$-z_{\ell,n}^{\mathrm L}\bar P_\ell\le P_{\ell,n,b,t}\le z_{\ell,n}^{\mathrm L}\bar P_\ell,\qquad
-M_{ij}^-\bigl(1-z_{\ell,n}^{\mathrm L}\bigr)\le P_{\ell,n,b,t}-b_{ij}\bigl(\theta_{i,n,b,t}-\theta_{j,n,b,t}\bigr)\le M_{ij}^+\bigl(1-z_{\ell,n}^{\mathrm L}\bigr).$$

当既有交流网连通时，沿连接母线 $i,j$ 的最短电抗限额比路径 $\mathcal P_{ij}\subseteq\mathcal L_0^{\mathrm{AC}}$ 计算紧上界 $M_{ij}^-=M_{ij}^+=b_{ij}\sum_{e\in\mathcal P_{ij}}\bar P_e/b_e$，推导依据见 [R023、R060](../03_REFERENCE/Powerlit相关论文本地地址.md)。既有与候选可控高压直流联络线不耦合交流母线相角，仅施加有功输送上下界

$$-\bar P_m\le P_{m,n,b,t}\le\bar P_m\quad(\forall m\in\mathcal L_0^{\mathrm{DC}}),\qquad
-z_{m,n}^{\mathrm L}\bar P_m\le P_{m,n,b,t}\le z_{m,n}^{\mathrm L}\bar P_m\quad(\forall m\in\mathcal L_+^{\mathrm{DC}}).$$

针对由多回交流线路共同受故障后热稳定与暂态稳定限制的跨区输电断面，以英国苏格兰至英格兰 B6 断面为例，对断面组成集合 $\mathcal L_{\mathrm{B6}}$ 施加合流安全限额

$$-\bar F_{\mathrm{B6},n}\le\sum_{\ell\in\mathcal L_{\mathrm{B6}}}P_{\ell,n,b,t}\le\bar F_{\mathrm{B6},n},\qquad
\bar F_{\mathrm{B6},n}=\bar F_{\mathrm{B6},0}+\sum_{\ell\in\mathcal L_+^{\mathrm{AC}}\cap\mathcal L_{\mathrm{B6}}}\Delta\bar F_\ell z_{\ell,n}^{\mathrm L},$$

而与 B6 交流断面并联运行的既有 Western HVDC 及候选 Eastern Green Link 海底高压直流工程则按各自独立可控通道变量 $P_{m,n,b,t}$ 计入南北功率输送。

### 3.5 线性运行层充放电互补条件与事后对偶核验

对任意节点 $n$、母线 $i$、储能类型 $s$ 与运行点 $(b,t)$，施加连续线性运行约束

$$E_{s,i,n,b,t}=E_{s,i,n,b,t-1}+\left(\eta_s^{\mathrm{ch}}P_{s,i,n,b,t}^{\mathrm{ch}}-\frac{P_{s,i,n,b,t}^{\mathrm{dis}}}{\eta_s^{\mathrm{dis}}}\right)\Delta t,$$

$$0\le E_{s,i,n,b,t}\le\bar E_{s,i,n},\qquad E_{s,i,n,b,0}=E_{s,i,n,b,T_b},$$

$$P_{s,i,n,b,t}^{\mathrm{ch}}\ge 0,\qquad P_{s,i,n,b,t}^{\mathrm{dis}}\ge 0,\qquad
P_{s,i,n,b,t}^{\mathrm{ch}}+P_{s,i,n,b,t}^{\mathrm{dis}}\le\bar P_{s,i,n}.$$

当采用跨季节多代表周联合建模长时跨周储能时，可按 [R034](../03_REFERENCE/Powerlit相关论文本地地址.md) 将 $E_{s,i,n,b,t}$ 拆分为周内循环偏差与跨周宏观储能量状态以衔接全年序列。

记母线有功平衡约束的对偶乘子为 $\lambda_{i,n,b,t}$。对固定投资状态下的线性运行子问题写出拉格朗日驻点条件可知，若同一时刻出现严格同充同放 $P_{s,i,n,b,t}^{\mathrm{ch}}>0$ 且 $P_{s,i,n,b,t}^{\mathrm{dis}}>0$，消去储能量状态对偶变量后必须满足

$$\lambda_{i,n,b,t}\le -c_s^{\mathrm{thr}}\frac{1+\eta_s^{\mathrm{rt}}}{1-\eta_s^{\mathrm{rt}}}.$$

在基准设置 $c^{\mathrm{curt}}=0$ 且 $c_s^{\mathrm{thr}}>0$ 下，具备可弃风电源或常规可调机组的母线均满足 $\lambda_{i,n,b,t}\ge 0$，上式恒不成立，因此充放电互补 $P_{s,i,n,b,t}^{\mathrm{ch}}P_{s,i,n,b,t}^{\mathrm{dis}}=0$ 在连续线性松弛下严格精确成立，见 [R085、R086](../03_REFERENCE/Powerlit相关论文本地地址.md)。对于多节点环网中受电抗耦合影响在极端阻塞时刻偶发负节点边际电价的无风电负荷母线，以 $\eta_{\mathrm{BESS}}^{\mathrm{rt}}=0.9025$、$c_{\mathrm{BESS}}^{\mathrm{thr}}=1\text{ £/MWh}$ 计，仅当 $\lambda_{i,n,b,t}\le -19.5\text{ £/MWh}$ 时才可能触发同充同放。求解器完成无二进制运行层优化后，自动逐时段检查并统计 $\min(P_{s,i,n,b,t}^{\mathrm{ch}},P_{s,i,n,b,t}^{\mathrm{dis}})>10^{-4}\text{ MW}$ 的样本数；若存在越限点，仅针对触发的极少数四元组 $(s,i,n,b,t)$ 惰性添加互斥约束并复算，从而避免百万量级二进制变量进入主模型。

### 3.6 分批次容量动态衰减、退役下界与站内补装方程

对节点 $n$ 处在役的每个储能投运批次 $k\in\mathcal K_n^{\mathrm{act}}(s)$，记其首次达到建设工期投运的祖先节点为 $n_{\mathrm{comm}}(k)=\arg\min\{m\in\mathcal A_n\mid a_m-a_k\ge L_s\}$。批次 $k$ 在阶段 $n$ 内的等效内部吞吐电量 $Q_{s,i,k,n}\ge 0$ 与站级总吞吐电量满足

$$Q_{s,i,n}=\frac{Y_n}{2}\sum_{b\in\mathcal B_{\mathrm{rep}}}\omega_b\sum_{t=1}^{T_b}
\left(\eta_s^{\mathrm{ch}}P_{s,i,n,b,t}^{\mathrm{ch}}+\frac{P_{s,i,n,b,t}^{\mathrm{dis}}}{\eta_s^{\mathrm{dis}}}\right)\Delta t,\qquad
\sum_{k\in\mathcal K_n^{\mathrm{act}}(s)}Q_{s,i,k,n}=Q_{s,i,n}.$$

在役批次 $k$ 的阶段初可用容量 $\bar E_{s,i,k,n}^{\mathrm{beg}}$ 与阶段末可用容量 $\bar E_{s,i,k,n}^{\mathrm{end}}$ 按以下线性方程递推

$$
\bar E_{s,i,k,n}^{\mathrm{beg}}=
\begin{cases}
\Delta\bar E_{s,i,k}, & n=n_{\mathrm{comm}}(k),\\
\bar E_{s,i,k,p(n)}^{\mathrm{end}}+\Delta\bar E_{s,i,k,n}^{\mathrm{aug}}, & n\neq n_{\mathrm{comm}}(k),
\end{cases}
$$

$$\bar E_{s,i,k,n}^{\mathrm{end}}=\bar E_{s,i,k,n}^{\mathrm{beg}}-\gamma_s^{\mathrm{cal}}Y_n\Delta\bar E_{s,i,k}-\gamma_s^{\mathrm{cyc}}Q_{s,i,k,n},$$

$$\varepsilon_s^{\mathrm{EoL}}\Delta\bar E_{s,i,k}\le\bar E_{s,i,k,n}^{\mathrm{end}}\le\bar E_{s,i,k,n}^{\mathrm{beg}}\le\Delta\bar E_{s,i,k},\qquad
\Delta\bar E_{s,i,k,n}^{\mathrm{aug}}\ge 0.$$

站级运行层在阶段 $n$ 内采用在役各批次初末可用容量的梯形均值

$$\bar E_{s,i,n}=\sum_{k\in\mathcal K_n^{\mathrm{act}}(s)}\frac{\bar E_{s,i,k,n}^{\mathrm{beg}}+\bar E_{s,i,k,n}^{\mathrm{end}}}{2}.$$

上述分批次线性公式兼具三项性质。第一，逐小时运行变量无需携带批次索引 $k$，每个状态节点仅增加 $|\mathcal K_n^{\mathrm{act}}(s)|\le 3$ 个标量容量变量，计算开销可忽略。第二，健康度下界 $\varepsilon_s^{\mathrm{EoL}}\in[0.75,0.80]$ 约束锂电池在掉入非线性急剧老化区前必须通过站内补装电芯 $\Delta\bar E_{s,i,k,n}^{\mathrm{aug}}$ 恢复容量，补装复用既有变流器与并网间隔，仅支付电芯单价 $c_s^{\mathrm{aug}}$；抽水蓄能与压缩空气等机械长时储能取 $\gamma_{\mathrm{LDES}}^{\mathrm{cyc}}\approx 0$。第三，当批次服役年限超过 $T_s^{\mathrm{life}}$ 时自动移出 $\mathcal K_n^{\mathrm{act}}(s)$，完全消除已退役批次对后续新建批次的跨期误扣。

---

## 四、核心解析命题与工程机理推导

### 4.1 交流侧充放电效率非对称与全周期造价交叉时长

考虑单次持续时长为 $H$ 小时的连续阻塞事件，峰值受阻功率为 $\Delta P>0$。在送端风电母线，为在连续 $H$ 小时内全额吸收 $\Delta P$ 的交流侧过剩风电，所需额定充电功率为 $\Delta\bar P_s=\Delta P$，所需内部可用能量空间为 $\Delta\bar E_s=\eta_s^{\mathrm{ch}}\Delta P H$；吸收的电量在非阻塞时段以往返效率 $\eta_s^{\mathrm{rt}}=\eta_s^{\mathrm{ch}}\eta_s^{\mathrm{dis}}$ 送出以顶替受端边际成本为 $c_{\mathrm{rep}}$ 的燃气机组，设每年发生 $m_{\mathrm{ev}}$ 次同类事件，计入电池折现补装乘子 $\rho_{\mathrm{deg}}\ge 0$ 后，送端单位交流功率等效年净成本相等的临界持续受阻时长 $H_{\mathrm{abs}}^*$ 为

$$H_{\mathrm{abs}}^*=\frac{a_{\mathrm{LDES}}^{\mathrm P}-a_{\mathrm{BESS}}^{\mathrm P}}
{(1+\rho_{\mathrm{deg}})a_{\mathrm{BESS}}^{\mathrm E}\eta_{\mathrm{BESS}}^{\mathrm{ch}}-a_{\mathrm{LDES}}^{\mathrm E}\eta_{\mathrm{LDES}}^{\mathrm{ch}}
-m_{\mathrm{ev}}c_{\mathrm{rep}}\bigl(\eta_{\mathrm{BESS}}^{\mathrm{rt}}-\eta_{\mathrm{LDES}}^{\mathrm{rt}}\bigr)}.$$

在受端负荷母线，为在连续 $H$ 小时内维持 $\Delta P$ 的交流侧顶峰放电出力以消除非自愿切负荷，所需内部可用能量为 $\Delta\bar E_s=\Delta P H/\eta_s^{\mathrm{dis}}$；两类技术减少相同的切负荷损失，设非阻塞谷段回充电价均值为 $c_{\mathrm{chg}}$，受端保供临界持续时长 $H_{\mathrm{sup}}^*$ 为

$$H_{\mathrm{sup}}^*=\frac{a_{\mathrm{LDES}}^{\mathrm P}-a_{\mathrm{BESS}}^{\mathrm P}}
{\dfrac{(1+\rho_{\mathrm{deg}})a_{\mathrm{BESS}}^{\mathrm E}}{\eta_{\mathrm{BESS}}^{\mathrm{dis}}}-\dfrac{a_{\mathrm{LDES}}^{\mathrm E}}{\eta_{\mathrm{LDES}}^{\mathrm{dis}}}
+m_{\mathrm{ev}}c_{\mathrm{chg}}\left(\dfrac{1}{\eta_{\mathrm{BESS}}^{\mathrm{rt}}}-\dfrac{1}{\eta_{\mathrm{LDES}}^{\mathrm{rt}}}\right)}.$$

当分母为正时，受阻时长 $H$ 低于临界值时锂离子电池年化总成本更低，高于临界值时长时储能年化总成本更低。代入英国 2025 年典型参数 $r=3.5\%$，锂电池取 $c_{\mathrm{BESS}}^{\mathrm P}=120\text{ £/kW}$、$c_{\mathrm{BESS}}^{\mathrm E}=150\text{ £/kWh}$、$T_{\mathrm{BESS}}^{\mathrm{life}}=15\text{ 年}$、$L_{\mathrm{BESS}}=0\text{ 年}$、$\eta_{\mathrm{BESS}}^{\mathrm{ch}}=\eta_{\mathrm{BESS}}^{\mathrm{dis}}=0.95$，压缩空气类长时储能取 $c_{\mathrm{LDES}}^{\mathrm P}=850\text{ £/kW}$、$c_{\mathrm{LDES}}^{\mathrm E}=35\text{ £/kWh}$、$T_{\mathrm{LDES}}^{\mathrm{life}}=35\text{ 年}$、$L_{\mathrm{LDES}}=2\text{ 年}$、$\eta_{\mathrm{LDES}}^{\mathrm{ch}}=0.82$、$\eta_{\mathrm{LDES}}^{\mathrm{dis}}=0.85$。按第 3.2 节式计入 2 年建设工期资金时间价值并仅比较年化资本与固定运维时，$H_{\mathrm{abs}}^*=4.02\text{ h}$，$H_{\mathrm{sup}}^*=3.79\text{ h}$；计入锂电池 $\rho_{\mathrm{deg}}=0.25$ 的中期电芯补装现值比例后，临界时长分别下移至 $3.13\text{ h}$ 与 $2.92\text{ h}$。若忽略长时储能 2 年建设工期资金时间价值，无退化临界时长则对应 $3.79\text{ h}$ 与 $3.57\text{ h}$。若长时技术替换为低往返效率氢储能 $\eta_{\mathrm{ch}}=0.70,\eta_{\mathrm{dis}}=0.55$，送端往返损耗惩罚项增大，临界时长右移至 $7\text{ h}$ 以上，定量表明机械或液流长时储能与氢储能在延缓建线任务中的适用时长区间存在明显差异。

### 4.2 命题 1 两母线含建设工期延缓建线期权价值的闭式判据

考虑由阶段 1 $[0,Y_1)$、阶段 2 $[Y_1,Y_1+Y_2)$ 与阶段 3 $[Y_1+Y_2,Y_{\mathrm{hor}})$ 构成的三阶段两母线送受端系统。阶段 1 既有断面满足输电需求；阶段 2 以概率 $p\in(0,1)$ 进入高增长分支并在无扩建时每年产生未缓解阻塞损失 $L_{\mathrm{hi}}$，以概率 $1-p$ 进入零阻塞低增长分支。候选输电线路年化费用为 $A^{\mathrm L}$，建设工期恰好跨越 1 个规划阶段 $L^{\mathrm L}=Y_1=Y_2$，投运后完全消除阻塞；候选储能建设工期为零，在高增长分支阶段 2 部署功率 $\Delta P$ 与对应时长容量即可消除阶段 2 施工窗口期阻塞，其全周期折现净成本记为 $S_s(H)=(a_s^{\mathrm P}\Delta P+a_s^{\mathrm E}\Delta\bar E_s(H))(W_2+W_3)+C_{s,\mathrm{loss}}(H)W_2$。

1. 禁止配置储能时，提前在根节点 1 开工建线的期望成本为 $J_{\mathrm{pre}}=A^{\mathrm L}(W_2+W_3)$，等待至节点 2 高增长分支再开工建线的期望成本为 $J_{\mathrm{wait}}=p(L_{\mathrm{hi}}W_2+A^{\mathrm L}W_3)$。当且仅当
   $$L_{\mathrm{hi}}>A^{\mathrm L}\frac{W_2+(1-p)W_3}{pW_2}$$
   时，无储能规划被迫在根节点 1 提前建线，最优无储能成本 $J_{\mathrm{stoch,no-ESS}}^*=A^{\mathrm L}(W_2+W_3)$。
2. 允许配置异构储能时，规划者在根节点 1 选择等待，仅在节点 2 高增长分支同时开工新建线路并投运快速储能度过阶段 2 的 5 年施工窗口期，系统期权价值闭式解为
   $$\mathrm{OV}_{\mathrm{ESS}}=\max\Bigl\{0,\;\min\bigl\{A^{\mathrm L}(W_2+(1-p)W_3),\;pL_{\mathrm{hi}}W_2\bigr\}-p\min_{s\in\mathcal S}S_s(H)\Bigr\}.$$
3. 期权价值存在与储能造价无关的理论上限 $\overline{\mathrm{OV}}=A^{\mathrm L}(W_2+(1-p)W_3)$，由规避低增长分支概率 $1-p$ 下的线路搁浅成本与推迟高增长分支阶段 2 年金支出两部分组成；随着线路建设工期窗口 $W_2$ 拉长，锂电池循环吞吐与补装成本斜率增大，最优过渡技术由短时锂电切换为长时储能，继续延长 $H$ 直至 $\min_s S_s(H)$ 超过阈值后，$\mathrm{OV}_{\mathrm{ESS}}$ 降为零并恢复根节点提前建线。

**含工期三阶段算术校核。** 取 $r=3.5\%$，$Y_1=5\text{ 年}$，$Y_2=5\text{ 年}$，$Y_3=15\text{ 年}$，未舍入折现权重按式计算并保留两位小数展示为 $W_1=4.52$、$W_2=3.80$、$W_3=8.16$。取高增长概率 $p=0.45$，500 MW 跨区通道年化费用 $A^{\mathrm L}=50.0\text{ 百万英镑/年}$，受端尖峰缺口未缓解损失 $L_{\mathrm{hi}}=260.0\text{ 百万英镑/年}$，谷段回充基准电费每年 $13.5/\eta_s^{\mathrm{rt}}\text{ 百万英镑}$，两类储能功率与含补装能量年化单价取 $a_{\mathrm{BESS}}^{\mathrm P}=15,000\text{ £/(MW·年)}$、$a_{\mathrm{BESS}}^{\mathrm E}=16,000\text{ £/(MWh·年)}$、$a_{\mathrm{LDES}}^{\mathrm P}=55,000\text{ £/(MW·年)}$、$a_{\mathrm{LDES}}^{\mathrm E}=2,000\text{ £/(MWh·年)}$。无储能提前建线期望成本 $J_{\mathrm{pre}}=598.32\text{ 百万英镑}$，无储能等待成本 $J_{\mathrm{wait}}=628.49\text{ 百万英镑}$，故 $J_{\mathrm{stoch,no-ESS}}^*=598.32\text{ 百万英镑}$。当 $H=8.0\text{ h}$ 时，若强制推迟建线并配置锂电池，候选策略期望成本达 $612.46\text{ 百万英镑}$，高于提前建线基准，因此仅允许锂电池模型的全局最优决策退回零储能加根节点提前建线，最优总成本为 $598.32\text{ 百万英镑}$。

| 单次阻塞持续时长 $H$ | 无储能最优成本 | 仅允许锂离子电池的最优总成本与期权价值 | 仅允许长时储能的最优总成本与期权价值 | 最优根节点与阶段 2 决策 |
| --- | --- | --- | --- | --- |
| $2.0\text{ h}$ | $598.32\text{ 百万英镑}$ | $340.38$、$257.94\text{ 百万英镑}$ | $377.60$、$220.72\text{ 百万英镑}$ | 根节点等待，高增长分支投运 $2\text{ h}$ 锂电池并开工建线 |
| $8.0\text{ h}$ | $598.32\text{ 百万英镑}$ | $598.32$、$0.00\text{ 百万英镑}$ | $415.61$、$182.71\text{ 百万英镑}$ | 根节点等待，高增长分支投运 $8\text{ h}$ 长时储能并开工建线 |

### 4.3 命题 2 环网潮流重分布及储能与新建支路的替代互补判据

在连通交流环网中固定参考母线，记降阶节点电抗矩阵为 $\mathbf X=\mathbf B_{\mathrm{red}}^{-1}$，既有受限瓶颈支路 $\ell=(u,v)$ 的关联列向量为 $\mathbf e_\ell=\mathbf e_u-\mathbf e_v$，初始功率转移分布因子为 $\varphi_{\ell,k}=b_\ell\mathbf e_\ell^\top\mathbf X\mathbf e_k$。

1. 在拓扑固定阶段，母线 $k$ 储能净放电功率增加 $\Delta P_k>0$ 且由参考母线平衡时，瓶颈支路 $\ell$ 的有功潮流变化量为 $\Delta P_\ell=\varphi_{\ell,k}\Delta P_k$。若受端枢纽母线 $k$ 满足 $\varphi_{\ell,k}<0$ 且输电方向以正流向满载，母线 $k$ 储能放电同时承担本地供电并按 $|\varphi_{\ell,k}|$ 比例扣减瓶颈支路潮流，从而释放与瓶颈支路并联的其余未饱和通道输电裕度；缓解单位 MW 支路过载所需的储能额定功率与 $1/|\varphi_{\ell,k}|$ 成正比。
2. 当候选交流支路 $m=(i,j)$ 建成投运、串联电纳为 $b_m$、关联向量为 $\mathbf e_m=\mathbf e_i-\mathbf e_j$ 时，由矩阵求逆引理可得投运后瓶颈支路 $\ell$ 对母线 $k$ 的新功率转移分布因子为
   $$\varphi'_{\ell,k}=\varphi_{\ell,k}-\frac{b_m\bigl(b_\ell\mathbf e_\ell^\top\mathbf X\mathbf e_m\bigr)\bigl(\mathbf e_m^\top\mathbf X\mathbf e_k\bigr)}{1+b_m\mathbf e_m^\top\mathbf X\mathbf e_m}.$$
   由于 $\mathbf X$ 正定，分母 $1+b_m\mathbf e_m^\top\mathbf X\mathbf e_m>1$ 恒成立。当新建支路 $m$ 与瓶颈支路 $\ell$ 同向分担潮流使得 $|\varphi'_{\ell,k}|<|\varphi_{\ell,k}|$ 时，新建线路削弱母线 $k$ 储能的潮流疏解灵敏度，二者表现为跨期替代关系；当新建支路增强上游电源汇集能力使得 $|\varphi'_{\ell,k}|>|\varphi_{\ell,k}|$ 时，新建线路放大母线 $k$ 储能对下游断面的调节作用，二者表现为协同互补关系。

### 4.4 英国统一批发电价双层对照模型与命题 3 选址损失分解

英国批发电力市场实行全国单一电价区出清，同时通过基于直流潮流边际增量传输成本法计算的输电网络使用费 $\tau_{z(i)}^{\mathrm{TNUoS}}$ 及各变电站并网工程费 $c_i^{\mathrm{conn}}$ 提供长期区位价格信号，政策规则见 [P01、R018、R063](../03_REFERENCE/Powerlit相关论文本地地址.md)。为在不预设外部人为电价序列的前提下刻画商业选址行为，建立两步福利等价评估模型。

**第一步 单母线统一出清与分区收费商业选址子问题。** 删去内部交流支路与跨区断面潮流限额，仅保留全国总有功平衡方程，并在目标函数中纳入商业投资者面对的分区输电网络使用费 $C_n^{\mathrm{tar}}$ 与并网工程费 $C_n^{\mathrm{conn}}$

$$C_n^{\mathrm{tar}}=\sum_{i\in\mathcal B}\sum_{s\in\mathcal S_{\mathrm{mkt}}}\tau_{z(i)}^{\mathrm{TNUoS}}\bar P_{s,i,n},\qquad
C_n^{\mathrm{conn}}=\sum_{i\in\mathcal B}\sum_{s\in\mathcal S_{\mathrm{mkt}}}c_i^{\mathrm{conn}}\Delta\bar P_{s,i,n},$$

$$\sum_{i\in\mathcal B}P_{i,n}^{\mathrm{stor}}\le\bar P_i^{\mathrm{bay}}\quad\text{或按母线约束}\quad\sum_{s\in\mathcal S}\bar P_{s,i,n}\le\bar P_i^{\mathrm{bay}}.$$

由凸线性规划强对偶定理可知，最小化包含 $C_n^{\mathrm{tar}}$ 与 $C_n^{\mathrm{conn}}$ 的单母线全系统成本，在数学上等价于各母线价格接受型储能投资者面对由模型自身机组边际成本生成的全国统一出清电价 $\lambda_{n,b,t}^{\mathrm{uncon}}$ 最大化套利净现值。统一电价下各母线单位功率套利毛利相同，商业投资按综合区位成本系数 $\kappa_{i,n}=W_n\tau_{z(i)}^{\mathrm{TNUoS}}+\delta_n c_i^{\mathrm{conn}}$ 由低到高依次填满母线并网配额 $\bar P_i^{\mathrm{bay}}$；同一收费分区内存在并列母线时按可用接入容量比例分配并报告成本上下界。由于苏格兰北部发电端 $\tau_{z(i)}^{\mathrm{TNUoS}}$ 为高额正值而英格兰南部负荷中心为负值或低值，纯商业优化结果自然驱动短时电池向南部母线集聚。

**第二步 受限电网回代重优化与两组政策对照。** 将第一步求得的储能选址定容方案固定代入含全部交流潮流、B6 断面与高压直流约束的主模型，重新优化输电线路开工时点与系统运行，剔除属于转移支付的 $C_n^{\mathrm{tar}}$ 后核算真实全系统总成本。算例并行设置两组市场与政策对照方案。
- **方案 M1 纯商业统一电价基准** 允许商业子问题在 $\mathcal S_{\mathrm{mkt}}=\{\mathrm{BESS},\mathrm{LDES}\}$ 中自由选择技术与母线，检验统一电价日内价差与南北输电费差异是否自发抑制长时储能投资并导致南部短时电池集聚，所得回代总成本记为 $J_{\mathrm{M1}}^*$。
- **方案 M2 现行监管修正基准** 在商业短时锂电池选址基础上，叠加 Ofgem 首轮 $\underline D_{\mathrm{LDES}}=8\text{ h}$ 保底长时储能规划容量及 NESO Gate 2 分区容量配额上限 $\bar P_i^{\mathrm{bay}}$，所得回代总成本记为 $J_{\mathrm{M2}}^*$。

定义方案 $m\in\{\mathrm{M1},\mathrm{M2}\}$ 相对集中协同规划最优总成本 $J_{\mathrm{central}}^*=J_{\mathrm{stoch,with-ESS}}^*$ 的期权价值损失金额与损失比例为

$$\Delta\mathrm{OV}_{\mathrm{loss},m}=J_m^*-J_{\mathrm{central}}^*\ge 0,\qquad
\eta_{\mathrm{loss},m}=100\frac{J_m^*-J_{\mathrm{central}}^*}{J_{\mathrm{stoch,no-ESS}}^*-J_{\mathrm{central}}^*}\ \%\quad\bigl(J_{\mathrm{stoch,no-ESS}}^*>J_{\mathrm{central}}^*\bigr).$$

**命题 3 统一电价选址损失的一阶影子价格分解。** 若商业配置与集中最优配置具有相同的总功率时序且未改变输电线路投运状态，记集中方案与商业方案的母线净注入分布差异为 $P_{k^{\mathrm c},n,b,t}-P_{k^{\mathrm m},n,b,t}$，重载支路或输电断面 $\ell$ 的阻塞影子价格为 $\mu_{\ell,n,b,t}\ge 0$，则由包络定理可得选址错位引起的系统成本增量一阶近似为

$$\Delta\mathrm{OV}_{\mathrm{loss}}\approx\sum_{n\in\mathcal N}\pi_n W_n\sum_{b\in\mathcal B_{\mathrm{rep}}}\omega_b\sum_{t=1}^{T_b}\Delta t
\sum_\ell\mu_{\ell,n,b,t}\bigl(\varphi_{\ell,k^{\mathrm c}}-\varphi_{\ell,k^{\mathrm m}}\bigr)P_{n,b,t}^{\mathrm{stor}}.$$

上式表明，英国现行基于年峰值潮流计算的静态 $\tau_{z(i)}^{\mathrm{TNUoS}}$ 排序与全年多小时阻塞影子价格加权分布因子 $\sum_{b,t}\omega_b\mu_{\ell,n,b,t}\varphi_{\ell,i}$ 之间的偏离幅度，直接决定了商业选址流失的系统期权价值大小。

---

## 五、求解规模与数值验证校核清单

| 算例规模与检查项 | 采用的时间表示与求解方式 | 模型正确性校核判据 |
| --- | --- | --- |
| 算例 1 两母线跨区通道基准系统 | 完整 $T=8760\text{ h}$ 小时序列，Gurobi 直接求解扩展型 MILP | 零折现退化验证；数值解与第 4.2 节三阶段手算表误差小于 $10^{-4}$；检验 $H$ 跨越 $H_{\mathrm{abs}}^*$ 与 $H_{\mathrm{sup}}^*$ 时的技术切换。 |
| 算例 2 六母线环网测试系统 | 完整 $T=8760\text{ h}$ 或四季连续多周序列，Gurobi 直接求解扩展型 MILP | 检验命题 2 中 $\varphi_{\ell,k}$ 与 $\varphi'_{\ell,k}$ 符号变化对母线选址的作用；检验固定均值下改变 $\sigma_{\mathrm W}/\sigma_{\mathrm D}$ 时的送受端装机比例。 |
| 算例 3 英国南北简化主干输电系统 | 包含冬季多日强风阻塞周与冬季静风严寒周的连续多周代表块并衔接块间储能量，必要时启用多割 Benders 分解 | 事后逐时段检查 $\min(P^{\mathrm{ch}},P^{\mathrm{dis}})>10^{-4}\text{ MW}$ 触发次数；对比集中最优、忽略衰减规划、纯商业 M1 与监管修正 M2 的线路开工时点及 $\eta_{\mathrm{loss}}$。 |

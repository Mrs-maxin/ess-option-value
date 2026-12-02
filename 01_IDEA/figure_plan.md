# 算例图表规划

## 一、规划原则与文献参照

本文件在编写正式 MATLAB 绘图代码前规划算例故事与正文图件。图表设计参照 Konstantelos 与 Strbac 2015 年 *IEEE TPWRS*、Qiu 等人 2017 年 *IEEE TPWRS*、Falugi 等人 2018 年 *IEEE TPWRS* 以及 Sepulveda 等人 2021 年 *Nature Energy* 的结果展示方式，横纵坐标直接采用交流侧连续受阻时长、不确定性相对离差、装机功率、能量容量、常规发电燃料成本与期望系统总成本等物理和经济量。标量对比采用标准三线表，连续参数变化规律与分方案成本分解采用折线图与分组柱状图。

## 二、项目配色、线型与标记规范

| 项目 | 选定内容 |
| --- | --- |
| 方案状态与选定日期 | 本文异构储能协同规划方法默认采用中国红 `#C3272B`，对比方案采用色盲友好且黑白灰度可辨识的蓝、灰、橙、绿配色 |
| 折线图网格线设置 | 默认同时关闭 x、y 轴主次网格线，`figure_profile.lineGrid = "off"` |
| 图窗与图例样式 | 图窗 `Theme = "light"`，纯白底色，无边框透明图例，`.fig` 保存前强制设置 `Visible = 'on'` |
| 字体规范 | 英文、数字及物理单位采用 Times New Roman，中文采用 Microsoft YaHei，混排采用 TeX `\fontname` 分组包裹，双栏论文单栏图字号 10 pt |

| 方法或类别 | `methodStyle` 键 | 图例名称 | HEX 与 MATLAB RGB | 线型 `LineStyle` | 标记 `Marker` | 灰度与填充图案 |
| --- | --- | --- | --- | --- | --- | --- |
| 本文异构储能协同规划 | `proposed` | 本文协同规划 / Co-optimized BESS+LDES | `#C3272B`，`[195 39 43]/255` | `-` | `s` | 灰度 `0.20`，填充 `/` |
| 无储能多阶段随机规划基准 | `stoch_no_ess` | 无储能随机规划 / Stochastic TEP without ESS | `#4D4D4D`，`[77 77 77]/255` | `--` | `o` | 灰度 `0.45`，填充 `\` |
| 单一短时锂电池规划基准 | `stoch_bess_only` | 单一短时锂电 / BESS-only planning | `#1F77B4`，`[31 119 180]/255` | `-.` | `^` | 灰度 `0.55`，填充 `.` |
| 忽略容量退化的规划回代方案 | `neglect_degradation` | 忽略电池退化 / Neglecting degradation | `#D95F02`，`[217 95 2]/255` | `--` | `v` | 灰度 `0.65`，填充 `+` |
| 纯商业统一电价选址方案 M1 | `market_m1_merchant` | 纯商业统一电价 M1 / Merchant uniform-price M1 | `#2CA02C`，`[44 160 44]/255` | `:` | `d` | 灰度 `0.75`，填充 `x` |
| 叠加保底与分区配额方案 M2 | `market_m2_regulated` | 保底加配额 M2 / Cap-and-floor + quota M2 | `#7570B3`，`[117 112 179]/255` | `-.` | `p` | 灰度 `0.50`，填充 `-` |

## 三、算例故事总体安排

| 项目 | 当前内容 |
| --- | --- |
| 对应结论编号 `claimId` | C1, C2, C3 |
| 系统与运行条件 | 算例 1 比较两母线系统中 1 至 18 h 的连续受阻事件；算例 2 采用六母线交流环网测试系统；算例 3 采用含 B6 安全断面与并联高压直流通道的英国南北简化主干输电网 |
| 需要直观看到的工程问题 | 检验连续受阻时长与分批次退化补装对延建期权价值切换点的影响、环网分布因子与源荷不确定性离差对选址配比的影响、英国纯商业选址 M1 与监管方案 M2 的系统期权价值差值 |
| 所考察的核心量 | 系统期权价值 $\mathrm{OV}_{\mathrm{ESS}}$、各母线短长时储能装机功率 $\bar P_{s,i,n}$ 与能量容量 $\bar E_{s,i,n}$、电芯补装容量 $\Delta\bar E_{s,i,k,n}^{\mathrm{aug}}$、分阶段线路投运概率及期权价值损失比例 $\eta_{\mathrm{loss}}$ |
| 代表性对比方法 | 无储能随机规划 `R001` 基准、单一短时锂电含退化规划 `R002` 类基准、忽略电池退化回代方案、纯商业统一电价选址方案 M1、叠加 Ofgem 8 h 保底与 Gate 2 配额方案 M2 |
| 图件递进顺序 | 图 1 展示连续受阻时长与效率非对称全周期临界时长驱动的期权价值切换；图 2 展示六母线环网中随 $\sigma_{\mathrm W}$ 变化的送端、受端及枢纽母线异构储能配置迁移；图 3 展示英国主干网下集中最优、忽略退化、M1 与 M2 的期望总成本分解及期权价值保留比例 |
| 文献依据 | 参照 `03_REFERENCE/Powerlit相关论文本地地址.md` 中 R001、R002、R004、R006、R008、R087 的图表组织方式 |

## 四、正文候选图清单

| figurePlanId | claimId | 读者问题 `readerQuestion` | 工程对象 `engineeringObject` | 图中直接可见的结果 `visibleResult` | 对比方法 `comparedMethods` | 在算例故事中的作用 `storyContribution` | 物理量与单位 | 图型 | 数据文件 | 状态 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `FP-C1` | C1 | 单次连续受阻小时数增加且计入 80% 健康度补装时，短时锂电池与长时储能延缓建线的期权价值在何处发生交叉转换 | 两母线跨区受限通道与候选短长时储能电站 | 各储能方案在相同峰值受阻功率与年化折现参数下的系统期权价值及解析临界时长竖线标记 | 本文异构组合、单一短时锂电、单一长时储能、忽略退化锂电基准 | 验证命题 1 与交流侧临界时长公式 $H_{\mathrm{abs}}^*$、$H_{\mathrm{sup}}^*$，展示退化补装对锂电经济区间的收窄幅度 | 连续受阻时长 h，系统期权价值 百万英镑 | 折线图 | `result/01_storage_option_value/case2bus_corridor/figures/FP_C1_plot_data.csv` | 已完成导出 |
| `FP-C2` | C2 | 在六母线交流环网中固定均值并增大风电不确定性离差 $\sigma_{\mathrm W}$ 时，送端、受端与高灵敏度枢纽母线的短长时储能容量如何重新分配 | 六母线交流环网重载支路与候选储能母线 | 不同 $\sigma_{\mathrm W}$ 取值下的各母线短长时储能功率能量配置、支路潮流缓解量及系统期权价值 | 本文协同选址方法、固定送端配置、固定受端配置 | 验证命题 2 环网功率转移分布因子关系，展示源荷不确定性离差比例驱动的空间与时长配置规律 | 风电相对离差 %，装机功率 MW，期权价值 百万英镑 | 独立双子图折线图 | `result/01_storage_option_value/case6bus_meshed/figures/FP_C2_plot_data.csv` | 已完成导出 |
| `FP-C3` | C3 | 在英国南北主干电网中，忽略电池退化、采用纯商业统一电价选址 M1 以及叠加 8 h 保底与分区配额 M2 分别改变多少期望系统总成本与建线概率 | 苏格兰至英格兰 B6 安全断面、并联高压直流通道与南北分区储能 | 五种方案的折现年化资本成本、运行燃料切负荷成本、电芯补装支出、系统期权价值保留率及新建通道投运概率 | 本文集中协同规划、忽略退化方案、纯商业 M1、保底加配额 M2、无储能随机规划 | 验证命题 3 选址损失分解，定量给出英国现行 8 h 保底与 Gate 2 配额政策挽回的系统期权价值比例 | 折现期望总成本 百万英镑，期权价值保留率 %，建线概率 % | 独立双子图堆叠与分组柱状图 | `result/01_storage_option_value/case_gb_transmission/figures/FP_C3_plot_data.csv` | 已完成导出 |

## 五、导出审计字段预登记

| figurePlanId | contractVersion | claimId | evidenceRole | sciQuestion | physicsReproduction | metric | dataDescription | visualEncoding | targetLayout | command | keyParams | randomSeed |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `FP-C1` | `2026.07.12` | C1 | `sota-comparison` | 连续受阻时长与分批次退化补装如何决定短时锂电与长时储能的延缓建线期权价值 | `not_applicable` | 系统期权价值 $\mathrm{OV}_{\mathrm{ESS}}$，单位百万英镑，越大越优 | 各连续受阻时长 $H \in [1, 18]\text{ h}$ 下的最优折现期望总成本差值 | 中国红实线方块为异构组合，蓝点划线三角为短时锂电，灰虚线圆圈为单一长时储能，橙虚线倒三角为忽略退化基准 | `single-column` | `EssOptionValue_case2bus_corridor(pwd, "01_storage_option_value")` | $a_{\mathrm{BESS}}^{\mathrm P}, a_{\mathrm{BESS}}^{\mathrm E}, a_{\mathrm{LDES}}^{\mathrm P}, a_{\mathrm{LDES}}^{\mathrm E}, A^{\mathrm L}, \varepsilon_{\mathrm{BESS}}^{\mathrm{EoL}}$ | `201` |
| `FP-C2` | `2026.07.12` | C2 | `sensitivity-ablation` | 环网分布因子与风荷不确定性离差比例如何决定各母线短长时储能装机配比 | `not_applicable` | 各区域母线最优储能装机功率 MW 及系统期权价值 百万英镑 | 固定 $\sigma_{\mathrm D} = 0.15$，$\sigma_{\mathrm W} \in [0.05, 0.40]$ 的环网优化解序列 | 实线方块与虚线圆圈区分送端、枢纽与受端母线的短长时容量 | `single-column` | `EssOptionValue_case6bus_meshed(pwd, "01_storage_option_value")` | $\sigma_{\mathrm D} = 0.15, \sigma_{\mathrm W} \in [0.05, 0.40], \varphi_{\ell,k}$ | `602` |
| `FP-C3` | `2026.07.12` | C3 | `sota-comparison` | 英国全国统一电价纯商业选址损失幅度及 8 h 长时保底与 Gate 2 配额政策的挽回效果 | `not_applicable` | 全场景树折现期望总成本与系统期权价值保留比例 | 集中最优、忽略退化、纯商业 M1、监管修正 M2 与无储能基准在同一英国场景树下的成本分项 | 分组填充柱形配合黑白可辨识斜线与点阵图案 | `double-column` | `EssOptionValue_case_gb_transmission(pwd, "01_storage_option_value")` | $\bar F_{\mathrm{B6},0}=6700\text{ MW}, \underline D_{\mathrm{LDES}}=8\text{ h}, \bar P_i^{\mathrm{bay}}$ | `2903` |


两母线图中的参考竖线采用算例年化资本与固定运维费用计算的送端消纳和受端供电成本交点。竖线位置随其他绘图数据一并保存。六母线图分别导出各区末期在运储能功率和配置方案期权价值。英国算例分别导出费用分项和期权价值保留率及末期线路投运概率。各子图单独保存。

# 证据索引映射

本文件记录可验证研究结论编号与推导命题、算例入口脚本、`run_manifest.json` 及正式结果文件的对应关系。

## 一、证据登记表

| 证据编号 | 支撑结论编号 | 生成入口 | 原始结果文件 | 证据类型 | 关键指标或数值 | 求解器与配置 | 状态 | 备注 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E01 | C1 | `EssOptionValue_case2bus_corridor.m` | `01_IDEA/derivation.md` 第 4.1–4.2 节；`result/01_storage_option_value/case2bus_corridor/summary.txt`；`result/01_storage_option_value/case2bus_corridor/run_manifest.json` | 解析命题校核与两母线正式算例 | 送受端年化临界时长 $H_{\mathrm{abs}}^*=3.79\text{ h}$、$H_{\mathrm{sup}}^*=3.57\text{ h}$，含补装下移至 $2.95\text{ h}$、$2.75\text{ h}$；三阶段含 5 年工期折现校核下 $H=2\text{ h}$ 时 $\mathrm{OV}_{\mathrm{BESS}}=257.94$ 百万英镑，$H=8\text{ h}$ 时 $\mathrm{OV}_{\mathrm{BESS}}=0$、$\mathrm{OV}_{\mathrm{LDES}}=182.71$ 百万英镑 | 三阶段解析手算已完成；完整 8760 h MATLAB + Gurobi MILP 待运行 | scaffold | 检验连续受阻时长、工期窗口与分批次退化补装 |
| E02 | C2 | `EssOptionValue_case6bus_meshed.m` | `01_IDEA/derivation.md` 第 4.3 节；`result/01_storage_option_value/case6bus_meshed/summary.txt`；`result/01_storage_option_value/case6bus_meshed/run_manifest.json`；`result/01_storage_option_value/case6bus_meshed/figures/` | 环网分布因子判据与六母线算例 | 待填写各母线 $\varphi_{\ell,k}$、$\varphi'_{\ell,k}$ 与随 $\sigma_{\mathrm W}/\sigma_{\mathrm D}$ 变化的短长时储能装机功率、弃风电量及切负荷电量 | MATLAB + Gurobi MILP 待运行 | scaffold | 检验命题 2 环网潮流重分布及源荷不确定性离差比例 |
| E03 | C3 | `EssOptionValue_case_gb_transmission.m`；`EssOptionValue.m` | `01_IDEA/derivation.md` 第 4.4 节；`result/01_storage_option_value/case_gb_transmission/summary.txt`；`result/01_storage_option_value/project_summary.txt` | 英国主干网扩建与 M1/M2 政策对照 | 待填写集中协同规划、忽略退化方案、纯商业选址 M1 与叠加 Ofgem 8 h 保底及 Gate 2 配额方案 M2 的期望总成本及 $\eta_{\mathrm{loss}}$ | MATLAB + Gurobi MILP 待运行 | scaffold | 同步检验母线接入配额 $\bar P_i^{\mathrm{bay}}$ 灵敏度与负电价互补核验 |

## 二、图表证据包规范

每个正式算例运行完成后自动写出 `result/01_storage_option_value/<case>/run_manifest.json`，记录入口命令、Git 版本、MATLAB 与操作系统环境、Gurobi 求解器状态、输入数据清单及正式图表输出路径。每张正式图通过 `EssOptionValue_utils.plotting.save_figure` 同步生成以下六个文件。

| 文件类型 | 作用 |
| --- | --- |
| `.fig` | MATLAB 可编辑源图，`Visible` 属性固定设为 `'on'` |
| `.png` | 白色背景预览图，分辨率不低于 300 dpi |
| `.svg` | 论文排版矢量图 |
| `*_plot_data.csv` | 与图中折线或柱形严格对应的原始绘图数值表 |
| `figure_manifest.jsonl` | 单图审计元数据，含 `claimId`、`evidenceRole`、物理量单位与运行命令 |
| `figure_check_report.md` | 自动化质量检查与人工复核报告 |

## 三、结果解释与文件同步关系

| 证据编号 | 支持的具体判断 | 工程场景和比较条件 | 论文中可使用的图表或数字 | 需要同步更新的文件 |
| --- | --- | --- | --- | --- |
| E01 | 连续受阻时长跨越效率非对称临界时长时最优延建技术发生切换，且循环退化与补装收窄短时锂电池的经济时长区间 | 保持受阻峰值功率、无扩建再调度燃料成本基准与年化折现参数不变，对比无储能随机规划、仅短时锂电、仅长时储能、异构组合与忽略退化五组方案 | 三阶段含工期折现期权价值三线表、期权价值随连续受阻时长变化曲线 `FP-C1` | `01_IDEA/claims.md`; `EssOptionValue_note.md` |
| E02 | 环网母线装机规模与功率转移分布因子及 $\sigma_{\mathrm W}/\sigma_{\mathrm D}$ 呈定量对应，新建支路改变母线储能的阻塞缓解灵敏度 | 保持风荷末期期望均值 $\mu_{\mathrm W}$、$\mu_{\mathrm D}$ 不变，固定 $\sigma_{\mathrm D}$ 并改变 $\sigma_{\mathrm W}$，联合优化六母线环网异构储能选址定容与支路扩建 | 送受端与枢纽母线装机配比及期权价值随 $\sigma_{\mathrm W}$ 变化图 `FP-C2` | `01_IDEA/claims.md`; `EssOptionValue_note.md` |
| E03 | 英国全国统一批发电价与静态输电网络使用费诱导短时电池向南部集聚并抑制长时储能，8 h 保底与分区配额可部分挽回流失的系统期权价值 | 在含 B6 安全断面与并联高压直流通道的同一英国网架与纯资源成本目标下对比集中最优、忽略退化、纯商业 M1 与监管修正 M2 | 各方案期望总成本分项、期权价值保留比例与建线概率对比图 `FP-C3` | `01_IDEA/claims.md`; `EssOptionValue_note.md` |

## 四、状态约定

| 状态 | 含义 |
| --- | --- |
| scaffold | 工程目录与数学推导已建立，正式 MATLAB 算例尚未执行 |
| running | 正在运行数值实验或等待补充输出 |
| supported | 数值实验输出完整支撑对应结论 |
| weakened | 数值结果仅支撑收窄条件后的结论表述 |
| revised | 数值结果促使修正结论边界或模型假设 |
| archived | 历史路线归档，不再作为当前论文主线证据 |

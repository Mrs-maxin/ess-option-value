# 证据索引映射

本文件记录可验证研究结论编号与推导命题、算例入口脚本、`run_manifest.json` 及正式结果文件的对应关系。

## 一、证据登记表

| 证据编号 | 支撑结论编号 | 生成入口 | 原始结果文件 | 证据类型 | 关键指标或数值 | 求解器与配置 | 状态 | 备注 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E01 | C1 | `EssOptionValue_case2bus_corridor.m`；`tests/check_section_4_2.m` | `result/01_storage_option_value/case2bus_corridor/costs.csv`；`result/01_storage_option_value/case2bus_corridor/summary.txt`；`result/01_storage_option_value/case2bus_corridor/run_manifest.json`；稿件图副本 `02_PAPER/01_storage_option_value/latex/figures/FP_C1.svg` | 命题 1 数值校核与两母线正式算例 | 三阶段五工况 MILP 与闭式解最大绝对差 $1.25\times10^{-9}$ 百万英镑；五阶段算例 $H=1\text{ h}$ 至 $18\text{ h}$ 协同最优期权价值由 $382.97$ 降至 $124.35$ 百万英镑，$H=3\text{–}10\text{ h}$ 忽略退化损失 $64.06\text{–}85.40$ 百万英镑 | MATLAB R2026b + Gurobi 14.0.0，`MIPGap=1e-4`，60 次求解零同充同放 | supported | 固定全年受阻时长 `360 h` 改变单次持续时长 $H\in[1,18]\text{ h}$ |
| E02 | C2 | `EssOptionValue_case6bus_meshed.m` | `result/01_storage_option_value/case6bus_meshed/costs.csv`；`result/01_storage_option_value/case6bus_meshed/ptdf.csv`；`result/01_storage_option_value/case6bus_meshed/run_manifest.json`；稿件图副本 `02_PAPER/01_storage_option_value/latex/figures/FP_C2.svg`、`FP_C2b.svg` | 环网分布因子校核与六母线算例 | 矩阵求逆引理公式与重算分布因子最大绝对差 $2.22\times10^{-16}$；$\sigma_{\mathrm W}$ 由 $5\%$ 增至 $40\%$ 时枢纽母线锂电由 $1.32$ 增至 $28.39\text{ MW}$，期权价值达 $185.56\text{–}193.65$ 百万英镑，固定受端损失 $27.41\text{–}34.41$ 百万英镑 | MATLAB R2026b + Gurobi 14.0.0，32 次求解全部零间隙最优且零同充同放 | supported | 固定 $\sigma_{\mathrm D}=0.15$、$\mu_{\mathrm W}=1820\text{ MW}$、$\mu_{\mathrm D}=2508.8\text{ MW}$ 改变 $\sigma_{\mathrm W}\in[0.05,0.40]$ |
| E03 | C3 | `EssOptionValue_case_gb_transmission.m`；`EssOptionValue.m` | `result/01_storage_option_value/case_gb_transmission/costs.csv`；`result/01_storage_option_value/case_gb_transmission/quota_sensitivity.csv`；`result/01_storage_option_value/project_summary.txt`；稿件图副本 `02_PAPER/01_storage_option_value/latex/figures/FP_C3.svg`、`FP_C3b.svg` | 英国主干网扩建与 M1/M2 政策对照 | 基准配额下协同最优期权价值 $4281.45$ 百万英镑，忽略退化损失 $55.06$ 百万英镑，纯商业 M1 保留 $34.19\%$ 期权价值并损失 $2817.79$ 百万英镑，监管 M2 保留 $59.41\%$ 并挽回 $1079.78$ 百万英镑 | MATLAB R2026b + Gurobi 14.0.0，35 次求解全部最优且零同充同放 | supported | 检验并网配额缩放系数 $0.65\text{–}1.35$ 下 M1 与 M2 的期权价值损失率 |

## 二、图表证据包规范

每个正式算例运行完成后自动写出 `result/01_storage_option_value/<case>/run_manifest.json`，记录入口命令、Git 版本、MATLAB 与操作系统环境、求解器版本与状态、输入数据清单及正式图表输出路径。每张正式图通过 `EssOptionValue_utils.plotting.save_figure` 同步生成以下六个文件。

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
| E01 | 连续受阻时长跨越效率非对称临界时长时最优延建技术发生切换，且循环退化与补装收窄短时锂电池的经济时长区间 | 保持受阻峰值功率、全年累计受阻小时数 `360 h` 与年化折现参数不变，对比无储能随机规划、仅短时锂电、仅长时储能、异构组合与忽略退化五组方案 | 三阶段含工期折现期权价值三线表、期权价值随连续受阻时长变化曲线 `FP-C1` | `01_IDEA/claims.md`; `EssOptionValue_note.md` |
| E02 | 环网母线装机规模与功率转移分布因子及 $\sigma_{\mathrm W}/\sigma_{\mathrm D}$ 呈定量对应，新建支路改变母线储能的阻塞缓解灵敏度 | 保持风荷末期期望均值 $\mu_{\mathrm W}$、$\mu_{\mathrm D}$ 不变，固定 $\sigma_{\mathrm D}$ 并改变 $\sigma_{\mathrm W}$，联合优化六母线环网异构储能选址定容与支路扩建 | 送受端与枢纽母线装机配比及期权价值随 $\sigma_{\mathrm W}$ 变化图 `FP-C2` | `01_IDEA/claims.md`; `EssOptionValue_note.md` |
| E03 | 英国全国统一批发电价与静态输电网络使用费诱导短时电池向南部集聚并抑制长时储能，8 h 保底与分区配额可部分挽回流失的系统期权价值 | 在含 B6 安全断面与并联高压直流通道的同一英国网架与纯资源成本目标下对比集中最优、忽略退化、纯商业 M1 与监管修正 M2 | 各方案期望总成本分项、期权价值保留比例与建线概率对比图 `FP-C3` | `01_IDEA/claims.md`; `EssOptionValue_note.md` |

## 四、状态约定

| 状态 | 含义 |
| --- | --- |
| scaffold | 工程目录与数学推导已建立，正式全量算例尚未执行 |
| running | 正在运行数值实验或等待补充输出 |
| supported | 数值实验输出完整支撑对应结论 |
| weakened | 数值结果仅支撑收窄条件后的结论表述 |
| revised | 数值结果促使修正结论边界或模型假设 |
| archived | 历史路线归档，不再作为当前论文主线证据 |

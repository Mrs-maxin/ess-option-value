# Evidence Map

本文件记录可验证研究结论与原始结果之间的对应关系，明确每个结论编号由哪个入口、哪份结果文件、哪组图表证据包与哪组求解配置支撑。

## 证据登记表

| 证据编号 | 支撑结论编号 | 生成入口 | 原始结果文件 | 证据类型 | 关键指标/数值 | 求解器与配置 | 状态 | 备注 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E01 | C1 | `EssOptionValue_case_gb_duration.m` | `result/01_storage_option_value/case_gb_duration/costs.csv`、`result/01_storage_option_value/case_gb_duration/capacity.csv`、`result/01_storage_option_value/case_gb_duration/build_decisions.csv`、`result/01_storage_option_value/case_gb_duration/annual_cost_crossovers.csv`、`result/01_storage_option_value/case_gb_duration/dispatch.csv`、`result/01_storage_option_value/case_gb_duration/solver_passes.csv`、`result/01_storage_option_value/case_gb_duration/run_manifest.json` | 英国五区连续受阻时长 | 固定全年强风受阻 360 h 时，1 至 4 h 的最优方案仅新增锂离子电池，6 h 和 8 h 同时新增两类储能，已测时长从 10 h 起仅新增长时储能。1 h 协同规划期权价值为 957.97 百万英镑，18 h 仅长时储能和仅锂离子电池的期权价值分别为 39.16 和 0.00 百万英镑。3 至 10 h 中最大退化损失出现在 4 h，为 428.19 百万英镑，占该工况期权价值 66.8%。无储能方案在第 0 年开工建设候选直流通道，协同规划在该组全部时长内均以储能避免建设候选线路。 | 60 次 Gurobi 14.0.0 求解 | supported | 在第 0、2、5、10、15 年起始的五阶段场景树上，每个强风受阻事件配两倍时长的恢复时段，事件重复次数按 360 h 折算，其余小时作为独立常规工况。第 5 年和第 10 年起高增长峰荷取基准的 1.39 倍和 1.43 倍，低增长采用 0.89 倍。 |
| E02 | C2 | `EssOptionValue_case_gb_siting.m` | `result/01_storage_option_value/case_gb_siting/ptdf.csv`、`result/01_storage_option_value/case_gb_siting/uncertainty.csv`、`result/01_storage_option_value/case_gb_siting/capacity.csv`、`result/01_storage_option_value/case_gb_siting/costs.csv`、`result/01_storage_option_value/case_gb_siting/build_decisions.csv`、`result/01_storage_option_value/case_gb_siting/solver_passes.csv`、`result/01_storage_option_value/case_gb_siting/run_manifest.json` | 英国五区环网储能选址 | 受端母线 4、5 对支路 2 至 3 的功率转移分布因子幅值在候选交流线路投运对比中由 0.4889 降至 0.3235，北英格兰枢纽母线 3 的投运后幅值为 0.6471。风电装机相对标准差由 5% 增至 40% 时，苏格兰送端与北英格兰枢纽合计占末期期望在运储能功率的比例由 64.3% 变至 81.5%，枢纽总功率维持 935.0 MW，其中长时储能由 28.6 MW 增至 498.8 MW，南部受端功率由 1573.9 MW 变至 552.9 MW。40% 工况下，协同选址较固定南部受端多获得 1822.01 百万英镑期权价值。各波动工况的集中规划均未选择候选交流升级线，分布因子变化来自预设线路投运对比。 | 32 次 Gurobi 14.0.0 求解 | supported | 四个分别首末闭合的气象块合计 144 h 并加权至 8760 h。末期风电装机与峰荷的期望分别固定为 21231.3 MW 和 30606.3 MW，峰荷相对标准差为 15%。苏格兰两母线的间隔上限分别为 1200 与 700 MW。 |
| E03 | C3 | `EssOptionValue_case_gb_policy.m` | `result/01_storage_option_value/case_gb_policy/costs.csv`、`result/01_storage_option_value/case_gb_policy/zonal_capacity.csv`、`result/01_storage_option_value/case_gb_policy/quota_sensitivity.csv`、`result/01_storage_option_value/case_gb_policy/build_decisions.csv`、`result/01_storage_option_value/case_gb_policy/solver_passes.csv`、`result/01_storage_option_value/case_gb_policy/run_manifest.json` | 英国五区并网与保底政策 | 基准配额下无储能折现期望成本为 108561.93 百万英镑，集中规划为 104161.84 百万英镑，期权价值为 4400.09 百万英镑。商业 M1 保留 35.56% 并损失 2835.48 百万英镑，监管 M2 保留 60.09% 并挽回 1079.24 百万英镑，仍差 1756.25 百万英镑。M1 和 M2 的苏格兰末期期望在运功率分别为 0.0 和 1096.0 MW，M2 在英格兰各区的长时储能合计为 1400.0 MW，苏格兰的长时储能为 0.0 MW。 | 40 次 Gurobi 14.0.0 求解 | supported | 沿用四类气象块，末期风电装机相对标准差取 20%，负荷采用英国基准分支增长系数，对比母线并网间隔上限的 0.65、0.85、1.00、1.15 与 1.35 倍。 |
| E04 | C1、C2、C3 | `EssOptionValue.m` | `result/01_storage_option_value/project_summary.txt` 与三组 `solver_passes.csv` | 五区统一求解流程 | MATLAB R2026b 与 Gurobi 14.0.0 共完成 60、32 和 40 次优化与回代求解，132 次均为 `OPTIMAL`。最大相对求解间隙为 5.71e-07，充放电重叠超过 $10^{-4}$ MW 的运行点为零。 | 输入指纹 `f2f394b5d3e4c8228020d11140954b22247934779893b9562d3aae8ffcc7873e` | supported | 互补核验容差为 $10^{-4}$ MW |

## 图表证据包

每个正式算例写出 `result/01_storage_option_value/<case>/run_manifest.json`，记录入口命令、Git 版本、MATLAB 与平台环境、求解器可见性、配置参数、输入文件 SHA-256 指纹、缓存文件清单、结果表路径和图表证据路径。每张正式图通过 `EssOptionValue_utils.plotting.save_figure` 按独立子图导出至 `result/01_storage_option_value/<case>/figures/`，并同步复制矢量图与预览图至稿件目录 `02_PAPER/01_storage_option_value/latex/figures/`。

| 文件 | 作用 |
| --- | --- |
| `.fig` | MATLAB 源图，`Visible` 属性固定设为 `'on'`，便于复查和微调 |
| `.png` | 300 dpi 白底预览图 |
| `.svg` | 论文排版用白底矢量图 |
| `*_plot_data.csv` | 与图中折线或柱状序列一一对应的绘图数据表 |
| `figure_manifest.jsonl` | 单图追溯记录，含 `claimId`、`figurePlanId`、指标单位、数据文件、视觉编码、实际尺寸、命令与随机种子 |
| `figure_check_report.md` | 自动质量检查项和人工复核项 |

### 正式导出图件与稿件插图副本索引

| 图件编号 | `figurePlanId` | 支撑结论与证据 | 正式导出源目录与绘图数据 | 稿件插图副本路径 | 版面尺寸与导出核验状态 |
| --- | --- | --- | --- | --- | --- |
| `FP_C1` | `FP-C1` | C1 / E01 | `result/01_storage_option_value/case_gb_duration/figures/FP_C1.{fig,png,svg}`；`FP_C1_plot_data.csv` | `02_PAPER/01_storage_option_value/latex/figures/FP_C1.{png,svg}` | `single-column`，实测 `8.89 cm × 9.16 cm`，自动检查项全部 `PASS` |
| `FP_C2` | `FP-C2` | C2 / E02 | `result/01_storage_option_value/case_gb_siting/figures/FP_C2.{fig,png,svg}`；`FP_C2_plot_data.csv` | `02_PAPER/01_storage_option_value/latex/figures/FP_C2.{png,svg}` | `single-column`，实测 `8.89 cm × 9.16 cm`，自动检查项全部 `PASS` |
| `FP_C2b` | `FP-C2b` | C2 / E02 | `result/01_storage_option_value/case_gb_siting/figures/FP_C2b.{fig,png,svg}`；`FP_C2b_plot_data.csv` | `02_PAPER/01_storage_option_value/latex/figures/FP_C2b.{png,svg}` | `single-column`，实测 `8.89 cm × 9.16 cm`，自动检查项全部 `PASS` |
| `FP_C3` | `FP-C3` | C3 / E03 | `result/01_storage_option_value/case_gb_policy/figures/FP_C3.{fig,png,svg}`；`FP_C3_plot_data.csv` | `02_PAPER/01_storage_option_value/latex/figures/FP_C3.{png,svg}` | `double-column`，实测 `18.20 cm × 7.83 cm`，自动检查项全部 `PASS` |
| `FP_C3b` | `FP-C3b` | C3 / E03 | `result/01_storage_option_value/case_gb_policy/figures/FP_C3b.{fig,png,svg}`；`FP_C3b_plot_data.csv` | `02_PAPER/01_storage_option_value/latex/figures/FP_C3b.{png,svg}` | `double-column`，实测 `18.20 cm × 7.83 cm`，自动检查项全部 `PASS` |

## 结果解释

三组正式实验共用英国五区八支路网架和 6.7 GW B6 交流安全断面。既有 Western HVDC 与候选 Eastern Green Link 按有功输送上下界建模。候选直流与交流线路的工期均为 5 年。

第 4.2 节仍沿用两母线三阶段闭式校核，五组工况目标值与解析式最大差为 $1.25\times10^{-9}$ 百万英镑。既有独立算例的入口、参数和本地结果仍可分别复查。

## 状态约定

| 状态 | 含义 |
| --- | --- |
| scaffold | 模板占位，还没有真实计算 |
| running | 正在计算或等待补充输出 |
| supported | 当前证据支撑对应结论 |
| weakened | 证据只支撑较弱版本的结论 |
| revised | 证据促使结论表述、工程场景或证据状态被修正 |
| archived | 曾经有用，但不再支撑当前论文主线 |

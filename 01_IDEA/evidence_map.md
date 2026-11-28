# 证据索引映射

本文件记录可验证研究结论编号与推导位置、算例入口脚本、`run_manifest.json` 及正式结果文件的对应关系。

## 一、证据登记表

| 证据编号 | 支撑结论编号 | 生成入口 | 原始结果文件 | 证据类型 | 关键指标或数值 | 求解器与配置 | 状态 | 备注 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| E01 | C1 | `EssOptionValue_case33bw.m` | `01_IDEA/derivation.md` 第 3.4 节；`result/01_storage_option_value/case33bw/summary.txt`；`result/01_storage_option_value/case33bw/run_manifest.json` | 理论推导与主算例占位 | 临界时长 $D^* = 3.11\text{ h}$；$H = 2\text{ h}$ 时 $\text{OV}_{\text{BESS}} = 44$ 百万英镑；$H = 8\text{ h}$ 时 $\text{OV}_{\text{BESS}} = 0$、$\text{OV}_{\text{LDES}} = 16$ 百万英镑 | 理论精确解已核验；MATLAB + Gurobi MILP 待运行 | scaffold | 后续将算例网络重构为送受端联络线与三节点环网系统 |
| E02 | C2 | `EssOptionValue_case123.m` | `result/01_storage_option_value/case123/summary.txt`；`result/01_storage_option_value/case123/run_manifest.json`；`result/01_storage_option_value/case123/figures/` | 扩展网架算例占位 | 待填写南北送受端装机功率占比、弃风电量与切负荷电量 | MATLAB + Gurobi MILP 待配置 | scaffold | 后续对应多节点环网与简化英国南北输电网算例 |
| E03 | C3 | `EssOptionValue.m`；`+EssOptionValue_utils/+plotting/export_project_figures.m` | `result/01_storage_option_value/project_summary.txt`；`result/01_storage_option_value/project/figures/` | 退化对比与政策错位汇总占位 | 待填写计及与忽略容量衰减的期权价值差值及统一电价商业选址期权价值损失比例 | MATLAB + Gurobi MILP 待配置 | scaffold | 跨方案对比汇总 |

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
| E01 | 连续阻塞小时数相对于造价交叉临界时长 $D^*$ 的大小控制短时锂电池与长时储能的延缓建线期权价值排序 | 保持尖峰过载功率与总阻塞损失不变，对比确定性规划、无储能随机规划、仅短时锂电与仅长时储能随机规划 | 两阶段基准参数与期权价值对比三线表、期权价值随连续阻塞时长变化曲线 | `01_IDEA/claims.md`; `EssOptionValue_note.md` |
| E02 | 源荷双侧不确定性波动幅度比例 $\sigma_{\text{W}} / \sigma_{\text{D}}$ 驱动最优储能配置在北部送端长时消纳与南部受端短中时保供之间迁移 | 保持风电与负荷期望均值不变，固定 $\sigma_{\text{D}}$ 并改变 $\sigma_{\text{W}}$，在多节点环网下联合优化母线选址与时长 | 送受端装机占比与系统期权价值随 $\sigma_{\text{W}}$ 变化曲线 | `01_IDEA/claims.md`; `EssOptionValue_note.md` |
| E03 | 忽略电池循环容量衰减会引发前期配储而中期提前建线的投资损失，英国统一批发市场电价下的南部短时电池自发布局低于集中规划最优期权价值 | 相同多阶段场景树下对比无退化假设方案、计及循环衰减方案与南部固定 $2\text{ h}$ 锂电池商业布局方案 | 各方案分阶段建线概率、折现期望总成本与期权价值保留比例对比柱状图及表格 | `01_IDEA/claims.md`; `EssOptionValue_note.md` |

## 四、状态约定

| 状态 | 含义 |
| --- | --- |
| scaffold | 工程目录与数学推导已建立，正式 MATLAB 算例尚未执行 |
| running | 正在运行数值实验或等待补充输出 |
| supported | 数值实验输出完整支撑对应结论 |
| weakened | 数值结果仅支撑收窄条件后的结论表述 |
| revised | 数值结果促使修正结论边界或模型假设 |
| archived | 历史路线归档，不再作为当前论文主线证据 |

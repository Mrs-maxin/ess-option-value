# Aldreth 的输入与复现

[2026 年 3 月 DNOA，第 5 页](https://media.umbraco.io/ukpn-cms/3tddruzt/dnoa-reports-march-2026_v4-encrypted.pdf#page=5) 的四条灵活性需求曲线以 MW 录入 march_2026_requirements.csv。[10 月长期需求清单](https://media.umbraco.io/ukpn-cms/unqgvo1b/long-term-system-needs-october-2026.xlsx) 的 List!L4:M4 和 Cover!D31 给出 HT 路径的当前与未来三年需求。未来三年 1.2 MW 用作设备约束压力测试，具体冬季仍以逐年路径计算。[2023 年 EPN DNOA](https://media.umbraco.io/ukpn-cms/szhpq2du/ukpn-dnoa-report-epn.pdf) 提供历史三年交付期。现行工期、N−1 限额、半小时负荷和成交合同有待取得。2014 年规划附录 E 给出的冬季历史 firm capacity 为 15.2 MVA，当前计算直接使用公开灵活性需求 MW。

case_parameters.csv 标出所有数值的来源。过载时段、充电余量、荷电状态、成本、折现率和概率用于敏感性分析。三年交付期在模型中固定。起点为 2026/27 冬前，提前开工的基准也需要过渡服务。第一年后的信息被假设足以判断延后第二年是否可行。已采购的真实灵活性、合同费和工程现金流尚待验证。

在项目根目录运行：

~~~~sh
Rscript tests/aldreth_storage_deferral.R result/aldreth/figures
~~~~

需要 R、ggplot2 和 cowplot。终端显示参考条件的剩余过载电量、首峰最低荷电状态和费用结果。图输出到 result/aldreth/figures/aldreth_storage_deferral.png。

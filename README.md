# ESS Option Value

研究配电网设备在 N−1 工况下的储能连续履约能力，以及该能力如何影响扩建最晚开工日期和延期决策的期权价值。首个检验对象为英国 UK Power Networks 的 Aldreth 33/11 kV 站。

- [工程动机与研究缺口](EssOptionValue_note.md)
- [研究目的、主张和依据](01_IDEA/README.md)
- [文献目录](03_REFERENCE/Powerlit相关论文本地地址.md)和 [BibTeX](02_PAPER/latex/references.bib)
- [Aldreth 输入与复现办法](data/aldreth/README.md)
- [研究变更记录](EssOptionValue_changelog.md)

~~~~sh
Rscript tests/aldreth_storage_deferral.R result/aldreth/figures
~~~~

此命令在项目根目录复现基于公开需求的压力测试，要求 R、ggplot2 和 cowplot。输入来自 UKPN 公开预测和已登记的敏感性参数。正式 MATLAB 算例、站点验证和稿件处于筹备阶段。根目录 MATLAB 入口与 33、123 节点示例为上游模板的代码框架。

项目目录采用 [project-template-lite](https://github.com/wuhanichina/project-template-lite)，以 [3c49c43](https://github.com/wuhanichina/project-template-lite/commit/3c49c43cd6215d35b57abdd3ade985eb8c6c7c8f) 为初始化版本。项目规则见 [AGENTS.md](AGENTS.md)。可重建的图和运行结果保存在本地。

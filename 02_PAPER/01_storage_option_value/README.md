# 01_storage_option_value

本目录维护面向英国输电网扩建规划的异构储能期权价值论文稿件、论文配置、BibTeX 文献库与返修材料，对应算例结果目录 [result/01_storage_option_value/](../../result/01_storage_option_value/README.md)。

## 一、目录文件与写作流程

论文写作遵循先中文 Markdown 草稿后英文 Markdown 稿件、经作者确认后再转入 LaTeX 正式稿的顺序。中文稿确定至二级标题的中英对照标题，英文稿保持相同的章节层级、顺序、符号、公式编号与引用键。

| 路径 | 内容与职责 |
| --- | --- |
| `manuscript/paper_CN.md` | 中文 Markdown 稿件，完成算例验证后首先起草并供作者确认 |
| `manuscript/paper_EN.md` | 英文 Markdown 稿件，在中文稿确认后同步撰写 |
| `latex/main.tex` | LaTeX 正式稿主文件，默认采用 IEEE PES Transactions 适用的 `IEEEtran.cls` 模板 |
| `latex/references.bib` | 当前论文引用的已核查 BibTeX 文献库，引用键与 `03_REFERENCE/Powerlit相关论文本地地址.md` 一致 |
| `latex/figures/` | 从 `result/01_storage_option_value/<case>/figures/` 选取复制的正式稿插图 |
| `formatting_rules.md` | 公式标点、段落衔接、图表与文献排版规范 |
| `config/paper-profile.yaml` | 受版本控制的论文研究目的、投稿目标期刊、创新分类与证据边界档案 |
| `config/case_list.json` | 当前论文登记的 MATLAB 算例函数名数组 |
| `submission_consistency.md`、`revision/` | 投稿前一致性核查清单与审稿返修记录 |

## 二、上游研究档案关联

- 工程动机、文献评述与当前数学模型见根目录 [EssOptionValue_note.md](../../EssOptionValue_note.md)。
- 研究内容版本记录见根目录 [EssOptionValue_changelog.md](../../EssOptionValue_changelog.md)。
- 立项研究目的、统一符号表、模型推导、待验证结论、证据索引与图表计划见 [01_IDEA/](../../01_IDEA/README.md)。
- 核查文献目录与中英文专业术语表见 [03_REFERENCE/](../../03_REFERENCE/README.md)。

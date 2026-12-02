# 算例输入与来源

算例入口读取本目录的 JSON 文件。共用参数保存在 `shared.json`。各算例文件给出母线、线路、机组、场景树和源荷时序参数。`build_hourly_series.m` 按这些参数生成确定的每小时风电出力和负荷。求解从代码和输入文件开始。

- 两母线算例比较 1 至 16 h 的连续输电受阻时长。每年采用 100 次相同事件，每次事件由 24 h 回充时段和给定的受阻时段组成。剩余时段采用独立恒定工况，所有时段权重之和为 8760 h。
- 六母线算例采用四个相继的代表周，储能量在周间承接。末期四个分支等概率，分别取风电装机和峰值负荷的高低组合。风电装机相对标准差每次增加 5 个百分点，峰值负荷相对标准差保持 15%。
- 英国算例的四个相继代表周前两周为风电高发工况，后两周为低风电高负荷工况。各周之间承接储能量。B6 既有交流断面安全限额采用算例给定的 6700 MW。既有 Western HVDC 与候选 Eastern Green Link 设为可控通道。候选通道额定容量为 2000 MW，工期为 5 年。通道的容量和工期参照 EGL2 工程文件。[EGL2 工程文件](https://www.easterngreenlink2.co.uk/document/836/download)
- 英国算例的交流线路参数、源荷时序、输电网络使用费、并网工程费和容量配额均采用算例设定值。监管修正方案采用 Ofgem 的 8 h 持续放电资格条件，并设置 700 MW 长时储能在役容量下限。母线配额灵敏度比较采用 65% 至 135% 的基准母线配额，分区配额保持给定值。[Ofgem 技术决定](https://www.ofgem.gov.uk/sites/default/files/2025-03/Long%20Duration%20Electricity%20Storage%20Technical%20Decision%20Document.pdf) [NESO 分区配额资料](https://www.neso.energy/industry-information/connections-reform/connections-reform-results)
- `section_4_2.json` 登记第 4.2 节给定的手算参数、表列目标和验收容差。无储能测试用相同的年金、工期、概率和缺口损失检验预算费用与线路开工决策。

function reference = section_4_2_reference(inputs)
% 本函数按第 4.2 节命题 1 闭式公式计算三阶段折现解析基准并核对表格两位小数舍入精度。
arguments
    inputs (1,1) struct
end
years = inputs.stageYears(:);
starts = [0; cumsum(years(1:end-1))];
tree = EssOptionValue_core.planning.build_scenario_tree( ...
    [(0:2).' starts years ones(3,1)], inputs.discountRate);
w = tree.operationDiscountWeight;
p = inputs.highProbability;
aLine = inputs.lineAnnualCostMillion;
lHi = inputs.unservedAnnualCostMillion;
pReq = inputs.lineMW;
baseRechargeMillion = inputs.annualScarcityHours * pReq * inputs.offPeakGenCostGBPPerMWh / 1e6;

reference = struct();
reference.prebuildMillionGBP = aLine * (w(2) + w(3));
reference.waitNoEssMillionGBP = p * (lHi * w(2) + aLine * w(3));
reference.noEssOptimalMillionGBP = min(reference.prebuildMillionGBP, reference.waitNoEssMillionGBP);

aP = inputs.storageAnnualPowerGBPPerMWYr(:) / 1e6;
aE = inputs.storageAnnualEnergyGBPPerMWhYr(:) / 1e6;
etaCh = inputs.etaCharge(:);
etaDis = inputs.etaDischarge(:);
etaRt = etaCh .* etaDis;
hours = inputs.hours(:).';

deferCost = zeros(2, numel(hours));
optCost = zeros(2, numel(hours));
ov = zeros(2, numel(hours));
for hIdx = 1:numel(hours)
    h = hours(hIdx);
    for s = 1:2
        ann = aP(s) * pReq + aE(s) * (pReq * h / etaDis(s));
        rech = baseRechargeMillion / etaRt(s);
        deferCost(s, hIdx) = p * (ann * (w(2) + w(3)) + rech * w(2) + aLine * w(3));
        optCost(s, hIdx) = min(reference.noEssOptimalMillionGBP, deferCost(s, hIdx));
        ov(s, hIdx) = reference.noEssOptimalMillionGBP - optCost(s, hIdx);
    end
end
reference.deferMillionGBP = deferCost;
reference.optimalMillionGBP = optCost;
reference.optionValueMillionGBP = ov;

tbl = inputs.tableRoundedMillion;
exactVec = [reference.noEssOptimalMillionGBP; optCost(1,1); ov(1,1); optCost(2,1); ov(2,1); ...
    deferCost(1,2); optCost(1,2); ov(1,2); optCost(2,2); ov(2,2)];
tableVec = [tbl.noEssOptimal; tbl.bessOpt2h; tbl.bessOv2h; tbl.ldesOpt2h; tbl.ldesOv2h; ...
    tbl.bessDefer8h; tbl.bessOpt8h; tbl.bessOv8h; tbl.ldesOpt8h; tbl.ldesOv8h];
reference.maxTableRoundingDiffMillionGBP = max(abs(exactVec - tableVec));
reference.passed = reference.maxTableRoundingDiffMillionGBP <= inputs.tableRoundingHalfWidthMillion;
end

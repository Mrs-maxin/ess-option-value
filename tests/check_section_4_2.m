function check = check_section_4_2(projectRoot, solverBackend)
% 本测试使用优化求解器逐一校验第 4.2 节无储能及 2 h、8 h 两类储能共五组工况的闭式解析解。
arguments
    projectRoot (1,1) string = string(fileparts(fileparts(mfilename("fullpath"))))
    solverBackend (1,1) string = "auto"
end
dataDir = fullfile(projectRoot, "data", "01_storage_option_value");
inputs = jsondecode(fileread(fullfile(dataDir, "section_4_2.json")));
check = EssOptionValue_core.planning.section_4_2_reference(inputs);
assert(check.passed, "第 4.2 节表格两位小数舍入误差 %.6f 超出半宽 %.4f。", ...
    check.maxTableRoundingDiffMillionGBP, inputs.tableRoundingHalfWidthMillion);

years = inputs.stageYears(:);
p = inputs.highProbability;
r = inputs.discountRate;
solverParams = struct("OutputFlag", 0, "MIPGap", 0, "MIPGapAbs", 0, ...
    "FeasibilityTol", 1e-8, "IntFeasTol", 1e-9, "Backend", solverBackend);

solverOpt = zeros(2, numel(inputs.hours));
for hIdx = 1:numel(inputs.hours)
    h = inputs.hours(hIdx);
    data = build_section_4_2_case(inputs, years, p, r, h);
    if hIdx == 1
        optNoEss = struct("market", false, "degradation", false, ...
            "techAllowed", [false; false], "bayMW", [0; 2000]);
        planNoEss = EssOptionValue_core.milp.solve_expansion(data, optNoEss, solverParams);
        check.noEssSolverMillionGBP = planNoEss.objective;
        assert(planNoEss.lineStarts(2,1) == 1 && ...
            abs(planNoEss.objective - check.noEssOptimalMillionGBP) <= inputs.solverToleranceMillion, ...
            "无储能最优解 %.8f 与命题 1 闭式解 %.8f 不一致。", ...
            planNoEss.objective, check.noEssOptimalMillionGBP);
    end
    for s = 1:2
        allowed = false(2, 1);
        allowed(s) = true;
        optTech = struct("market", false, "degradation", false, ...
            "techAllowed", allowed, "bayMW", [0; 2000]);
        planTech = EssOptionValue_core.milp.solve_expansion(data, optTech, solverParams);
        solverOpt(s, hIdx) = planTech.objective;
        assert(abs(planTech.objective - check.optimalMillionGBP(s, hIdx)) <= inputs.solverToleranceMillion, ...
            "H=%.1f h 技术 %d 求解目标 %.8f 与闭式解 %.8f 偏差超限。", ...
            h, s, planTech.objective, check.optimalMillionGBP(s, hIdx));
    end
end
check.solverOptimalMillionGBP = solverOpt;
check.maxSolverDiffMillionGBP = max(abs(solverOpt - check.optimalMillionGBP), [], "all");
end

function data = build_section_4_2_case(inputs, years, p, r, h)
data = struct();
data.name = "section_4_2";
data.discountRate = r;
data.baseMVA = 100;
data.buses = {"送端", "受端"};
data.referenceBus = 1;
data.nodes = [ ...
    0, 0, years(1), 1; ...
    1, years(1), years(2), p; ...
    1, years(1), years(2), 1-p; ...
    2, sum(years(1:2)), years(3), 1; ...
    3, sum(years(1:2)), years(3), 1];

pReq = inputs.lineMW;
nEvents = inputs.annualScarcityHours / h;
data.loadShedCost = inputs.unservedAnnualCostMillion * 1e6 / (pReq * inputs.annualScarcityHours);
data.generators = struct("bus", 1, "maxMW", 3 * pReq, "cost", inputs.offPeakGenCostGBPPerMWh);

line = struct("name", "既有通道", "from", 1, "to", "2", "type", "AC", "x", 0.1, ...
    "limitMW", pReq, "candidate", false, "leadYears", 0, "lifeYears", 40, ...
    "capex", 0, "fixedOm", 0, "interfaceIncrementMW", 0);
line.to = 2;
cand = line;
cand.name = "新建通道";
cand.x = line.x / 2;
cand.limitMW = 2 * pReq;
cand.candidate = true;
cand.leadYears = inputs.lineLeadYears;
unitLineAnn = EssOptionValue_core.planning.annualized_cost(1, inputs.lineLeadYears, 40, 0, r);
cand.capex = inputs.lineAnnualCostMillion * 1e6 / unitLineAnn;
data.branches = [line, cand];

life = sum(years(2:3));
unitEssAnn = EssOptionValue_core.planning.annualized_cost(1, 0, life, 0, r);
techNames = ["BESS", "LDES"];
for s = 1:2
    data.storage(s) = struct( ...
        "name", techNames(s), ...
        "powerCapex", inputs.storageAnnualPowerGBPPerMWYr(s) / unitEssAnn, ...
        "energyCapex", inputs.storageAnnualEnergyGBPPerMWhYr(s) / unitEssAnn, ...
        "leadYears", 0, ...
        "lifeYears", life, ...
        "fixedOm", 0, ...
        "etaCharge", inputs.etaCharge(s), ...
        "etaDischarge", inputs.etaDischarge(s), ...
        "durationMin", 0.5, ...
        "durationMax", 24, ...
        "calRate", 0, ...
        "cycleRate", 0, ...
        "eol", 0.8, ...
        "augCapex", 85000, ...
        "throughputCost", 1e-9);
end

% 每个事件由 2*h 小时谷段回充窗口与 h 小时受端尖峰负荷窗口构成，其余小时零负荷
cycleHours = round(3 * h);
stressMask = false(1, cycleHours + 1);
stressMask((2*round(h)+1):cycleHours) = true;
hourWeight = [nEvents * ones(1, cycleHours), 8760 - nEvents * cycleHours];
previousHour = [cycleHours, 1:(cycleHours-1), cycleHours + 1];
for n = 1:size(data.nodes, 1)
    excessSteps = (n == 2) + 2 * (n == 4);
    wind = zeros(2, numel(hourWeight));
    wind(1, stressMask) = pReq * (1 + excessSteps);
    load = zeros(2, numel(hourWeight));
    load(2, stressMask) = pReq * (1 + excessSteps);
    data.series(n) = struct("windAvailMW", wind, "loadDemandMW", load, ...
        "hourWeight", hourWeight, "previousHour", previousHour);
end
end

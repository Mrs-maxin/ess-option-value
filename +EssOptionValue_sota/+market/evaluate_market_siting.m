function results = evaluate_market_siting(data, options, quotaScale, solverParameters)
% 本函数求解第 4.4 节的统一电价选址并在受限输电网重新优化运行和建线。
arguments
    data (1,1) struct
    options (1,1) struct
    quotaScale (1,1) double {mustBePositive}
    solverParameters (1,1) struct
end
design = options;
design.market = true;
design.bayMW = data.bayMW*quotaScale;
results.market_m1_design = EssOptionValue_core.milp.solve_expansion(data,design,solverParameters);
regulation = design;
regulation.zoneQuotaMW = data.zoneQuotaMW;
regulation.ldesFloorMW = data.ldesFloorMW;
regulation.ldesFloorStartYear = data.ldesFloorStartYear;
regulatedData = data;
regulatedData.storage(2).durationMin = data.ldesDurationMin;
results.market_m2_design = EssOptionValue_core.milp.solve_expansion( ...
    regulatedData,regulation,solverParameters);

evaluation = options;
evaluation.bayMW = design.bayMW;
evaluation.fixedStorage = results.market_m1_design.investment;
results.market_m1_merchant = EssOptionValue_core.milp.solve_expansion(data,evaluation,solverParameters);
evaluation.fixedStorage = results.market_m2_design.investment;
results.market_m2_regulated = EssOptionValue_core.milp.solve_expansion(data,evaluation,solverParameters);
end

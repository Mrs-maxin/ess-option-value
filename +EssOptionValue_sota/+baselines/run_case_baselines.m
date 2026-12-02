function plans = run_case_baselines(data, proposed, solverParameters)
% 本函数在同一源荷场景下计算储能技术、配置位置及衰减假设的对照方案。
arguments
    data (1,1) struct
    proposed (1,1) struct
    solverParameters (1,1) struct
end
options = proposed.options;
noStorage = options;
noStorage.techAllowed(:) = false;
plans = struct();
plans.stoch_no_ess = solve(noStorage);
if data.name == "case2bus_corridor"
    only = options;
    only.techAllowed = [true; false];
    plans.stoch_bess_only = solve(only);
    only.techAllowed = [false; true];
    plans.stoch_ldes_only = solve(only);
end
if data.name == "case6bus_meshed"
    sending = options;
    sending.bayMW(setdiff(1:numel(data.buses),data.sendingBuses)) = 0;
    plans.fixed_sending = solve(sending);
    receiving = options;
    receiving.bayMW(setdiff(1:numel(data.buses),data.receivingBuses)) = 0;
    plans.fixed_receiving = solve(receiving);
    return
end
noLoss = options;
noLoss.degradation = false;
plans.neglect_design = solve(noLoss);
revaluate = options;
revaluate.fixedStorage = plans.neglect_design.investment;
revaluate.fixedLines = plans.neglect_design.lineStarts;
plans.neglect_degradation = solve(revaluate);

    function plan = solve(settings)
        plan = EssOptionValue_core.milp.solve_expansion(data,settings,solverParameters);
    end
end

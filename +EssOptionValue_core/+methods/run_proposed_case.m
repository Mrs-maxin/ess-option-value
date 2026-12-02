function plan = run_proposed_case(data,solverParameters)
% 本函数求解含线路和两类储能投资决策的集中规划。
arguments
    data (1,1) struct
    solverParameters (1,1) struct
end
options = struct("market",false,"degradation",true,"techAllowed",[true; true], ...
    "bayMW",data.bayMW);
plan = EssOptionValue_core.milp.solve_expansion(data,options,solverParameters);
plan.options = options;
end

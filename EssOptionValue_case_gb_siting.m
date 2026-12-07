function runSummary = EssOptionValue_case_gb_siting(projectRoot,paperId)
% 本算例计算英国五区电网储能母线选址，支持结论 C2。
arguments
    projectRoot (1,1) string = string(fileparts(mfilename("fullpath")))
    paperId (1,1) string = ""
end
caseConfig = EssOptionValue_utils.workflow.expansion_case_config( ...
    projectRoot,paperId,"case_gb_siting","英国五区电网储能母线选址","C2","E02",602);
caseConfig.network = "gb_unified_grid";
caseConfig.solverParameters.Backend = "gurobi";
caseConfig.solverParameters.MIPGap = 1e-6;
caseConfig.solverParameters.MIPGapAbs = 1e-3;
runSummary = EssOptionValue_utils.workflow.run_expansion_case(caseConfig);
end

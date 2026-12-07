function runSummary = EssOptionValue_case_gb_duration(projectRoot,paperId)
% 本算例计算英国五区电网连续受阻时长，支持结论 C1。
arguments
    projectRoot (1,1) string = string(fileparts(mfilename("fullpath")))
    paperId (1,1) string = ""
end
caseConfig = EssOptionValue_utils.workflow.expansion_case_config( ...
    projectRoot,paperId,"case_gb_duration","英国五区电网连续受阻时长","C1","E01",201);
caseConfig.network = "gb_unified_grid";
caseConfig.solverParameters.Backend = "gurobi";
caseConfig.solverParameters.MIPGap = 1e-6;
caseConfig.solverParameters.MIPGapAbs = 1e-3;
runSummary = EssOptionValue_utils.workflow.run_expansion_case(caseConfig);
end

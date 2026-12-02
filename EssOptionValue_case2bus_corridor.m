function runSummary = EssOptionValue_case2bus_corridor(projectRoot,paperId)
% 本算例计算两母线跨区输电与储能扩建，支持结论 C1。
arguments
    projectRoot (1,1) string = string(fileparts(mfilename("fullpath")))
    paperId (1,1) string = ""
end
caseConfig = EssOptionValue_utils.workflow.expansion_case_config( ...
    projectRoot,paperId,"case2bus_corridor","两母线跨区输电与储能扩建","C1","E01",201);
runSummary = EssOptionValue_utils.workflow.run_expansion_case(caseConfig);
end

function runSummary = EssOptionValue_case6bus_meshed(projectRoot,paperId)
% 本算例计算六母线交流环网扩建与储能选址，支持结论 C2。
arguments
    projectRoot (1,1) string = string(fileparts(mfilename("fullpath")))
    paperId (1,1) string = ""
end
caseConfig = EssOptionValue_utils.workflow.expansion_case_config( ...
    projectRoot,paperId,"case6bus_meshed","六母线交流环网扩建与储能选址","C2","E02",602);
runSummary = EssOptionValue_utils.workflow.run_expansion_case(caseConfig);
end

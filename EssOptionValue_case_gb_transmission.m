function runSummary = EssOptionValue_case_gb_transmission(projectRoot,paperId)
% 本算例计算英国南北简化主干输电网扩建，支持结论 C3。
arguments
    projectRoot (1,1) string = string(fileparts(mfilename("fullpath")))
    paperId (1,1) string = ""
end
caseConfig = EssOptionValue_utils.workflow.expansion_case_config( ...
    projectRoot,paperId,"case_gb_transmission","英国南北简化主干输电网扩建","C3","E03",2903);
runSummary = EssOptionValue_utils.workflow.run_expansion_case(caseConfig);
end

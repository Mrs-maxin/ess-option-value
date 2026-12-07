function config = expansion_case_config(projectRoot,paperId,name,description,claim,evidence,seed)
% 本函数设置算例路径、入口和 Gurobi 参数。
arguments
    projectRoot (1,1) string
    paperId (1,1) string
    name (1,1) string
    description (1,1) string
    claim (1,1) string
    evidence (1,1) string
    seed (1,1) double
end
[paperResultDir,paperId] = EssOptionValue_utils.workflow.resolve_paper_result_dir(projectRoot,paperId);
config = struct("projectRoot",projectRoot,"paperId",paperId,"name",name, ...
    "network",name,"description",description,"entryFunction","EssOptionValue_"+name, ...
    "dataDir",fullfile(projectRoot,"data",paperId),"cacheDir",fullfile(projectRoot,"cache",name), ...
    "resultDir",fullfile(paperResultDir,name),"claim",claim,"evidenceId",evidence, ...
    "figurePlanId","FP-"+claim,"seed",seed, ...
    "optimizerPriority","gurobi","workflowStatus","completed");
config.figureDir = fullfile(config.resultDir,"figures");
config.command = config.entryFunction + "(pwd," + compose('"%s"',paperId) + ")";
config.solverParameters = struct("Backend","auto","OutputFlag",0,"Method",2,"NodeMethod",2, ...
    "Cuts",0,"Heuristics",0.05,"MIPGap",1e-4,"MIPGapAbs",1e-2, ...
    "FeasibilityTol",1e-6,"IntFeasTol",1e-6,"Seed",seed,"Threads",8);
end

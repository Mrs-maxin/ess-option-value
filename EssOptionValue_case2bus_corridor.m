function runSummary = EssOptionValue_case2bus_corridor(projectRoot, paperId)
%% EssOptionValue_case2bus_corridor
% 两母线跨区受限输电通道基准算例入口，支撑结论 C1 与证据 E01。
%
% 本入口组织两母线送受端系统的多阶段随机输电与异构储能协同扩建流程，
% 检验连续受阻时长、交流侧充放电效率非对称、输电建设工期滞后及分批次
% 电芯容量退化补装对系统期权价值的影响。

if nargin < 1
    projectRoot = string(fileparts(mfilename("fullpath")));
else
    projectRoot = string(projectRoot);
    if ~isscalar(projectRoot) || strlength(projectRoot) == 0
        error("EssOptionValue:case2bus_corridor:InvalidProjectRoot", ...
            "projectRoot must be a nonempty scalar path.");
    end
end

if nargin < 2
    paperId = "";
end
caseConfig = local_case_config(projectRoot, paperId);
tracker = EssOptionValue_utils.workflow.create_step_tracker(9, caseConfig.name);
trackerCleanup = onCleanup(@() tracker.close("aborted"));

runContext = struct();
runContext.invokedAt = string(datetime("now", "Format", "yyyy-MM-dd HH:mm:ss"));
runContext.runState = struct();
runContext.caseData = struct();
runContext.proposedResults = struct();
runContext.baselineResults = struct();
runContext.metrics = struct();
runContext.outputFiles = struct();
runContext.figureOutputs = struct();
failedStage = struct("index", 0, "name", "Initialize case workflow");

try
    failedStage = struct("index", 1, "name", "Define case configuration");
    tracker.update(failedStage.index, failedStage.name);

    failedStage = struct("index", 2, "name", "Prepare directories, seed, and run state");
    tracker.update(failedStage.index, failedStage.name);
    runState = EssOptionValue_utils.workflow.prepare_case_run(caseConfig);
    runContext.runState = runState;

    failedStage = struct("index", 3, "name", "Load and validate data inputs");
    tracker.update(failedStage.index, failedStage.name);
    caseData = EssOptionValue_utils.io.load_case_inputs(caseConfig);
    runContext.caseData = caseData;
    EssOptionValue_utils.workflow.assert_stage_ready( ...
        caseData, failedStage.index, failedStage.name);

    failedStage = struct("index", 4, "name", "Run the proposed method");
    tracker.update(failedStage.index, failedStage.name);
    proposedResults = EssOptionValue_core.methods.run_proposed_case(caseConfig, caseData);
    runContext.proposedResults = proposedResults;
    EssOptionValue_utils.workflow.assert_stage_ready( ...
        proposedResults, failedStage.index, failedStage.name);

    failedStage = struct("index", 5, "name", "Run SOTA or baseline methods");
    tracker.update(failedStage.index, failedStage.name);
    baselineResults = EssOptionValue_sota.baselines.run_case_baselines( ...
        caseConfig, caseData, proposedResults);
    runContext.baselineResults = baselineResults;
    EssOptionValue_utils.workflow.assert_stage_ready( ...
        baselineResults, failedStage.index, failedStage.name);

    failedStage = struct("index", 6, "name", "Evaluate case metrics");
    tracker.update(failedStage.index, failedStage.name);
    metrics = EssOptionValue_core.metrics.evaluate_case_metrics( ...
        caseConfig, proposedResults, baselineResults);
    runContext.metrics = metrics;
    EssOptionValue_utils.workflow.assert_stage_ready( ...
        metrics, failedStage.index, failedStage.name);

    failedStage = struct("index", 7, "name", "Write tables and summary");
    tracker.update(failedStage.index, failedStage.name);
    outputFiles = EssOptionValue_utils.io.write_case_outputs( ...
        caseConfig, caseData, proposedResults, baselineResults, metrics);
    runContext.outputFiles = outputFiles;
    EssOptionValue_utils.workflow.assert_stage_ready( ...
        outputFiles, failedStage.index, failedStage.name);

    failedStage = struct("index", 8, "name", "Export formal case figures");
    tracker.update(failedStage.index, failedStage.name);
    figureOutputs = EssOptionValue_utils.plotting.export_case_figures(caseConfig, metrics);
    runContext.figureOutputs = figureOutputs;
    EssOptionValue_utils.workflow.assert_stage_ready( ...
        figureOutputs, failedStage.index, failedStage.name);

    failedStage = struct("index", 9, "name", ...
        "Finalize run, write manifest, and report evidence registration status");
    tracker.update(failedStage.index, failedStage.name);
    runSummary = EssOptionValue_utils.workflow.finalize_case_run( ...
        caseConfig, runState, caseData, proposedResults, baselineResults, ...
        metrics, outputFiles, figureOutputs);
    EssOptionValue_utils.workflow.assert_stage_ready( ...
        runSummary, failedStage.index, failedStage.name);

    fprintf("Evidence reminder: register %s in 01_IDEA/evidence_map.md when results become formal.\n", ...
        caseConfig.evidenceId);
    tracker.complete();
    clear trackerCleanup
catch runError
    tracker.fail(runError);
    try
        EssOptionValue_utils.workflow.finalize_failed_case_run( ...
            caseConfig, failedStage, runError, runContext);
    catch manifestError
        runError = addCause(runError, manifestError);
    end
    clear trackerCleanup
    rethrow(runError)
end
end

function caseConfig = local_case_config(projectRoot, paperId)
[paperResultDir, paperId] = EssOptionValue_utils.workflow.resolve_paper_result_dir(projectRoot, paperId);
caseConfig = struct();
caseConfig.projectRoot = string(projectRoot);
caseConfig.paperId = paperId;
caseConfig.name = "case2bus_corridor";
caseConfig.network = "two_bus_corridor";
caseConfig.description = "Two-bus sending-receiving corridor multistage co-planning with congestion duration and cohort degradation";
caseConfig.entryFunction = "EssOptionValue_case2bus_corridor";
caseConfig.command = string(sprintf('%s(pwd, "%s")', caseConfig.entryFunction, paperId));
caseConfig.seed = 201;
caseConfig.dataDir = fullfile(projectRoot, "data");
caseConfig.cacheDir = fullfile(projectRoot, "cache", caseConfig.name);
caseConfig.resultDir = fullfile(paperResultDir, caseConfig.name);
caseConfig.figureDir = fullfile(caseConfig.resultDir, "figures");
caseConfig.claim = "C1";
caseConfig.evidenceId = "E01";
caseConfig.contractVersion = "2026.07.12";
caseConfig.lifecycleStage = "zero-to-one-explore";
caseConfig.caseContract = "new-mechanism";
caseConfig.figurePlanId = "FP-C1";
caseConfig.optimizerPriority = ["gurobi", "mosek_direct", "cvx_mosek"];
caseConfig.showTaskWaitbar = usejava("desktop");
caseConfig.workflowStatus = "scaffold";
end

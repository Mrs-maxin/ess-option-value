function runSummary = run_expansion_case(caseConfig)
% 本函数组织算例求解、比较、输出和图件导出。
arguments
    caseConfig (1,1) struct
end
tracker = EssOptionValue_utils.workflow.create_step_tracker(9,caseConfig.name);
trackerCleanup = onCleanup(@() tracker.close("aborted"));
context = struct("invokedAt",string(datetime("now")));
stage = struct("index",0,"name","准备算例");
try
    update_stage(1,"准备算例配置");
    update_stage(2,"准备输出目录及随机种子");
    runState = EssOptionValue_utils.workflow.prepare_case_run(caseConfig);
    context.runState = runState;
    update_stage(3,"读取输入并核对参数");
    caseData = EssOptionValue_utils.io.load_case_inputs(caseConfig);
    context.caseData = caseData;
    data = caseData.input;
    switch caseConfig.name
        case {"case2bus_corridor","case_gb_duration"}
            parameters = data.congestionHours;
        case {"case6bus_meshed","case_gb_siting"}
            parameters = data.sigmaWind;
        case {"case_gb_transmission","case_gb_policy"}
            parameters = data.quotaScale;
        otherwise
            error("EssOptionValue:UnknownCase","算例 %s 缺少时序和对照方案。",caseConfig.name);
    end
    policyStudy = any(data.name == ["case_gb_transmission","case_gb_policy"]);
    if data.name == "case_gb_siting"
        data.bayMW = data.sitingBayMW;
    end
    update_stage(4,"求解集中规划");
    progress = EssOptionValue_utils.ui.create_task_waitbar(caseConfig.description,numel(parameters));
    progressCleanup = onCleanup(@() progress.close());
    studies = repmat(struct("parameter",0,"data",struct(),"solutions",struct()),1,numel(parameters));
    for index = 1:numel(parameters)
        parameter = parameters(index);
        progress.update(index-1,"计算参数 "+string(parameter));
        current = EssOptionValue_utils.io.build_hourly_series(data,parameter);
        if policyStudy
            current.bayMW = data.bayMW*parameter;
        end
        stage = struct("index",4,"name","求解集中规划");
        proposed = EssOptionValue_core.methods.run_proposed_case(current,caseConfig.solverParameters);
        stage = struct("index",5,"name","求解对照方案");
        baselines = EssOptionValue_sota.baselines.run_case_baselines( ...
            current,proposed,caseConfig.solverParameters);
        baselines.proposed = proposed;
        baselines = orderfields(baselines,[find(string(fieldnames(baselines))=="proposed") ...
            1:numel(fieldnames(baselines))-1]);
        if policyStudy
            market = EssOptionValue_sota.market.evaluate_market_siting( ...
                data_with_series(data,current.series),proposed.options,parameter,caseConfig.solverParameters);
            for name = string(fieldnames(market)).'
                baselines.(name) = market.(name);
            end
        end
        studies(index) = struct("parameter",parameter,"data",current,"solutions",baselines);
    end
    progress.update(numel(parameters),"求解结束");
    clear progressCleanup
    context.proposedResults = struct("status","completed");
    context.baselineResults = struct("status","completed");
    update_stage(5,"汇集各对照方案");
    update_stage(6,"计算期权价值和运行指标");
    metrics = EssOptionValue_core.metrics.evaluate_case_metrics(studies);
    metrics.dataVersion = caseData.dataVersion;
    metrics.keyParameters = struct("orderingParameter",parameters,"discountRate",data.discountRate, ...
        "storage",data.storage,"branches",data.branches,"bayMW",data.bayMW);
    metrics.git = current_git_state(caseConfig.projectRoot);
    if caseConfig.network == "gb_unified_grid"
        versions = string(arrayfun(@(run) run.details.version,metrics.solver,UniformOutput=false));
        assert(all(versions == "Gurobi 14.0.0"),"英国五区正式算例需要 Gurobi 14.0.0。");
    end
    if caseConfig.claim == "C1"
        inputs = jsondecode(fileread(fullfile(caseConfig.dataDir,"section_4_2.json")));
        metrics.section42 = EssOptionValue_core.planning.section_4_2_reference(inputs);
        metrics.tables.annual_cost_crossovers = calculate_cost_crossovers(data);
    elseif caseConfig.claim == "C2"
        metrics.tables.ptdf = ptdf_table(data,studies(1).solutions.proposed.network);
        metrics.tables.uncertainty = uncertainty_table(studies);
        metrics.keyParameters.sigmaDemand = data.sigmaDemand;
        metrics.regionalBuses = {data.sendingBuses,data.hubBuses,data.receivingBuses};
    else
        metrics.tables.quota_sensitivity = quota_table(metrics.tables.costs,data);
        metrics.keyParameters.b6LimitMW = data.interface.limitMW;
        metrics.keyParameters.ldesDurationMin = data.ldesDurationMin;
        metrics.keyParameters.bayMW = data.bayMW;
        metrics.keyParameters.zoneQuotaMW = data.zoneQuotaMW;
    end
    context.metrics = struct("status","completed","solver",metrics.solver);
    update_stage(7,"导出结果表格与摘要");
    outputFiles = EssOptionValue_utils.io.write_case_outputs(caseConfig,metrics);
    context.outputFiles = outputFiles;
    update_stage(8,"导出正式图件");
    figureOutputs = EssOptionValue_utils.plotting.export_case_figures(caseConfig,metrics);
    context.figureOutputs = figureOutputs;
    update_stage(9,"保存运行清单");
    runSummary = EssOptionValue_utils.workflow.finalize_case_run(caseConfig,runState,caseData, ...
        context.proposedResults,context.baselineResults,metrics,outputFiles,figureOutputs);
    tracker.complete();
    clear trackerCleanup
catch failure
    tracker.fail(failure);
    try
        EssOptionValue_utils.workflow.finalize_failed_case_run(caseConfig,stage,failure,context);
    catch manifestError
        failure = addCause(failure,manifestError);
    end
    rethrow(failure)
end

    function update_stage(number,name)
        stage = struct("index",number,"name",name);
        tracker.update(number,name);
    end
end

function values = data_with_series(values,series)
values.series = series;
end

function values = ptdf_table(data,network)
base = network.existingAc;
rows = cell(0,7);
before = EssOptionValue_core.network.calculate_ptdf(network,base,data.referenceBus);
candidateAc = network.candidateIndices(network.b(network.candidateIndices)>0);
for commissioned = 1:numel(candidateAc)
    active = [base candidateAc(1:commissioned)];
    after = EssOptionValue_core.network.calculate_ptdf(network,active,data.referenceBus);
    for line = 1:numel(active)
        for bus = 1:numel(data.buses)
            original = NaN;
            if line<=numel(base)
                original = before(line,bus);
            end
            rows(end+1,:) = {commissioned,active(line),bus,string(data.buses{bus}), ...
                original,after(line,bus),after(line,bus)-original}; %#ok<AGROW>
        end
    end
end
values = cell2table(rows,VariableNames=["NewAcCircuits","Branch","Bus","BusName", ...
    "PTDFBefore","PTDFAfter","PTDFChange"]);
end

function values = uncertainty_table(studies)
rows = zeros(numel(studies),5);
for k = 1:numel(studies)
    data = studies(k).data;
    tree = studies(k).solutions.proposed.tree;
    terminal = tree.stageStartYear+tree.stageYears==tree.horizonYears;
    probability = tree.nodeProb(terminal);
    wind = data.windCapacityByNode(terminal).';
    demand = data.peakDemandByNode(terminal).';
    meanWind = probability.'*wind;
    meanDemand = probability.'*demand;
    sigmaWind = sqrt(probability.'*(wind-meanWind).^2)/meanWind;
    sigmaDemand = sqrt(probability.'*(demand-meanDemand).^2)/meanDemand;
    assert(abs(sigmaWind-studies(k).parameter)<1e-10 && abs(sigmaDemand-data.sigmaDemand)<1e-10, ...
        "末期风电和负荷相对离差与输入不符。");
    rows(k,:) = [studies(k).parameter meanWind meanDemand sigmaWind sigmaDemand];
end
assert(max(abs(rows(:,2:3)-rows(1,2:3)),[],"all")<1e-8,"末期风电或负荷期望均值发生变化。");
values = array2table(rows,VariableNames=["Parameter","MeanWindCapacityMW", ...
    "MeanPeakDemandMW","RelativeWindSD","RelativeDemandSD"]);
end

function values = quota_table(costs,data)
isMarket = ismember(costs.Method,["market_m1_merchant","market_m2_regulated"]);
values = costs(isMarket,["Parameter","Method","TotalMillionGBP","OptionLossMillionGBP", ...
    "OptionLossPct","TerminalBuildProbability"]);
for bus = 1:numel(data.bayMW)
    name = "Bus"+string(bus)+"QuotaMW";
    values.(name) = values.Parameter*data.bayMW(bus);
end
for zone = 1:numel(data.zoneQuotaMW)
    name = "Zone"+string(zone)+"QuotaMW";
    values.(name) = repmat(data.zoneQuotaMW(zone),height(values),1);
    values.(name)(values.Method=="market_m1_merchant") = NaN;
end
end

function result = calculate_cost_crossovers(data)
% 本函数按第 4.1 节计算只计资本与固定运维的交点。
storage = data.storage;
lead = [storage.leadYears];
life = [storage.lifeYears];
rate = data.discountRate;
power = EssOptionValue_core.planning.annualized_cost( ...
    [storage.powerCapex],lead,life,[storage.fixedOm],rate);
energy = EssOptionValue_core.planning.annualized_cost( ...
    [storage.energyCapex],lead,life,zeros(size(life)),rate);
absorb = diff(energy.*[storage.etaCharge]);
supply = diff(energy./[storage.etaDischarge]);
assert(absorb<0 && supply<0 && diff(power)>0,"算例造价参数无法给出正值的费用交点。");
result = table(["Absorption";"Supply"],-diff(power)./[absorb;supply], ...
    VariableNames=["Duty","Hours"]);
end

function info = current_git_state(projectRoot)
previous = pwd;
restore = onCleanup(@() cd(previous));
cd(projectRoot);
[code,revision] = system("git rev-parse HEAD");
[statusCode,worktree] = system("git status --short");
assert(code==0 && statusCode==0,"无法读取图件对应的 Git 版本和工作区状态。");
info = struct("revision",strip(string(revision)),"status",strip(string(worktree)));
end

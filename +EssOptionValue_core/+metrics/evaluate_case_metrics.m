function metrics = evaluate_case_metrics(studies)
% 本函数计算折现期望费用、期权价值和配对方案的运行指标。
arguments
    studies (1,:) struct
end
metrics = struct("status","completed");
costRows = {};
capacityRows = {};
lineRows = {};
hourRows = {};
cohortRows = {};
priceRows = {};
solverRows = {};
zoneRows = {};
solverMetadata = struct("parameter",{},"method",{},"details",{});
for study = studies
    data = study.data;
    solutions = study.solutions;
    reference = solutions.stoch_no_ess.objective;
    centralValue = reference-solutions.proposed.objective;
    for method = string(fieldnames(solutions)).'
        plan = solutions.(method);
        probability = plan.tree.nodeProb;
        years = plan.tree.stageYears;
        lastStage = plan.tree.stageStartYear+years==plan.tree.horizonYears;
        lossGBP = plan.objective-solutions.proposed.objective;
        optionValue = reference-plan.objective;
        retained = NaN;
        losses = NaN;
        isDesign = endsWith(method,"_design");
        if isDesign
            lossGBP = NaN;
            optionValue = NaN;
        elseif centralValue>1e-7
            retained = 100*optionValue/centralValue;
            losses = 100*lossGBP/centralValue;
        end
        renewable = 0;
        shed = 0;
        for n = 1:numel(probability)
            operation = plan.operation(n);
            weight = data.series(n).hourWeight(:);
            renewable = renewable+probability(n)*years(n)*sum(operation.pWindCurtail,1)*weight;
            shed = shed+probability(n)*years(n)*sum(operation.pLoadShed,1)*weight;
            for s = 1:numel(data.storage)
                for i = 1:numel(data.buses)
                    capacityRows(end+1,:) = {study.parameter,method,n,probability(n),lastStage(n), ...
                        i,string(data.buses{i}),string(data.storage(s).name), ...
                        plan.investment(n).power(s,i),plan.investment(n).energy(s,i), ...
                        plan.power(s,i,n),plan.energy(s,i,n)}; %#ok<AGROW>
                    for k = 1:size(plan.cohort,2)
                        entry = plan.cohort{s,k,n};
                        if ~isempty(entry) && plan.investment(k).energy(s,i)>1e-8
                            cohortRows(end+1,:) = {study.parameter,method,n,k,s,i, ...
                                entry.beg(i),entry.ending(i),entry.augment(i),entry.throughput(i)}; %#ok<AGROW>
                        end
                    end
                end
            end
            for line = plan.network.candidateIndices
                lineRows(end+1,:) = {study.parameter,method,n,plan.tree.stageStartYear(n), ...
                    probability(n),lastStage(n),line,string(data.branches(line).name), ...
                    plan.lineStarts(line,n),plan.lineActive(line,n)}; %#ok<AGROW>
            end
            if isfield(data,"zoneOfBus")
                for zone = unique(data.zoneOfBus(:)).'
                    zonePower = plan.power(:,data.zoneOfBus==zone,n);
                    quotaMW = NaN;
                    if contains(method,"market_m2")
                        quotaMW = data.zoneQuotaMW(zone);
                    end
                    zoneRows(end+1,:) = {study.parameter,method,n,zone,sum(zonePower(1,:)), ...
                        sum(zonePower(2,:)),quotaMW}; %#ok<AGROW>
                end
            end
            interfaceMW = NaN(1,numel(weight));
            if isfield(data,"interface") && ~isempty(operation.pBranchFlow)
                interfaceMW = data.interface.sign(:).'*operation.pBranchFlow(data.interface.lines,:);
            end
            stressFlow = NaN(1,numel(weight));
            if isfield(data,"stressBranch") && ~isempty(operation.pBranchFlow)
                stressFlow = operation.pBranchFlow(data.stressBranch,:);
            end
            nHours = numel(weight);
            for hour = 1:nHours
                hourRows(end+1,:) = {study.parameter,method,n,hour,weight(hour), ...
                    sum(data.series(n).windAvailMW(:,hour)),sum(data.series(n).loadDemandMW(:,hour)), ...
                    sum(operation.pWindCurtail(:,hour)),sum(operation.pLoadShed(:,hour)), ...
                    sum(operation.pGen(:,hour)),sum(operation.pEssCharge(:,:,hour),"all"), ...
                    sum(operation.pEssDischarge(:,:,hour),"all"),interfaceMW(hour),stressFlow(hour)}; %#ok<AGROW>
                if isfield(plan,"uniformPrices")
                    priceRows(end+1,:) = {study.parameter,method,n,hour,plan.uniformPrices(n,hour)}; %#ok<AGROW>
                end
            end
        end
        c = plan.costComponents;
        p = plan.solver.passes;
        for pass = 1:numel(p)
            solverRows(end+1,:) = {study.parameter,method,pass,p(pass).status, ...
                p(pass).mipGap,p(pass).runtimeSeconds,p(pass).simultaneousCount, ...
                p(pass).maximumSimultaneousMW,p(pass).objectiveMillionGBP}; %#ok<AGROW>
        end
        solverMetadata(end+1) = struct("parameter",study.parameter,"method",method, ...
            "details",plan.solver); %#ok<AGROW>
        buildProbability = sum(any(plan.lineActive(:,lastStage),1).*probability(lastStage).');
        costRows(end+1,:) = {study.parameter,method,plan.objective,c(1),c(2),c(3),c(4),c(5), ...
            c(6),c(7),optionValue,lossGBP,losses,retained,renewable,shed, ...
            buildProbability,p(1).simultaneousCount,p(end).simultaneousCount, ...
            plan.solver.mutuallyExclusivePairs,plan.solver.actualSeconds}; %#ok<AGROW>
    end
end
metrics.tables.costs = as_table(costRows,["Parameter","Method","TotalMillionGBP", ...
    "CapitalMillionGBP","FuelMillionGBP","UnservedMillionGBP","ThroughputMillionGBP", ...
    "AugmentationMillionGBP","TariffMillionGBP","ConnectionMillionGBP", ...
    "OptionValueMillionGBP","OptionLossMillionGBP","OptionLossPct","OptionRetainedPct", ...
    "ExpectedCurtailmentMWh","ExpectedUnservedMWh","TerminalBuildProbability", ...
    "InitialOverlapCount","FinalOverlapCount","MutuallyExclusivePairs","ActualSolverSeconds"]);
metrics.tables.capacity = as_table(capacityRows,["Parameter","Method","Node","Probability", ...
    "Terminal","Bus","BusName","Technology","NewPowerMW","NewEnergyMWh","InServiceMW","UsableMWh"]);
metrics.tables.build_decisions = as_table(lineRows,["Parameter","Method","Node","StartYear", ...
    "Probability","Terminal","Branch","BranchName","Started","InService"]);
metrics.tables.dispatch = as_table(hourRows,["Parameter","Method","Node","Hour","AnnualWeight", ...
    "WindAvailableMW","DemandMW","WindCurtailmentMW","LoadSheddingMW","GenerationMW", ...
    "ChargeMW","DischargeMW","B6FlowMW","MonitoredBranchFlowMW"]);
metrics.tables.cohort_health = as_table(cohortRows,["Parameter","Method","Node","Cohort", ...
    "Technology","Bus","BeginningMWh","EndingMWh","AugmentationMWh","InternalThroughputMWh"]);
metrics.tables.uniform_prices = as_table(priceRows,["Parameter","Method","Node","Hour","PriceGBPPerMWh"]);
metrics.tables.solver_passes = as_table(solverRows,["Parameter","Method","Pass","Status", ...
    "RelativeMIPGap","SolverRuntimeSeconds","OverlapCount","MaximumOverlapMW","ObjectiveMillionGBP"]);
metrics.tables.zonal_capacity = as_table(zoneRows,["Parameter","Method","Node","Zone", ...
    "BatteryMW","LongDurationMW","QuotaMW"]);
metrics.solver = solverMetadata;
metrics.keyParameters = [studies.parameter];
end

function values = as_table(rows,names)
if isempty(rows)
    rows = cell(0,numel(names));
end
values = cell2table(rows,VariableNames=names);
end

function [model, index, costs, tree, network] = assemble_expansion(data, options)
% 本函数组装第 3.1 至 3.6 节的投资和逐小时运行约束。
arguments
    data (1,1) struct
    options (1,1) struct
end
tree = EssOptionValue_core.planning.build_scenario_tree(data.nodes,data.discountRate);
network = EssOptionValue_core.network.build_network(data);
branches = data.branches;
tech = data.storage;
candidate = network.candidateIndices;
if options.market
    candidate = zeros(1,0);
end
busCount = numel(data.buses);
techCount = numel(tech);
nodeCount = numel(tree.nodeProb);
branchCount = numel(branches);
gen = data.generators;
genCount = numel(gen);
bays = options.bayMW(:);
assert(numel(bays)==busCount && all(isfinite(bays) & bays>=0), ...
    "各母线并网功率上限须为有限非负值。");
assert(all([tech.throughputCost]>0) && all([tech.eol]==0.8), ...
    "纯资源成本算例要求正吞吐费用和 80%% 健康度下限。");
costScale = 1e6;
variableCount = 0;
rowCount = 0;
lower = cell(0,1);
upper = cell(0,1);
types = cell(0,1);
objective = cell(0,1);
category = cell(0,1);
rowIds = cell(0,1);
columnIds = cell(0,1);
values = cell(0,1);
rhs = cell(0,1);
sense = cell(0,1);

wp = tree.nodeProb.*tree.operationDiscountWeight;
dp = tree.nodeProb.*tree.discountFactor;
rate = data.discountRate;
lineAnnual = EssOptionValue_core.planning.annualized_cost( ...
    [branches.capex],[branches.leadYears],[branches.lifeYears],[branches.fixedOm],rate);
powerAnnual = EssOptionValue_core.planning.annualized_cost( ...
    [tech.powerCapex],[tech.leadYears],[tech.lifeYears],[tech.fixedOm],rate);
energyAnnual = EssOptionValue_core.planning.annualized_cost( ...
    [tech.energyCapex],[tech.leadYears],[tech.lifeYears],zeros(1,techCount),rate);
powerMax = double(options.techAllowed(:))*bays.';
for n = 1:nodeCount
    index(n).uLineBuild = zeros(branchCount,1);
    index(n).zLineActive = zeros(branchCount,1);
    index(n).dEssPowerCap = zeros(techCount,busCount);
    index(n).dEssEnergyCap = zeros(techCount,busCount);
end
for n = 1:nodeCount
    a = tree.stageStartYear(n);
    available = false(1,numel(candidate));
    children = find(tree.parentNode==n);
    for cIdx = 1:numel(candidate)
        lead = branches(candidate(cIdx)).leadYears;
        if a + lead < tree.horizonYears
            commDesc = find(cellfun(@(p) ismember(n,p),tree.ancestorNodes) & ...
                (tree.stageStartYear - a >= lead));
            if isempty(children)
                available(cIdx) = ~isempty(commDesc);
            else
                coveredByChild = false(size(commDesc));
                for chNode = children(:).'
                    coveredByChild = coveredByChild | ...
                        (cellfun(@(p) ismember(chNode,p),tree.ancestorNodes(commDesc)) & ...
                        (tree.stageStartYear(commDesc) - tree.stageStartYear(chNode) >= lead));
                end
                available(cIdx) = any(~coveredByChild);
            end
        end
    end
    index(n).uLineBuild(candidate) = variables([numel(candidate) 1],0,available.',0,0,'B');
    if isfield(options,"fixedLines") && ~isempty(candidate)
        fix_investment(options.fixedLines(candidate,n));
    end
    index(n).zLineActive(candidate) = variables([numel(candidate) 1],0,1, ...
        wp(n)*lineAnnual(candidate).',1,'C');
    canBuild = false(techCount,1);
    for s = 1:techCount
        commissioning = a+tech(s).leadYears;
        descendant = cellfun(@(path) ismember(n,path),tree.ancestorNodes);
        canBuild(s) = any(descendant & tree.stageStartYear>=commissioning & ...
            tree.stageStartYear+tree.stageYears<=commissioning+tech(s).lifeYears);
    end
    powerUpper = powerMax.*canBuild;
    energyUpper = powerUpper.*([tech.durationMax]./[tech.etaDischarge]).';
    connection = zeros(techCount,busCount);
    if options.market
        connection = repmat(dp(n)*data.connCapexPerMW(:).',techCount,1);
    end
    index(n).dEssPowerCap = variables(size(powerUpper),0,powerUpper,connection,7,'C');
    if isfield(options,"fixedStorage")
        fix_investment(options.fixedStorage(n).power);
    end
    index(n).dEssEnergyCap = variables(size(energyUpper),0,energyUpper,0,0,'C');
    if isfield(options,"fixedStorage")
        fix_investment(options.fixedStorage(n).energy);
    end
    for s = 1:techCount
        power = index(n).dEssPowerCap(s,:);
        energy = index(n).dEssEnergyCap(s,:);
        eta = tech(s).etaDischarge;
        add_rows('<',zeros(busCount,1),{power,energy}, ...
            [tech(s).durationMin -eta*tech(s).eol]);
        add_rows('<',zeros(busCount,1),{energy,power},[eta -tech(s).durationMax]);
    end
end

for n = 1:nodeCount
    path = tree.ancestorNodes{n};
    a = tree.stageStartYear(n);
    years = tree.stageYears(n);
    for line = candidate
        starts = arrayfun(@(k) index(k).uLineBuild(line),path);
        eligible = a-tree.stageStartYear(path)>=branches(line).leadYears;
        add_rows('<',1,num2cell(starts),ones(1,numel(starts)));
        add_rows('=',0,[{index(n).zLineActive(line)} num2cell(starts(eligible))], ...
            [1 -ones(1,nnz(eligible))]);
        previous = network.parallelPredecessor(line);
        if previous > 0
            priorStarts = arrayfun(@(k) index(k).uLineBuild(previous),path);
            add_rows('<',0,[{index(n).uLineBuild(line)} num2cell(priorStarts)], ...
                [1 -ones(1,numel(path))]);
        end
    end

    stationPower = variables([techCount busCount],0,powerMax,0,0,'C');
    stationEnergy = variables([techCount busCount],0,Inf,0,0,'C');
    index(n).essPowerCapAvail = stationPower;
    index(n).essEnergyCapAvail = stationEnergy;
    index(n).cohort = cell(techCount,nodeCount);
    tariff = zeros(1,busCount);
    if options.market
        tariff = data.tnuosAnnualRatePerMW(:).';
    end
    for i = 1:busCount
        add_rows('<',bays(i),num2cell(stationPower(:,i).'),ones(1,techCount));
    end
    if options.market && isfield(options,"zoneQuotaMW")
        for zone = 1:numel(options.zoneQuotaMW)
            zonePower = stationPower(:, data.zoneOfBus==zone);
            add_rows('<',options.zoneQuotaMW(zone),num2cell(zonePower(:).'), ...
                ones(1,numel(zonePower)));
        end
    end
    if options.market && isfield(options,"ldesFloorMW") && ...
            a >= options.ldesFloorStartYear
        add_rows('>',options.ldesFloorMW,num2cell(stationPower(2,:)),ones(1,busCount));
    end

    series = data.series(n);
    timeCount = size(series.windAvailMW,2);
    hourWeight = series.hourWeight(:).';
    previousHour = series.previousHour(:).';
    assert(isequal(size(series.windAvailMW),[busCount timeCount]) && ...
        isequal(size(series.loadDemandMW),[busCount timeCount]) && ...
        all(isfinite(series.windAvailMW) & series.windAvailMW>=0,"all") && ...
        all(isfinite(series.loadDemandMW) & series.loadDemandMW>=0,"all"), ...
        "节点 %d 的风电出力或负荷时序维度及取值错误。",n);
    assert(numel(hourWeight)==timeCount && all(hourWeight>0) && ...
        abs(sum(hourWeight)-8760)<1e-8 && isequal(sort(previousHour),1:timeCount), ...
        "节点 %d 的代表年小时数或时段衔接关系错误。",n);
    hourlyCost = wp(n)*hourWeight;
    local = struct();
    local.pGen = variables([genCount timeCount],0,[gen.maxMW].', ...
        [gen.cost].'*hourlyCost,2,'C');
    local.pWindCurtail = variables([busCount timeCount],0,series.windAvailMW,0,0,'C');
    local.pLoadShed = variables([busCount timeCount],0,series.loadDemandMW, ...
        data.loadShedCost*hourlyCost,3,'C');
    local.pEssCharge = variables([techCount busCount timeCount],0,Inf, ...
        reshape([tech.throughputCost],[],1,1).*reshape(hourlyCost,1,1,[]),4,'C');
    local.pEssDischarge = variables([techCount busCount timeCount],0,Inf, ...
        reshape([tech.throughputCost],[],1,1).*reshape(hourlyCost,1,1,[]),4,'C');
    local.eEssStored = variables([techCount busCount timeCount],0,Inf,0,0,'C');
    local.pBranchFlow = zeros(0,timeCount);
    if ~options.market
        flowUpper = [branches.limitMW].';
        local.pBranchFlow = variables([branchCount timeCount],-flowUpper,flowUpper,0,0,'C');
        lowerAngle = -Inf(busCount,1);
        upperAngle = Inf(busCount,1);
        lowerAngle(data.referenceBus) = 0;
        upperAngle(data.referenceBus) = 0;
        angles = variables([busCount timeCount],lowerAngle,upperAngle,0,0,'C');
        add_network_constraints(local.pBranchFlow,angles,index(n).zLineActive);
    end
    index(n).operation = local;
    powerRhs = series.loadDemandMW-series.windAvailMW;
    if options.market
        busGroups = {1:busCount};
    else
        busGroups = num2cell(1:busCount);
    end
    for busGroup = reshape(busGroups,1,[])
        buses = busGroup{1};
        gens = find(ismember([gen.bus],buses));
        discharge = reshape(local.pEssDischarge(:,buses,:),[],timeCount);
        charge = reshape(local.pEssCharge(:,buses,:),[],timeCount);
        connected = find(any(network.incidence(buses,:),1));
        terms = [num2cell(local.pGen(gens,:),2); num2cell(local.pLoadShed(buses,:),2); ...
            num2cell(local.pWindCurtail(buses,:),2); num2cell(discharge,2); num2cell(charge,2)];
        coefficients = [ones(1,numel(gens)+numel(buses)) ...
            -ones(1,numel(buses)) ones(1,size(discharge,1)) -ones(1,size(charge,1))];
        if ~options.market
            terms = [terms; num2cell(local.pBranchFlow(connected,:),2)];
            coefficients = [coefficients -full(network.incidence(buses,connected))];
        end
        rows = add_rows('=',sum(powerRhs(buses,:),1),terms,coefficients);
        index(n).balanceRows(buses,:) = repmat(rows.',numel(buses),1);
    end

    for s = 1:techCount
        t = tech(s);
        commissioning = tree.stageStartYear(path)+t.leadYears;
        active = path(commissioning<=a & a+years<=commissioning+t.lifeYears);
        powers = cell(1,numel(active));
        energyTerms = cell(1,2*numel(active));
        throughputTerms = cell(1,numel(active));
        for cohortIndex = 1:numel(active)
            k = active(cohortIndex);
            originalPower = index(k).dEssPowerCap(s,:);
            originalEnergy = index(k).dEssEnergyCap(s,:);
            previous = [];
            if n > 1
                previous = index(tree.parentNode(n)).cohort{s,k};
            end
            beg = variables([1 busCount],0,Inf,0,0,'C');
            ending = variables([1 busCount],0,Inf,0,0,'C');
            augment = variables([1 busCount],0,Inf,dp(n)*t.augCapex,5,'C');
            throughput = variables([1 busCount],0,Inf,0,0,'C');
            index(n).cohort{s,k} = struct("beg",beg,"ending",ending, ...
                "augment",augment,"throughput",throughput);
            if isempty(previous)
                add_rows('=',zeros(busCount,1),{beg,originalEnergy},[1 -1]);
                add_rows('=',zeros(busCount,1),{augment},1);
            else
                add_rows('=',zeros(busCount,1),{beg,previous.ending,augment},[1 -1 -1]);
            end
            retentionFloor = t.eol;
            calendarLoss = t.calRate*years*double(options.degradation);
            cycleLoss = t.cycleRate*double(options.degradation);
            add_rows('=',zeros(busCount,1),{ending,beg,originalEnergy,throughput}, ...
                [1 -1 calendarLoss cycleLoss]);
            add_rows('<',zeros(busCount,1),{originalEnergy,ending},[retentionFloor -1]);
            add_rows('<',zeros(busCount,1),{beg,originalEnergy},[1 -1]);
            add_rows('<',zeros(busCount,1),{ending,beg},[1 -1]);
            charge_cost(originalPower,wp(n)*powerAnnual(s),1);
            charge_cost(originalEnergy,wp(n)*energyAnnual(s),1);
            powers{cohortIndex} = originalPower;
            energyTerms(2*cohortIndex-1:2*cohortIndex) = {beg,ending};
            throughputTerms{cohortIndex} = throughput;
        end
        add_rows('=',zeros(busCount,1),[{stationPower(s,:)} powers], ...
            [1 -ones(1,numel(powers))]);
        add_rows('=',zeros(busCount,1),[{stationEnergy(s,:)} energyTerms], ...
            [1 -0.5*ones(1,numel(energyTerms))]);
        charge_cost(stationPower(s,:),wp(n)*tariff,6);
        for i = 1:busCount
            ch = reshape(local.pEssCharge(s,i,:),1,[]);
            dis = reshape(local.pEssDischarge(s,i,:),1,[]);
            stored = reshape(local.eEssStored(s,i,:),1,[]);
            add_rows('<',zeros(timeCount,1),{ch,dis,stationPower(s,i)},[1 1 -1]);
            add_rows('<',zeros(timeCount,1),{stored,stationEnergy(s,i)},[1 -1]);
            add_rows('=',zeros(timeCount,1),{stored,stored(previousHour),ch,dis}, ...
                [1 -1 -t.etaCharge 1/t.etaDischarge]);
            cohortThroughput = cellfun(@(columns) columns(i),throughputTerms);
            add_rows('=',0,[num2cell(cohortThroughput) num2cell(ch) num2cell(dis)], ...
                [ones(1,numel(active)) -years/2*hourWeight*t.etaCharge ...
                -years/2*hourWeight/t.etaDischarge]);
        end
    end
end

model.A = sparse(vertcat(rowIds{:}),vertcat(columnIds{:}),vertcat(values{:}),rowCount,variableCount);
model.rhs = vertcat(rhs{:});
model.sense = vertcat(sense{:});
model.lb = vertcat(lower{:});
model.ub = vertcat(upper{:});
model.vtype = vertcat(types{:});
costs = sparse(variableCount,7);
for j = 1:numel(objective)
    charge = objective{j};
    costs = costs + sparse(charge.indices,repmat(category{j},numel(charge.indices),1), ...
        charge.amount(:)/costScale,variableCount,7);
end
model.obj = full(sum(costs,2));
model.modelsense = 'min';

    function ids = variables(dimensions, lb, ub, cost, component, type)
        quantity = prod(dimensions);
        ids = reshape(variableCount+(1:quantity),dimensions);
        variableCount = variableCount+quantity;
        bounds = zeros(dimensions);
        lower{end+1,1} = reshape(lb+bounds,[],1);
        upper{end+1,1} = reshape(ub+bounds,[],1);
        types{end+1,1} = repmat(type,quantity,1);
        charge_cost(ids,cost+bounds,component);
    end

    function charge_cost(ids, amount, component)
        if component>0 && any(amount~=0,"all")
            objective{end+1,1} = struct("indices",ids(:), ...
                "amount",reshape(amount+zeros(size(ids)),[],1));
            category{end+1,1} = component;
        end
    end

    function fix_investment(amounts)
        amounts = amounts(:);
        lb = lower{end};
        ub = upper{end};
        assert(numel(amounts)==numel(lb) && all(amounts>=lb-1e-6 & amounts<=ub+1e-6), ...
            "固定投资超过允许的上下界或维度不符。");
        amounts = max(lb,min(ub,amounts));
        lower{end} = amounts;
        upper{end} = amounts;
    end

    function rows = add_rows(relation, bound, terms, coefficients)
        quantity = numel(bound);
        rows = (rowCount+(1:quantity)).';
        rowCount = rowCount+quantity;
        count = numel(terms);
        columns = zeros(quantity,count);
        for term = 1:count
            columns(:,term) = terms{term}(:);
        end
        weights = zeros(quantity,count)+coefficients(:).';
        keep = weights~=0;
        rowMatrix = repmat(rows,1,count);
        rowIds{end+1,1} = reshape(rowMatrix(keep),[],1);
        columnIds{end+1,1} = reshape(columns(keep),[],1);
        values{end+1,1} = reshape(weights(keep),[],1);
        rhs{end+1,1} = bound(:);
        sense{end+1,1} = repmat(relation,quantity,1);
    end

    function add_network_constraints(flow, angles, active)
        zerosHour = zeros(timeCount,1);
        for line = network.existingAc
            b = network.b(line);
            add_rows('=',zerosHour,{flow(line,:),angles(branches(line).from,:), ...
                angles(branches(line).to,:)},[1 -b b]);
        end
        for line = candidate
            limit = branches(line).limitMW;
            add_rows('<',zerosHour,{flow(line,:),active(line)},[1 -limit]);
            add_rows('<',zerosHour,{flow(line,:),active(line)},[-1 -limit]);
            if network.isAc(line)
                bigM = network.bigM(line);
                b = network.b(line);
                terms = {flow(line,:),angles(branches(line).from,:), ...
                    angles(branches(line).to,:),active(line)};
                add_rows('<',bigM+zerosHour,terms,[1 -b b bigM]);
                add_rows('<',bigM+zerosHour,terms,[-1 b -b bigM]);
            end
        end
        if isfield(data,"interface")
            section = data.interface;
            upgrades = intersect(section.lines,candidate,"stable");
            terms = [num2cell(flow(section.lines,:),2).' num2cell(active(upgrades).')];
            increments = -[branches(upgrades).interfaceIncrementMW];
            add_rows('<',section.limitMW+zerosHour,terms,[section.sign(:).' increments]);
            add_rows('<',section.limitMW+zerosHour,terms,[-section.sign(:).' increments]);
        end
    end
end

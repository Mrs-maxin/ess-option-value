function data = build_hourly_series(data, parameter)
% 本函数按登记参数生成保持时间先后关系的节点运行小时序列。
arguments
    data (1,1) struct
    parameter (1,1) double
end
busCount = numel(data.buses);
nodeCount = size(data.nodes, 1);
if data.name == "case_gb_duration"
    data = gb_duration_series(data, parameter);
    return
end
if data.name == "case2bus_corridor"
    eventCount = data.annualCongestedHours / parameter;
    assert(abs(eventCount - round(eventCount)) < 1e-9, ...
        "两母线算例单次受阻时长 %.4g 须整除全年总受阻小时数 %.4g。", ...
        parameter, data.annualCongestedHours);
    eventCount = round(eventCount);
    recoveryHours = round(data.recoveryMultiple * parameter);
    hours = 1:(recoveryHours + parameter);
    stress = [hours > recoveryHours, false];
    activeTotal = eventCount * numel(hours);
    assert(activeTotal < 8760, "事件循环总小时数 %d 超出代表年 8760 h。", activeTotal);
    hourWeight = [eventCount * ones(1, numel(hours)), 8760 - activeTotal];
    previousHour = [numel(hours), 1:(numel(hours)-1), numel(hours) + 1];
    wind = zeros(busCount, numel(hourWeight));
    load = wind;
    for n = 1:nodeCount
        high = ismember(n, data.highGrowthNodes(:).');
        wind(1, :) = data.windBaseMW;
        wind(1, stress) = data.windBaseMW + high * (data.windStressMW - data.windBaseMW);
        load(2, :) = data.nightDemandMW;
        if high
            load(2, stress) = data.demandStressMW;
        else
            load(2, stress) = data.demandLowMW;
        end
        data.series(n) = series(wind, load, hourWeight, previousHour);
    end
    return
end

% 六母线与英国算例均采用四个独立周期衔接的代表气象块，总长 144 h，对应代表年 8760 h
assert(data.weatherDays == 6, "多日代表块配置要求 weatherDays 取 6，对应 144 h。");
b1 = 0:47;
b2 = 0:23;
b3 = 0:47;
b4 = 0:23;
prevHour = [48, 1:47, 72, 49:71, 120, 73:119, 144, 121:143];
% 四个代表块全年折算小时数依次为 1056 h、2160 h、864 h 与 4680 h，总和等于 8760 h
hourWeight = [repmat(1056/48, 1, 48), repmat(2160/24, 1, 24), ...
    repmat(864/48, 1, 48), repmat(4680/24, 1, 24)];

d1 = 0.5 + 0.5 * cos(2 * pi * (mod(b1, 24) - 18) / 24);
d2 = 0.5 + 0.5 * cos(2 * pi * (mod(b2, 24) - 18) / 24);
d3 = 0.5 + 0.5 * cos(2 * pi * (mod(b3, 24) - 18) / 24);
d4 = 0.5 + 0.5 * cos(2 * pi * (mod(b4, 24) - 18) / 24);
windCapacity = data.windCapacityMW(:);
peakDemand = data.peakDemandMW(:);

if data.name == "case6bus_meshed"
    w1 = 0.58 + 0.36 * cos(2 * pi * (b1 - 10) / 48);
    w2 = 0.56 + 0.36 * cos(2 * pi * (b2 - 4) / 24);
    w3 = 0.16 + 0.10 * cos(2 * pi * b3 / 48);
    w4 = 0.44 + 0.22 * cos(2 * pi * (b4 - 6) / 24);
    windProfile = min(0.98, max(0.04, [w1, w2, w3, w4]));
    loadProfile = [0.90 * (0.59 + 0.41 * d1), 0.84 * (0.59 + 0.41 * d2), ...
        0.98 * (0.59 + 0.41 * d3), 0.78 * (0.59 + 0.41 * d4)];
    stages = [0.80, 0.91, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0];
    deviationsWind = [0, 0, 0, -1, -1, 1, 1, -1, -1, 1, 1];
    deviationsDemand = [0, 0, 0, -1, 1, -1, 1, -1, 1, -1, 1];
    for n = 1:nodeCount
        nodeWindCapacity = windCapacity * stages(n) * (1 + deviationsWind(n) * parameter);
        nodePeakDemand = peakDemand * stages(n) * (1 + deviationsDemand(n) * data.sigmaDemand);
        data.series(n) = series(nodeWindCapacity * windProfile, nodePeakDemand * loadProfile, ...
            hourWeight, prevHour);
        data.windCapacityByNode(n) = sum(nodeWindCapacity);
        data.peakDemandByNode(n) = sum(nodePeakDemand) * max(loadProfile);
    end
else
    % 英国算例四个独立周期代表块依次表征跨日北海持续强风、短周期大西洋锋面大风、冬季双日静风严寒高荷与春秋季常规工况
    w1 = 0.54 + 0.42 * cos(2 * pi * (b1 - 12) / 48);
    w2 = 0.55 + 0.40 * cos(2 * pi * (b2 - 3) / 24);
    w3 = 0.11 + 0.06 * cos(2 * pi * b3 / 48);
    w4 = 0.42 + 0.24 * cos(2 * pi * (b4 - 5) / 24);
    windProfile = min(0.98, max(0.03, [w1, w2, w3, w4]));
    loadProfile = [0.88 * (0.62 + 0.38 * d1), 0.85 * (0.62 + 0.38 * d2), ...
        1.00 * (0.62 + 0.38 * d3), 0.76 * (0.62 + 0.38 * d4)];
    growthWind = [0.70, 0.82, 1.18, 0.84, 1.34, 0.90, 1.38, 0.92];
    growthDemand = [0.86, 0.94, 1.06, 0.98, 1.14, 1.01, 1.16, 1.02];
    if any(data.name == ["case_gb_siting","case_gb_policy"])
        sigmaWind = parameter;
        if data.name == "case_gb_policy"
            sigmaWind = data.policySigmaWind;
        end
        tree = EssOptionValue_core.planning.build_scenario_tree(data.nodes,data.discountRate);
        probabilityHigh = sum(tree.nodeProb(tree.stageStartYear == 5 & ...
            ismember((1:nodeCount).',data.highGrowthNodes)));
        high = ismember(1:nodeCount,data.highGrowthNodes);
        revealed = tree.stageStartYear.' >= 5;
        deviation = revealed .* (high - probabilityHigh) / sqrt(probabilityHigh*(1-probabilityHigh));
        for year = unique(tree.stageStartYear(revealed)).'
            stage = tree.stageStartYear.' == year;
            probabilities = tree.nodeProb(stage).';
            growthWind(stage) = sum(probabilities .* growthWind(stage));
            if data.name == "case_gb_siting"
                growthDemand(stage) = sum(probabilities .* growthDemand(stage));
            end
        end
        growthWind = growthWind .* (1 + sigmaWind*deviation);
        if data.name == "case_gb_siting"
            growthDemand = growthDemand .* (1 + data.sigmaDemand*deviation);
        end
        data.windCapacityByNode = growthWind*sum(windCapacity);
        data.peakDemandByNode = growthDemand*sum(peakDemand)*max(loadProfile);
    end
    for n = 1:nodeCount
        data.series(n) = series(growthWind(n) * windCapacity * windProfile, ...
            growthDemand(n) * peakDemand * loadProfile, ...
            hourWeight, prevHour);
    end
end
end

function data = gb_duration_series(data, hours)
% 每个受阻事件之前安排两倍时长的恢复期，其余小时构成独立常规工况。
events = data.annualCongestedHours / hours;
assert(events == round(events), "受阻时长须整除全年受阻小时数。");
recoveryHours = data.recoveryMultiple * hours;
eventHours = recoveryHours + hours;
remainingHours = 8760 - events*eventHours;
assert(remainingHours > 0, "受阻与恢复时段必须留出全年常规运行小时。");
weights = [repmat(events,1,eventHours), remainingHours];
previous = [eventHours, 1:(eventHours-1), eventHours+1];
weather = data.durationWeather;
for n = 1:size(data.nodes,1)
    high = ismember(n,data.highGrowthNodes);
    stressDemand = weather.lowStressDemand;
    if high
        stressDemand = weather.highStressDemand;
        if data.nodes(n,2) >= 10
            stressDemand = weather.highLateStressDemand;
        end
    end
    wind = data.windCapacityMW(:)*[repmat(weather.recoveryWind,1,recoveryHours), ...
        repmat(weather.stressWind,1,hours),weather.normalWind];
    load = data.peakDemandMW(:)*[repmat(weather.recoveryDemand,1,recoveryHours), ...
        repmat(stressDemand,1,hours),weather.normalDemand];
    data.series(n) = series(wind,load,weights,previous);
end
end

function values = series(wind, load, hourWeight, previousHour)
values = struct("windAvailMW", wind, "loadDemandMW", load, ...
    "hourWeight", hourWeight, "previousHour", previousHour);
end

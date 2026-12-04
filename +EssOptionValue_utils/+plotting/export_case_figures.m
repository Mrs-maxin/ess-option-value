function outputs = export_case_figures(config,metrics)
% 本函数按图表计划导出各算例的独立子图和绘图数据。
arguments
    config (1,1) struct
    metrics (1,1) struct
end
costs = metrics.tables.costs;
files = strings(0,1);
source = fullfile(config.resultDir,"costs.csv");
comparison = "sota-comparison";
sensitivity = "sensitivity-ablation";
switch config.claim
    case "C1"
        methods = ["proposed","stoch_no_ess","stoch_bess_only", ...
            "stoch_ldes_only","neglect_degradation"];
        plotData = select_costs(costs,methods,"OptionValueMillionGBP");
        reference = metrics.tables.annual_cost_crossovers;
        referenceRows = table(reference.Hours,"annual_cost_"+reference.Duty, ...
            NaN(height(reference),1),VariableNames=["Parameter","Method","Value"]);
        plotData = [plotData;referenceRows];
        export_lines("FP_C1",plotData,methods,"连续受阻时长","h","系统期权价值","百万英镑", ...
            comparison,source,"两母线跨区输电与储能扩建", ...
            "连续输电受阻时长如何改变各技术的延建期权价值");
    case "C2"
        capacity = metrics.tables.capacity;
        capacity = capacity(capacity.Terminal & capacity.Method=="proposed",:);
        buses = metrics.regionalBuses;
        tech = ["BESS","LDES"];
        keys = ["sending_bess","sending_ldes","hub_bess","hub_ldes","receiving_bess","receiving_ldes"];
        parameters = unique(capacity.Parameter);
        plotData = table();
        for region = 1:numel(buses)
            for technology = 1:numel(tech)
                key = keys((region-1)*2+technology);
                selected = capacity(ismember(capacity.Bus,buses{region}) & capacity.Technology==tech(technology),:);
                power = zeros(numel(parameters),1);
                for k = 1:numel(parameters)
                    node = selected.Parameter==parameters(k);
                    power(k) = sum(selected.Probability(node).*selected.InServiceMW(node));
                end
                plotData = [plotData; table(100*parameters,repmat(key,numel(parameters),1),power, ...
                    VariableNames=["Parameter","Method","Value"])]; %#ok<AGROW>
            end
        end
        export_lines("FP_C2",plotData,keys,"风电装机相对标准差","%","期望在运储能功率","MW", ...
            sensitivity,fullfile(config.resultDir,"capacity.csv"),"六母线交流环网储能选址", ...
            "风电装机相对标准差如何改变各区域的储能配置");
        methods = ["proposed","fixed_sending","fixed_receiving"];
        plotData = select_costs(costs,methods,"OptionValueMillionGBP");
        plotData.Parameter = 100*plotData.Parameter;
        export_lines("FP_C2b",plotData,methods,"风电装机相对标准差","%","系统期权价值","百万英镑", ...
            sensitivity,source,"六母线交流环网储能选址", ...
            "固定储能位置如何改变系统期权价值");
    case "C3"
        methods = ["proposed","neglect_degradation","market_m1_merchant", ...
            "market_m2_regulated","stoch_no_ess"];
        comparisonCosts = costs(costs.Parameter==1 & ismember(costs.Method,methods),:);
        [known,order] = ismember(methods,comparisonCosts.Method);
        assert(all(known),"英国基准配额工况缺少费用比较方案。");
        comparisonCosts = comparisonCosts(order,:);
        columns = ["CapitalMillionGBP","FuelMillionGBP","UnservedMillionGBP", ...
            "ThroughputMillionGBP","AugmentationMillionGBP"];
        plotData = comparisonCosts(:,["Method",columns]);
        labels = ["资本与固定运维","常规发电","切负荷","充放电运维","电芯补装"];
        export_bars("FP_C3",plotData,methods,labels,"折现期望总费用","百万英镑","stacked", ...
            "各方案如何改变英国南北简化主干网的费用构成");
        if all(isfinite(comparisonCosts.OptionRetainedPct))
            plotData = comparisonCosts(:,["Method","OptionRetainedPct","TerminalBuildProbability"]);
            plotData.TerminalBuildProbability = 100*plotData.TerminalBuildProbability;
            labels = ["期权价值保留率","末期存在线路投运的概率"];
            axisQuantity = "期权价值保留率与线路投运概率";
        else
            plotData = comparisonCosts(:,["Method","TerminalBuildProbability"]);
            plotData.TerminalBuildProbability = 100*plotData.TerminalBuildProbability;
            labels = "末期存在线路投运的概率";
            axisQuantity = "末期存在线路投运的概率";
        end
        export_bars("FP_C3b",plotData,methods,labels,axisQuantity,"%", ...
            "grouped","各方案如何改变延建期权价值和末期线路投运概率");
end
outputs = struct("status","completed","files",unique(files,"stable"),"warnings",strings(0,1));

    function export_lines(id,plotData,methods,xLabel,xUnit,yLabel,yUnit,role,sourceFile,object,question)
        fig = EssOptionValue_utils.plotting.create_figure("single-column", ...
            "Visible","off","AspectRatio",1.03);
        ax = axes(fig);
        hold(ax,"on");
        for method = methods
            group = sortrows(plotData(plotData.Method==method,:),"Parameter");
            style = EssOptionValue_utils.plotting.methodStyle(method);
            curve = EssOptionValue_utils.plotting.plot_method_line(ax,group.Parameter,group.Value,method, ...
                "DisplayName",chinese(style.label));
            if id == "FP_C2" && any(method == ["receiving_bess","receiving_ldes"])
                % 两类储能在受端装机相同时，交错标记保留两条曲线的标识。
                indices = curve.MarkerIndices;
                offset = 1 + (method == "receiving_ldes" && numel(indices) > 1);
                curve.MarkerIndices = indices(offset:2:end);
            end
        end
        if id=="FP_C1"
            reference = plotData(startsWith(plotData.Method,"annual_cost_"),:);
            for k = 1:height(reference)
                xline(ax,reference.Parameter(k),":","Color",[0.3 0.3 0.3], ...
                    "LineWidth",0.75,"HandleVisibility","off");
            end
        end
        xlabel(ax,quantity_label(xLabel,xUnit),"Interpreter","tex");
        ylabel(ax,quantity_label(yLabel,yUnit),"Interpreter","tex");
        EssOptionValue_utils.plotting.place_legend(ax,"Location","northoutside", ...
            "NumColumns",2,"Interpreter","tex");
        save_bundle(fig,id,plotData,methods,yLabel+" "+yUnit,role,sourceFile,object, ...
            question,"single-column","横坐标为"+xLabel+"，单位为"+xUnit+"。纵坐标为"+yLabel+"，单位为"+yUnit+"。");
    end

    function export_bars(id,plotData,methods,labels,yLabel,yUnit,layout,question)
        fig = EssOptionValue_utils.plotting.create_figure("double-column", ...
            "Visible","off","AspectRatio",0.43);
        ax = axes(fig);
        hold(ax,"on");
        values = plotData{:,2:end};
        bars = bar(ax,1:numel(methods),values,layout);
        if layout == "grouped"
            colors = [0 114 178; 0 158 115]/255;
        else
            colors = [31 119 180; 0 158 115; 195 39 43; 230 159 0; 123 50 148]/255;
        end
        for k = 1:numel(bars)
            bars(k).FaceColor = colors(k,:);
            bars(k).EdgeColor = "k";
            bars(k).DisplayName = chinese(labels(k));
        end
        labelsForTicks = strings(size(methods));
        for k = 1:numel(methods)
            style = EssOptionValue_utils.plotting.methodStyle(methods(k));
            labelsForTicks(k) = chinese(style.label);
        end
        ax.XTick = 1:numel(methods);
        ax.XTickLabel = labelsForTicks;
        ax.TickLabelInterpreter = "tex";
        ax.XLim = [0.45 numel(methods)+0.55];
        ylabel(ax,quantity_label(yLabel,yUnit),"Interpreter","tex");
        EssOptionValue_utils.plotting.place_legend(ax,"Location","northoutside", ...
            "NumColumns",min(numel(labels),3),"Interpreter","tex");
        drawnow;
        bar_hatching(ax,bars,values,layout);
        save_bundle(fig,id,plotData,methods,yLabel+" "+yUnit,comparison,source, ...
            "英国南北简化主干输电网",question,"double-column", ...
            "基准并网配额下的"+strjoin(labels,"、")+"，单位为"+yUnit+"。");
    end

    function save_bundle(fig,id,plotData,methods,metric,role,sourceFile,object,question,layout,description)
        meta = struct("figNo",id,"contractVersion",config.contractVersion, ...
            "figurePlanId",config.figurePlanId,"claimId",config.claim,"evidenceId",config.evidenceId, ...
            "metric",metric,"readerQuestion",question,"engineeringObject",object, ...
            "visibleResult",metric,"storyContribution","图中比较同一工况下的规划结果。", ...
            "comparedMethods",methods,"sciQuestion",question,"physicsReproduction","not_applicable", ...
            "evidenceRole",role,"dataFiles",sourceFile,"dataDescription",description, ...
            "visualEncoding",EssOptionValue_utils.plotting.methodStyle(),"targetLayout",layout, ...
            "command",config.command,"keyParams",metrics.keyParameters,"randomSeed",config.seed, ...
            "script",config.entryFunction+".m","dataVersion",metrics.dataVersion.fingerprint, ...
            "solverVersion",metrics.solver(1).details.version, ...
            "solverParameters",config.solverParameters,"git",metrics.git,"platform",computer, ...
            "figureReferences",["R001","R004","R006"]);
        bundle = EssOptionValue_utils.plotting.save_figure(fig,config.figureDir,id, ...
            Metadata=meta,PlotData=plotData,UseProfileExtraFormats=false);
        checks = bundle.checks;
        assert(checks.figGenerated && checks.pngGenerated && checks.pngNonblank && ...
            checks.svgGenerated && checks.svgReadable && checks.plotDataExported && ...
            checks.manifestComplete && checks.figurePlanLinked, ...
            "图件 %s 的导出文件或元信息检查失败。",id);
        files = [files; string([bundle.figFile;bundle.pngFile;bundle.svgFile;bundle.plotDataFile; ...
            bundle.manifestFile;bundle.checkReportFile])];
    end
end

function out = select_costs(costs,methods,quantity)
out = costs(ismember(costs.Method,methods),["Parameter","Method",quantity]);
out = renamevars(out,quantity,"Value");
end

function label = chinese(text)
label = "{\fontname{Microsoft YaHei}"+text+"}";
label = replace(label,[" M1"," M2"],["}{\fontname{Times New Roman} M1","}{\fontname{Times New Roman} M2"]);
end

function label = quantity_label(phrase,unit)
if unit == "百万英镑"
    label = chinese(phrase+"　"+unit);
else
    label = chinese(phrase)+"  {\fontname{Times New Roman}"+unit+"}";
end
end

function bar_hatching(ax,bars,values,layout)
lineStep = 0.28;
ratio = diff(ax.YLim)/diff(ax.XLim);
for series = 1:numel(bars)
    centers = bars(series).XEndPoints;
    if numel(bars)==1 || layout=="stacked"
        width = bars(series).BarWidth;
    else
        stepWithinGroup = abs(bars(min(2,end)).XEndPoints(1) - bars(1).XEndPoints(1));
        width = stepWithinGroup * bars(series).BarWidth;
    end
    xSegs = [];
    ySegs = [];
    for group = 1:size(values,1)
        upper = bars(series).YEndPoints(group);
        lower = upper-values(group,series);
        if upper==lower
            continue
        end
        left = centers(group)-width/2;
        right = centers(group)+width/2;
        bottom = min(lower,upper);
        top = max(lower,upper);
        if mod(series,2)==0
            direction = -1;
        else
            direction = 1;
        end
        for at = left-(top-bottom)/ratio:lineStep:right
            endpoints = [max(left,at), min(right,at+(top-bottom)/ratio)];
            if endpoints(2)<=endpoints(1)
                continue
            end
            ordinate = bottom+ratio*(endpoints-at);
            if direction<0
                ordinate = bottom+top-ordinate;
            end
            xSegs = [xSegs, endpoints, NaN]; %#ok<AGROW>
            ySegs = [ySegs, ordinate, NaN]; %#ok<AGROW>
        end
    end
    if ~isempty(xSegs)
        plot(ax,xSegs,ySegs,"Color",[0.22 0.22 0.22],"LineWidth",0.35, ...
            "HandleVisibility","off");
    end
end
end

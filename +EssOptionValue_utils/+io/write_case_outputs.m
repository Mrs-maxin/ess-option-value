function outputFiles = write_case_outputs(caseConfig, metrics)
% 本函数保存算例表格、费用摘要和求解状态。
arguments
    caseConfig (1,1) struct
    metrics (1,1) struct
end
summaryFile = fullfile(caseConfig.resultDir,"summary.txt");
manifestFile = fullfile(caseConfig.resultDir,"run_manifest.json");
paths = string(summaryFile);
for tableName = string(fieldnames(metrics.tables)).'
    values = metrics.tables.(tableName);
    if height(values)>0
        path = fullfile(caseConfig.resultDir,tableName+".csv");
        writetable(values,path,"Encoding","UTF-8");
        paths(end+1,1) = path; %#ok<AGROW>
    end
end
fid = fopen(summaryFile,"w","n","UTF-8");
assert(fid>=0,"无法写入算例摘要 %s。",summaryFile);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,"%s 对应结论 %s。\n",caseConfig.description,caseConfig.claim);
costs = metrics.tables.costs;
for row = 1:height(costs)
    item = costs(row,:);
    solver = metrics.solver(row).details;
    fprintf(fid,"参数 %.8g 的方案 %s 获得 %s 状态。\n",item.Parameter,item.Method,solver.status);
    fprintf(fid,"折现期望总成本 %.10f 百万英镑，系统期权价值 %.10f 百万英镑。\n", ...
        item.TotalMillionGBP,item.OptionValueMillionGBP);
    fprintf(fid,"%s 求解间隙 %.9g，累计求解用时 %.6f 秒。\n", ...
        solver.version,solver.passes(end).mipGap,solver.actualSeconds);
    fprintf(fid,"同充同放超过 0.0001 MW 的运行点初次有 %d 个，末次有 %d 个。\n", ...
        item.InitialOverlapCount,item.FinalOverlapCount);
end
if isfield(metrics,"section42")
    check = metrics.section42;
    fprintf(fid,"第 4.2 节提前建线成本为 %.10f 百万英镑，全表最大舍入偏差为 %.10f 百万英镑。\n", ...
        check.prebuildMillionGBP,check.maxTableRoundingDiffMillionGBP);
end
outputFiles = struct("summaryFile",string(summaryFile),"manifestFile",string(manifestFile), ...
    "status","completed","files",paths,"warnings",strings(0,1));
end

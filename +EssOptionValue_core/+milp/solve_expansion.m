function plan = solve_expansion(data, options, solverParameters)
% 本函数组装并求解多阶段随机输储扩建模型，按优先级支持 Gurobi、MATLAB Optimization Toolbox 与 SciPy HiGHS 后端，并按第 3.5 节逐时段检查充放电互补。
arguments
    data (1,1) struct
    options (1,1) struct
    solverParameters (1,1) struct
end
requestedBackend = "auto";
if isfield(solverParameters, "Backend") && strlength(string(solverParameters.Backend)) > 0
    requestedBackend = lower(string(solverParameters.Backend));
end
[backendName, solverVersion, interfacePath] = resolve_backend(requestedBackend);

[model, index, costs, tree, network] = EssOptionValue_core.milp.assemble_expansion(data, options);
charge = arrayfun(@(item) item.operation.pEssCharge(:), index, "UniformOutput", false);
discharge = arrayfun(@(item) item.operation.pEssDischarge(:), index, "UniformOutput", false);
charge = vertcat(charge{:});
discharge = vertcat(discharge{:});
mutuallyExclusive = false(size(charge));
toleranceMW = 1e-4;
bigMPair = max([1; options.bayMW(:)]);

passes = struct("status", {}, "runtimeSeconds", {}, "mipGap", {}, "simultaneousCount", {}, ...
    "maximumSimultaneousMW", {}, "objectiveMillionGBP", {});
started = tic;
while true
    if backendName == "gurobi"
        gbParams = rmfield_if_present(solverParameters, "Backend");
        solution = gurobi(model, gbParams);
        assert(strcmp(solution.status, "OPTIMAL"), ...
            "Gurobi 求解状态为 %s。请检查 %s 的输入、约束与求解器设置。", ...
            solution.status, data.name);
        x = solution.x;
        objVal = solution.objval;
        runSec = solution.runtime;
        mipGap = 0;
        if isfield(solution, "mipgap")
            mipGap = solution.mipgap;
        end
        statusText = string(solution.status);
    elseif backendName == "matlab_highs"
        [x, objVal, mipGap, runSec, statusText, eqDual] = solve_with_matlab_highs(model, solverParameters);
        solution = struct("x", x, "objval", objVal, "pi", eqDual);
    else
        [x, objVal, mipGap, runSec, statusText, eqDual] = solve_with_scipy_highs( ...
            model, solverParameters, interfacePath);
        solution = struct("x", x, "objval", objVal, "pi", eqDual);
    end

    overlap = min(x(charge), x(discharge));
    triggered = overlap > toleranceMW;
    pass = struct("status", statusText, "runtimeSeconds", runSec, ...
        "mipGap", mipGap, "simultaneousCount", nnz(triggered), ...
        "maximumSimultaneousMW", max([0; overlap]), "objectiveMillionGBP", objVal);
    passes(end+1, 1) = pass; %#ok<AGROW>
    if ~any(triggered)
        break
    end
    newPairs = find(triggered & ~mutuallyExclusive);
    assert(~any(triggered & mutuallyExclusive), ...
        "求解结果仍超过已施加互斥约束的充放电功率容差。");
    if backendName == "gurobi"
        for pair = newPairs.'
            restriction = struct("type", 1, "index", [charge(pair); discharge(pair)], "weight", [1; 2]);
            if isfield(model, "sos")
                model.sos(end+1) = restriction;
            else
                model.sos = restriction;
            end
        end
    else
        model = append_lazy_complementarity(model, charge(newPairs), discharge(newPairs), bigMPair);
    end
    mutuallyExclusive(newPairs) = true;
end

baseVarCount = size(costs, 1);
xBase = x(1:baseVarCount);
residual = model.A * x - model.rhs;
residual(model.sense == '>') = -residual(model.sense == '>');
residual(model.sense == '=') = abs(residual(model.sense == '='));
maxResidual = max([0; residual; model.lb - x; x - model.ub]);
assert(maxResidual <= 1e-4, "求解器解的最大线性约束或变量边界偏差为 %.9g。", maxResidual);

plan.objective = objVal;
plan.costComponents = full(costs.' * xBase).';
plan.tree = tree;
plan.network = network;
plan.lineStarts = zeros(numel(data.branches), numel(index));
plan.lineActive = plan.lineStarts;
plan.solver = struct("backend", backendName, "version", solverVersion, ...
    "interface", interfacePath, "parameters", solverParameters, ...
    "status", statusText, "passes", passes, "actualSeconds", toc(started), ...
    "maxLinearResidual", maxResidual, "mutuallyExclusivePairs", nnz(mutuallyExclusive), ...
    "variables", numel(x), "constraints", size(model.A, 1));

for n = 1:numel(index)
    idx = index(n);
    plan.investment(n).power = reshape(xBase(idx.dEssPowerCap), size(idx.dEssPowerCap));
    plan.investment(n).energy = reshape(xBase(idx.dEssEnergyCap), size(idx.dEssEnergyCap));
    plan.power(:, :, n) = reshape(xBase(idx.essPowerCapAvail), size(idx.essPowerCapAvail));
    plan.energy(:, :, n) = reshape(xBase(idx.essEnergyCapAvail), size(idx.essEnergyCapAvail));
    line = idx.uLineBuild > 0;
    plan.lineStarts(line, n) = round(xBase(idx.uLineBuild(line)));
    plan.lineActive(line, n) = round(xBase(idx.zLineActive(line)));
    operation = structfun(@(ids) reshape(xBase(ids), size(ids)), idx.operation, "UniformOutput", false);
    plan.operation(n) = operation;
    for s = 1:size(idx.cohort, 1)
        for k = 1:size(idx.cohort, 2)
            cohort = idx.cohort{s, k};
            if ~isempty(cohort)
                plan.cohort{s, k, n} = structfun(@(ids) reshape(xBase(ids), size(ids)), cohort, ...
                    "UniformOutput", false);
            end
        end
    end
    if options.market && isfield(solution, "pi") && ~isempty(solution.pi)
        denominator = tree.nodeProb(n) * tree.operationDiscountWeight(n) * data.series(n).hourWeight;
        plan.uniformPrices(n, :) = 1e6 * reshape(solution.pi(idx.balanceRows(1, :)), 1, []) ./ denominator;
    end
end
end

function [backendName, solverVersion, interfacePath] = resolve_backend(requestedBackend)
persistent cachedKey cachedBackend cachedVersion cachedPath
if ~isempty(cachedKey) && cachedKey == requestedBackend
    backendName = cachedBackend;
    solverVersion = cachedVersion;
    interfacePath = cachedPath;
    return
end

probe = struct("A", sparse(1, 1, 1), "obj", 50, "rhs", 1, "sense", '=', ...
    "lb", 0, "ub", 10, "vtype", 'C', "modelsense", 'min');

if requestedBackend == "gurobi" || requestedBackend == "auto"
    ensure_latest_macos_gurobi_on_path();
    gbPath = which("gurobi");
    if ~isempty(gbPath)
        try
            out = evalc('res = gurobi(probe, struct("OutputFlag", 1, "Threads", 1));');
            if strcmp(res.status, "OPTIMAL")
                tok = regexp(out, 'Gurobi Optimizer version ([\d.]+)', 'tokens', 'once');
                verStr = "Gurobi";
                if ~isempty(tok)
                    verStr = "Gurobi " + string(tok{1});
                end
                backendName = "gurobi";
                solverVersion = verStr;
                interfacePath = string(gbPath);
                cachedKey = requestedBackend;
                cachedBackend = backendName;
                cachedVersion = solverVersion;
                cachedPath = interfacePath;
                return
            end
        catch gbErr
            if requestedBackend == "gurobi"
                rethrow(gbErr);
            end
        end
    elseif requestedBackend == "gurobi"
        error("EssOptionValue:MissingGurobi", "未在 MATLAB 路径找到 gurobi 接口。");
    end
end

if requestedBackend == "matlab_highs" || requestedBackend == "auto"
    ensure_native_optim_not_shadowed();
    ilpPath = which("intlinprog");
    if ~isempty(ilpPath) && license("test", "Optimization_Toolbox") == 1
        [~, fval, ~, ~, ~, eqDual] = solve_with_matlab_highs(probe, ...
            struct("MIPGap", 1e-8, "MIPGapAbs", 1e-8, "FeasibilityTol", 1e-8, "IntFeasTol", 1e-6));
        assert(abs(fval - 50) < 1e-8 && abs(eqDual(1) - 50) < 1e-8, ...
            "MATLAB Optimization Toolbox 线性规划与对偶符号自检未通过。");
        optimVer = ver("optim");
        backendName = "matlab_highs";
        solverVersion = "MATLAB Optimization Toolbox " + string(optimVer(1).Version) + " HiGHS";
        interfacePath = string(ilpPath);
        cachedKey = requestedBackend;
        cachedBackend = backendName;
        cachedVersion = solverVersion;
        cachedPath = interfacePath;
        return
    elseif requestedBackend == "matlab_highs"
        error("EssOptionValue:MissingMatlabOptim", "本机未安装 MATLAB Optimization Toolbox。");
    end
end

if requestedBackend == "scipy_highs" || requestedBackend == "auto"
    pyExec = find_python_with_scipy();
    [~, fval, ~, ~, ~, eqDual, spVer] = solve_with_scipy_highs(probe, ...
        struct("MIPGap", 1e-8, "FeasibilityTol", 1e-8), pyExec);
    assert(abs(fval - 50) < 1e-8 && abs(eqDual(1) - 50) < 1e-8, ...
        "SciPy HiGHS 线性规划与对偶符号自检未通过。");
    backendName = "scipy_highs";
    solverVersion = "SciPy " + spVer + " HiGHS";
    interfacePath = pyExec;
    cachedKey = requestedBackend;
    cachedBackend = backendName;
    cachedVersion = solverVersion;
    cachedPath = interfacePath;
    return
end

error("EssOptionValue:UnsupportedBackend", "不支持的求解器后端 %s。", requestedBackend);
end

function pyExec = find_python_with_scipy()
candidates = ["/opt/homebrew/bin/python3", "/usr/local/bin/python3", "/usr/bin/python3"];
[st, whichPy] = system("which python3");
if st == 0 && strlength(strtrim(string(whichPy))) > 0
    candidates = unique([strtrim(string(whichPy)), candidates], "stable");
end
for py = candidates
    if isfile(py)
        cmd = sprintf('"%s" -c "import scipy.optimize; assert hasattr(scipy.optimize,''milp'')"', py);
        if system(cmd) == 0
            pyExec = py;
            return
        end
    end
end
error("EssOptionValue:NoAvailableSolver", ...
    "本机 Gurobi 许可证已过期，且未找到可用的 Optimization Toolbox 或 SciPy HiGHS 环境。");
end

function ensure_latest_macos_gurobi_on_path()
if ~ismac
    return
end
dirs = dir("/Library/gurobi*");
dirs = dirs([dirs.isdir]);
if isempty(dirs)
    return
end
names = sort(string({dirs.name}));
for k = 1:(numel(names)-1)
    oldMatlabDir = fullfile("/Library", names(k), "macos_universal2", "matlab");
    if contains(path, oldMatlabDir)
        rmpath(oldMatlabDir);
    end
end
latestMatlabDir = fullfile("/Library", names(end), "macos_universal2", "matlab");
if isfolder(latestMatlabDir)
    addpath(latestMatlabDir, "-begin");
end
end

function ensure_native_optim_not_shadowed()
ilpPaths = which("intlinprog", "-all");
for k = 1:numel(ilpPaths)
    p = string(ilpPaths{k});
    if contains(lower(p), "mosek")
        rmpath(fileparts(p));
    end
end
end

function [x, fval, mipGap, runSec, statusText, eqDual, spVer] = solve_with_scipy_highs(model, params, pyExec)
bridgeScript = fullfile(fileparts(mfilename("fullpath")), "scipy_highs_bridge.py");
inMat = string(tempname) + "_in.mat";
outMat = string(tempname) + "_out.mat";
cleanupFiles = onCleanup(@() delete_temp_files([inMat, outMat]));

A = model.A;
obj = double(model.obj(:));
rhs = double(model.rhs(:));
sense = uint16(char(model.sense(:).'));
lb = double(model.lb(:));
ub = double(model.ub(:));
vtype = uint16(char(model.vtype(:).'));
mipGap = 1e-8;
if isfield(params, "MIPGap")
    mipGap = double(params.MIPGap);
end
feasTol = 1e-8;
if isfield(params, "FeasibilityTol")
    feasTol = double(params.FeasibilityTol);
end
save(inMat, "A", "obj", "rhs", "sense", "lb", "ub", "vtype", "mipGap", "feasTol", "-v7");

cmd = sprintf('"%s" "%s" "%s" "%s"', pyExec, bridgeScript, inMat, outMat);
[status, cmdOut] = system(cmd);
assert(status == 0 && isfile(outMat), "调用 SciPy HiGHS 失败 (%d) %s", status, strtrim(string(cmdOut)));
res = load(outMat);
assert(logical(res.success), "SciPy HiGHS 未达最优解 (status=%d) %s", ...
    res.status, strtrim(string(res.message)));

x = double(res.x(:));
fval = double(res.objval(1));
mipGap = double(res.mipgap(1));
runSec = double(res.runtime(1));
statusText = "OPTIMAL";
eqDual = double(res.pi(:));
spVer = strtrim(string(res.scipyVersion));
clear cleanupFiles
end

function delete_temp_files(paths)
for p = paths
    if isfile(p)
        delete(p);
    end
end
end

function [x, fval, mipGap, runSec, statusText, eqDual] = solve_with_matlab_highs(model, params)
t0 = tic;
lt = model.sense == '<';
gt = model.sense == '>';
eq = model.sense == '=';
Aineq = [model.A(lt, :); -model.A(gt, :)];
bineq = [model.rhs(lt); -model.rhs(gt)];
Aeq = model.A(eq, :);
beq = model.rhs(eq);
intcon = find(model.vtype == 'B' | model.vtype == 'I');
eqDual = [];

relGap = 1e-8;
if isfield(params, "MIPGap")
    relGap = max(0, min(1e-1, params.MIPGap));
end
absGap = 1e-8;
if isfield(params, "MIPGapAbs")
    absGap = max(0, params.MIPGapAbs);
end
feasTol = 1e-8;
if isfield(params, "FeasibilityTol")
    feasTol = min(1e-3, max(1e-9, params.FeasibilityTol));
end
intTol = 1e-6;
if isfield(params, "IntFeasTol")
    intTol = min(1e-3, max(1e-6, params.IntFeasTol));
end

if isempty(intcon)
    lpOpts = optimoptions("linprog", "Algorithm", "dual-simplex-highs", ...
        "Display", "none", "OptimalityTolerance", 1e-9, "ConstraintTolerance", feasTol);
    [x, fval, exitflag, ~, lambda] = linprog(model.obj, Aineq, bineq, Aeq, beq, ...
        model.lb, model.ub, lpOpts);
    assert(exitflag == 1, "MATLAB linprog (HiGHS) 未达最优解，exitflag = %d。", exitflag);
    mipGap = 0;
    statusText = "OPTIMAL";
    eqDual = zeros(size(model.A, 1), 1);
    eqDual(eq) = -lambda.eqlin;
else
    milpOpts = optimoptions("intlinprog", "Display", "none", ...
        "RelativeGapTolerance", relGap, "AbsoluteGapTolerance", absGap, ...
        "ConstraintTolerance", feasTol, "IntegerTolerance", intTol);
    [x, fval, exitflag, output] = intlinprog(model.obj, intcon, Aineq, bineq, Aeq, beq, ...
        model.lb, model.ub, [], milpOpts);
    assert(exitflag == 1, "MATLAB intlinprog (HiGHS) 未收敛至最优整数解，exitflag = %d。", exitflag);
    mipGap = 0;
    if isfield(output, "relativegap") && ~isempty(output.relativegap)
        mipGap = output.relativegap;
    end
    statusText = "OPTIMAL";
end
runSec = toc(t0);
end

function model = append_lazy_complementarity(model, chCols, disCols, bigM)
kCount = numel(chCols);
oldVars = numel(model.obj);
oldRows = size(model.A, 1);
newBins = (oldVars + 1):(oldVars + kCount);

r1 = (oldRows + 1):(oldRows + kCount);
r2 = (oldRows + kCount + 1):(oldRows + 2 * kCount);
addI = [r1(:); r1(:); r2(:); r2(:)];
addJ = [chCols(:); newBins(:); disCols(:); newBins(:)];
addV = [ones(kCount, 1); -bigM * ones(kCount, 1); ones(kCount, 1); bigM * ones(kCount, 1)];

[origI, origJ, origV] = find(model.A);
model.A = sparse([origI; addI], [origJ; addJ], [origV; addV], ...
    oldRows + 2 * kCount, oldVars + kCount);
model.rhs = [model.rhs; zeros(kCount, 1); bigM * ones(kCount, 1)];
model.sense = [model.sense; repmat('<', 2 * kCount, 1)];
model.lb = [model.lb; zeros(kCount, 1)];
model.ub = [model.ub; ones(kCount, 1)];
model.obj = [model.obj; zeros(kCount, 1)];
model.vtype = [model.vtype; repmat('B', kCount, 1)];
end

function s = rmfield_if_present(s, fieldName)
if isfield(s, fieldName)
    s = rmfield(s, fieldName);
end
end

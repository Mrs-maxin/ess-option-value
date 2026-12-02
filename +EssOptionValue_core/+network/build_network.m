function network = build_network(caseData)
% 本函数计算第 3.4 节的关联矩阵和候选交流线路大 M。
arguments
    caseData (1,1) struct
end
branches = caseData.branches;
from = [branches.from];
to = [branches.to];
count = numel(branches);
busCount = numel(caseData.buses);
assert(all(from>=1 & from<=busCount & to>=1 & to<=busCount & from~=to), ...
    "检查输电支路首末母线。");
isAc = string({branches.type})=="AC";
candidate = logical([branches.candidate]);
existing = find(isAc & ~candidate);
branchFlowMax = [branches.limitMW];
reactance = [branches.x];
assert(all(reactance(isAc)>0) && all(branchFlowMax>0), ...
    "检查交流支路电抗及输电支路有功限额。");
b = zeros(1,count);
b(isAc) = caseData.baseMVA./reactance(isAc);
angleGraph = graph(from(existing),to(existing), ...
    branchFlowMax(existing)./b(existing),busCount);
angleBounds = distances(angleGraph);
assert(all(isfinite(angleBounds),"all"),"既有交流网各母线须连通。");
network.incidence = sparse([from to],[1:count 1:count], ...
    [ones(1,count) -ones(1,count)],busCount,count);
network.b = b;
network.candidateIndices = find(candidate);
network.existingAc = existing;
network.isAc = isAc;
network.bigM = b.*angleBounds(sub2ind(size(angleBounds),from,to));
network.parallelPredecessor = zeros(1,count);
for line = find(isAc & candidate)
    samePair = (from==from(line) & to==to(line)) | (from==to(line) & to==from(line));
    equal = samePair & isAc & candidate & b==b(line) & branchFlowMax==branchFlowMax(line);
    for parameter = ["leadYears","lifeYears","capex","fixedOm","interfaceIncrementMW"]
        values = [branches.(parameter)];
        equal = equal & values==values(line);
    end
    preceding = find(equal & (1:count)<line,1,"last");
    if ~isempty(preceding)
        network.parallelPredecessor(line) = preceding;
    end
end
end

function ptdf = calculate_ptdf(network, activeAc, referenceBus)
% 本函数按第 4.3 节计算各母线注入由参考母线平衡时的支路潮流变化。
arguments
    network (1,1) struct
    activeAc (1,:) double
    referenceBus (1,1) double {mustBeInteger,mustBePositive}
end
busCount = size(network.incidence,1);
reduced = setdiff(1:busCount,referenceBus);
incidence = network.incidence(reduced,activeAc);
flow = spdiags(network.b(activeAc).',0,numel(activeAc),numel(activeAc))*incidence.';
ptdf = zeros(numel(activeAc),busCount);
ptdf(:,reduced) = full(flow/(incidence*flow));
end

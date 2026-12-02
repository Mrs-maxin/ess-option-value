function cost = annualized_cost(capex, lead, life, fixedOm, rate)
% 本函数按第 3.2 节计算含建设期利息的年化费用。
arguments
    capex double {mustBeNonnegative}
    lead double {mustBeNonnegative}
    life double {mustBePositive}
    fixedOm double {mustBeNonnegative}
    rate (1,1) double {mustBeNonnegative}
end
if rate == 0
    recovery = 1./life;
else
    recovery = rate./(-expm1(-life.*log1p(rate)));
end
cost = capex.*(1+rate).^lead.*recovery + fixedOm;
end

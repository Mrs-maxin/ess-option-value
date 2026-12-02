function tree = build_scenario_tree(nodes, discountRate)
% 本函数计算第 3.1 节的祖先路径及第 3.2 节的折现权重。
arguments
    nodes (:,4) double
    discountRate (1,1) double {mustBeNonnegative}
end
tree.parentNode = nodes(:,1);
tree.stageStartYear = nodes(:,2);
tree.stageYears = nodes(:,3);
tree.transitionProb = nodes(:,4);
tree.horizonYears = max(sum(nodes(:,2:3),2));
count = height(nodes);
tree.ancestorNodes = cell(count,1);
tree.nodeProb = zeros(count,1);
tree.operationDiscountWeight = zeros(count,1);
tree.discountFactor = (1+discountRate).^(-tree.stageStartYear);
assert(isequal(nodes(1,[1 2 4]),[0 0 1]) && ...
    all(nodes(:,3)>0 & mod(nodes(:,3),1)==0) && all(nodes(:,4)>0 & nodes(:,4)<=1), ...
    "检查根节点、阶段年数和转移概率。");
for n = 1:count
    parent = tree.parentNode(n);
    if n == 1
        tree.ancestorNodes{n} = n;
        tree.nodeProb(n) = 1;
    else
        assert(parent>=1 && parent<n && parent==fix(parent) && ...
            tree.stageStartYear(n)==sum(nodes(parent,2:3)), ...
            "节点 %d 的父节点或阶段起始年错误。",n);
        tree.ancestorNodes{n} = [tree.ancestorNodes{parent} n];
        tree.nodeProb(n) = tree.nodeProb(parent)*tree.transitionProb(n);
    end
    children = tree.parentNode == n;
    if any(children)
        assert(abs(sum(tree.transitionProb(children))-1)<1e-12, ...
            "节点 %d 的子节点条件概率之和须为 1。",n);
    else
        assert(sum(nodes(n,2:3))==tree.horizonYears,"节点 %d 未覆盖规划期。",n);
    end
    years = tree.stageStartYear(n)+(1:tree.stageYears(n));
    tree.operationDiscountWeight(n) = sum((1+discountRate).^(-years));
end
end

function plot_storage_mechanism_curves()
%% plot_storage_mechanism_curves
% 绘制异构储能单位功率全周期造价交叉左移曲线与延缓输电扩建期权价值随连续阻塞时长变化曲线。
% 对应推导位置见 01_IDEA/derivation.md 第 3.4 节与第 3.6 节三阶段五节点校核算例。

projectRoot = fileparts(fileparts(mfilename("fullpath")));
addpath(projectRoot);

outDir = fullfile(projectRoot, "tests", "figures");
EssOptionValue_utils.io.ensure_dir(outDir);

H = linspace(1, 10, 181);
markerIdx = 1:20:numel(H);

% 单位造价参数 (10^3 GBP/MW, 10^3 GBP/MWh)
cP_bess = 60;   cE_bess = 60;
cP_ldes = 200;  cE_ldes = 15;
rho_deg = 0.30;

unitCost_bess_nodeg = cP_bess + cE_bess .* H;
unitCost_bess_deg   = cP_bess + (1 + rho_deg) * cE_bess .* H;
unitCost_ldes       = cP_ldes + cE_ldes .* H;

D_star     = (cP_ldes - cP_bess) / (cE_bess - cE_ldes);                 % 3.1111 h
D_star_deg = (cP_ldes - cP_bess) / ((1 + rho_deg) * cE_bess - cE_ldes); % 2.2222 h

% 三阶段五节点系统延缓建线期权价值曲线 (10^6 GBP)
maxCongestionSaving = 115;
peakMW = 200;

ov_bess_nodeg = max(0, maxCongestionSaving - 1e-3 * peakMW .* unitCost_bess_nodeg);
ov_bess_repl  = max(0, maxCongestionSaving - 1e-3 * peakMW .* (cP_bess + (1 + 0.5 * rho_deg) * cE_bess .* H));
ov_bess_unrep = max(0, (maxCongestionSaving - 12) - 1e-3 * peakMW .* unitCost_bess_nodeg);
ov_ldes       = max(0, maxCongestionSaving - 1e-3 * peakMW .* unitCost_ldes);

tblA = table(H(:), unitCost_bess_nodeg(:), unitCost_bess_deg(:), unitCost_ldes(:), ...
    'VariableNames', {'congestion_duration_h', 'bess_cost_no_deg_kGBP_per_MW', ...
    'bess_cost_with_deg_kGBP_per_MW', 'ldes_cost_kGBP_per_MW'});
writetable(tblA, fullfile(outDir, "mechanism_a_unit_cost_crossover_plot_data.csv"));

tblB = table(H(:), ov_bess_nodeg(:), ov_bess_repl(:), ov_bess_unrep(:), ov_ldes(:), ...
    'VariableNames', {'congestion_duration_h', 'ov_bess_overestimated_MGBP', ...
    'ov_bess_true_with_reaugmentation_MGBP', 'ov_bess_true_unaugmented_MGBP', 'ov_ldes_true_MGBP'});
writetable(tblB, fullfile(outDir, "mechanism_b_option_value_duration_plot_data.csv"));

colRed    = [195, 39, 43] / 255;
colBlue   = [31, 119, 180] / 255;
colOrange = [217, 95, 2] / 255;
colPurple = [117, 112, 179] / 255;
colShade  = [253, 232, 215] / 255;

%% 1. 独立子图 A
figA = EssOptionValue_utils.plotting.create_figure("single-column", AspectRatio=0.82, Visible="off");
axA = axes(figA);
draw_panel_a(axA, H, markerIdx, unitCost_bess_nodeg, unitCost_bess_deg, unitCost_ldes, ...
    D_star, D_star_deg, colRed, colBlue, colOrange, colShade, false);
save_diagnostic_bundle(figA, fullfile(outDir, "mechanism_a_unit_cost_crossover"));
close(figA);

%% 2. 独立子图 B
figB = EssOptionValue_utils.plotting.create_figure("single-column", AspectRatio=0.82, Visible="off");
axB = axes(figB);
draw_panel_b(axB, H, markerIdx, ov_bess_nodeg, ov_bess_repl, ov_bess_unrep, ov_ldes, ...
    colRed, colBlue, colOrange, colPurple, false);
save_diagnostic_bundle(figB, fullfile(outDir, "mechanism_b_option_value_duration"));
close(figB);

%% 3. 双栏并排直观总览图
figCombo = EssOptionValue_utils.plotting.create_figure("double-column", AspectRatio=0.47, Visible="off");
tl = tiledlayout(figCombo, 1, 2, "TileSpacing", "compact", "Padding", "compact");

ax1 = nexttile(tl, 1);
draw_panel_a(ax1, H, markerIdx, unitCost_bess_nodeg, unitCost_bess_deg, unitCost_ldes, ...
    D_star, D_star_deg, colRed, colBlue, colOrange, colShade, true);

ax2 = nexttile(tl, 2);
draw_panel_b(ax2, H, markerIdx, ov_bess_nodeg, ov_bess_repl, ov_bess_unrep, ov_ldes, ...
    colRed, colBlue, colOrange, colPurple, true);

save_diagnostic_bundle(figCombo, fullfile(outDir, "mechanism_combined_overview"));
close(figCombo);

fprintf("Saved refined mechanism figures to: %s\n", outDir);
end

function draw_panel_a(ax, H, markerIdx, cBess0, cBessDeg, cLdes, D_star, D_star_deg, ...
    colRed, colBlue, colOrange, colShade, showPanelTag)
hold(ax, "on");
box(ax, "on");
ax.LineWidth = 0.75;
ax.FontName = "Times New Roman";
ax.FontSize = 9.5;
ax.XColor = [0 0 0];
ax.YColor = [0 0 0];

patch(ax, [D_star_deg, D_star, D_star, D_star_deg], [40, 40, 940, 940], colShade, ...
    "EdgeColor", "none", "FaceAlpha", 0.60, "HandleVisibility", "off");

xline(ax, D_star_deg, ":", "Color", colOrange, "LineWidth", 1.0, "HandleVisibility", "off");
xline(ax, D_star, ":", "Color", colBlue, "LineWidth", 1.0, "HandleVisibility", "off");
xline(ax, 8.0, "--", "Color", [0.45 0.45 0.45], "LineWidth", 0.9, "HandleVisibility", "off");

plot(ax, H, cLdes, "-", "Color", colRed, "LineWidth", 1.7, ...
    "Marker", "s", "MarkerSize", 4.6, "MarkerIndices", markerIdx, ...
    "DisplayName", "{\fontname{Microsoft YaHei}零衰减长时储能}{\fontname{Times New Roman} LDES}");
plot(ax, H, cBessDeg, "-.", "Color", colOrange, "LineWidth", 1.6, ...
    "Marker", "v", "MarkerSize", 4.6, "MarkerIndices", markerIdx, ...
    "DisplayName", "{\fontname{Microsoft YaHei}计及退化锂电}{\fontname{Times New Roman} \rho_{deg}=30%}");
plot(ax, H, cBess0, "--", "Color", colBlue, "LineWidth", 1.5, ...
    "Marker", "o", "MarkerSize", 4.6, "MarkerIndices", markerIdx, ...
    "DisplayName", "{\fontname{Microsoft YaHei}忽略退化锂电}{\fontname{Times New Roman} \rho_{deg}=0}");

yCrossDeg = 200 + 15 * D_star_deg;
yCross0   = 200 + 15 * D_star;
plot(ax, D_star_deg, yCrossDeg, "o", "Color", colOrange, "MarkerFaceColor", colOrange, ...
    "MarkerSize", 5.2, "HandleVisibility", "off");
plot(ax, D_star, yCross0, "o", "Color", colBlue, "MarkerFaceColor", colBlue, ...
    "MarkerSize", 5.2, "HandleVisibility", "off");

% 空白区无遮挡标注
text(ax, D_star_deg + 0.08, 520, "{\fontname{Times New Roman}\itD\rm_{deg}^* = 2.22 h}", ...
    "Interpreter", "tex", "FontSize", 8.2, "Color", colOrange, "HorizontalAlignment", "left");
text(ax, D_star + 0.12, 130, "{\fontname{Times New Roman}\itD\rm^* = 3.11 h}", ...
    "Interpreter", "tex", "FontSize", 8.2, "Color", colBlue, "HorizontalAlignment", "left");
text(ax, 7.86, 235, "{\fontname{Times New Roman}8 h }{\fontname{Microsoft YaHei}保底门槛}", ...
    "Interpreter", "tex", "FontSize", 8.2, "Color", [0.30 0.30 0.30], "HorizontalAlignment", "right");

xlim(ax, [1, 10]);
ylim(ax, [40, 940]);
xticks(ax, 1:1:10);

xlabel(ax, "{\fontname{Microsoft YaHei}断面连续阻塞持续时长}{\fontname{Times New Roman} \itH\rm (h)}", ...
    "Interpreter", "tex", "FontSize", 10, "Color", [0 0 0]);
ylabel(ax, "{\fontname{Microsoft YaHei}单位功率全周期造价}{\fontname{Times New Roman} (10^3 GBP/MW)}", ...
    "Interpreter", "tex", "FontSize", 10, "Color", [0 0 0]);

if showPanelTag
    title(ax, "{\fontname{Times New Roman}(a) }{\fontname{Microsoft YaHei}长短时储能造价交叉与退化左移}", ...
        "Interpreter", "tex", "FontSize", 10, "FontWeight", "normal", "Color", [0 0 0]);
end

EssOptionValue_utils.plotting.place_legend(ax, Location="northwest", FontSizePt=8.2, Interpreter="tex");
end

function draw_panel_b(ax, H, markerIdx, ovBess0, ovBessRepl, ovBessUnrep, ovLdes, ...
    colRed, colBlue, colOrange, colPurple, showPanelTag)
hold(ax, "on");
box(ax, "on");
ax.LineWidth = 0.75;
ax.FontName = "Times New Roman";
ax.FontSize = 9.5;
ax.XColor = [0 0 0];
ax.YColor = [0 0 0];

xline(ax, 3.0, ":", "Color", [0.35 0.35 0.35], "LineWidth", 1.0, "HandleVisibility", "off");
xline(ax, 8.0, "--", "Color", [0.45 0.45 0.45], "LineWidth", 0.9, "HandleVisibility", "off");

plot(ax, H, ovLdes, "-", "Color", colRed, "LineWidth", 1.8, ...
    "Marker", "s", "MarkerSize", 4.6, "MarkerIndices", markerIdx, ...
    "DisplayName", "{\fontname{Microsoft YaHei}长时储能期权价值}{\fontname{Times New Roman} OV_{LDES}}");
plot(ax, H, ovBess0, "--", "Color", colBlue, "LineWidth", 1.5, ...
    "Marker", "o", "MarkerSize", 4.6, "MarkerIndices", markerIdx, ...
    "DisplayName", "{\fontname{Microsoft YaHei}忽略退化锂电高估值}");
plot(ax, H, ovBessRepl, "-.", "Color", colOrange, "LineWidth", 1.6, ...
    "Marker", "v", "MarkerSize", 4.6, "MarkerIndices", markerIdx, ...
    "DisplayName", "{\fontname{Microsoft YaHei}真实锂电·按需补装电芯}");
plot(ax, H, ovBessUnrep, ":", "Color", colPurple, "LineWidth", 1.5, ...
    "Marker", "d", "MarkerSize", 4.4, "MarkerIndices", markerIdx, ...
    "DisplayName", "{\fontname{Microsoft YaHei}真实锂电·无补芯承受衰减}");

plot(ax, [3, 3, 3], [66, 61.6, 55], "o", "Color", [0.2 0.2 0.2], ...
    "MarkerFaceColor", [0.2 0.2 0.2], "MarkerSize", 3.8, "HandleVisibility", "off");
text(ax, 3.16, 70.0, "{\fontname{Times New Roman}3 h: LDES 66 > BESS 61.6}", ...
    "Interpreter", "tex", "FontSize", 8.0, "Color", colRed, "HorizontalAlignment", "left");
text(ax, 9.82, 58.0, "{\fontname{Times New Roman}8 h: LDES = 51}", ...
    "Interpreter", "tex", "FontSize", 8.0, "Color", colRed, "HorizontalAlignment", "right");
text(ax, 9.82, 18.0, "{\fontname{Times New Roman}8 h: }{\fontname{Microsoft YaHei}真实锂电}{\fontname{Times New Roman} = 0}", ...
    "Interpreter", "tex", "FontSize", 8.0, "Color", colPurple, "HorizontalAlignment", "right");

xlim(ax, [1, 10]);
ylim(ax, [0, 126]);
xticks(ax, 1:1:10);

xlabel(ax, "{\fontname{Microsoft YaHei}断面连续阻塞持续时长}{\fontname{Times New Roman} \itH\rm (h)}", ...
    "Interpreter", "tex", "FontSize", 10, "Color", [0 0 0]);
ylabel(ax, "{\fontname{Microsoft YaHei}延缓扩建期权价值}{\fontname{Times New Roman} OV_{ESS} (10^6 GBP)}", ...
    "Interpreter", "tex", "FontSize", 10, "Color", [0 0 0]);

if showPanelTag
    title(ax, "{\fontname{Times New Roman}(b) }{\fontname{Microsoft YaHei}延缓建线期权价值分化与退化侵蚀}", ...
        "Interpreter", "tex", "FontSize", 10, "FontWeight", "normal", "Color", [0 0 0]);
end

EssOptionValue_utils.plotting.place_legend(ax, Location="northeast", FontSizePt=8.0, Interpreter="tex");
end

function save_diagnostic_bundle(fig, basePath)
EssOptionValue_utils.plotting.apply_white_background(fig);
for ext = [".png", ".pdf", ".svg", ".fig"]
    if isfile(basePath + ext)
        delete(basePath + ext);
    end
end
exportgraphics(fig, basePath + ".png", "Resolution", 300, "BackgroundColor", "white");
exportgraphics(fig, basePath + ".pdf", "ContentType", "vector", "BackgroundColor", "white");
exportgraphics(fig, basePath + ".svg", "ContentType", "vector", "BackgroundColor", "white");
origVis = fig.Visible;
fig.Visible = "on";
tmpFig = string(tempname) + ".fig";
savefig(fig, char(tmpFig));
movefile(tmpFig, basePath + ".fig", "f");
fig.Visible = origVis;
end

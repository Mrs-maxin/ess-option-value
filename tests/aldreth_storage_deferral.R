# Aldreth: planning sensitivity from the network operator's perspective.
# Run from the repository root with Rscript tests/aldreth_storage_deferral.R [output-directory].
# Requires ggplot2 and cowplot. Outputs one figure and prints key results.
suppressPackageStartupMessages({
  library(ggplot2)
  library(cowplot)
})

args <- commandArgs(trailingOnly = TRUE)
output_dir <- if (length(args)) args[[1L]] else "."
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# Site inputs. UKPN March 2026 DNOA p. 5, order HT / CF / EE / HE.
# https://media.umbraco.io/ukpn-cms/3tddruzt/dnoa-reports-march-2026_v4-encrypted.pdf#page=5
published_requirements <- read.csv("data/aldreth/march_2026_requirements.csv",
                                   row.names = 1L, check.names = FALSE)
requirements_mw <- as.matrix(published_requirements)
winters <- sub("^20([0-9]{2})-([0-9]{2})$", "\\1/\\2", colnames(requirements_mw))
parameters <- read.csv("data/aldreth/case_parameters.csv")
input_value <- setNames(parameters$value, parameters$parameter)
october_ht_now_mw <- input_value[["october_ht_now"]]
october_ht_next_3_years_mw <- input_value[["october_ht_next_3_years"]]
lead_years <- as.integer(input_value[["lead_years"]])

# Illustrative paired peaks at the same demand relief q. Power is fully
# effective at the constrained switchgear. Duration uses AC-deliverable
# energy at nameplate MW. All round-trip losses enter the recharge credit.
battery_mw <- input_value[["battery_power"]]
stress_mw <- october_ht_next_3_years_mw
gap_hours <- input_value[["recharge_gap"]]
efficiency <- input_value[["round_trip_efficiency"]]
example_headroom_mw <- input_value[["example_recharge_headroom"]]
example_peak_hours <- input_value[["example_peak_duration"]]
initial_soc <- input_value[["initial_soc"]]

max_peak_hours <- function(duration, headroom_mw, req_mw, soc = initial_soc) {
  initial_mwh <- battery_mw * duration * soc
  recharge_mwh <- efficiency * pmin(headroom_mw, battery_mw) * gap_hours
  if (req_mw > battery_mw) return(rep(0, length(headroom_mw)))
  pmin(initial_mwh, (initial_mwh + recharge_mwh) / 2) / req_mw
}

# With one year of delay, the first four winters must be covered.
# Apply the October short-term MW value as a sensitivity throughout that
# interval. The publication gives a horizon, so no exact winter is assigned.
one_year_delay_winter <- lead_years + 1L
two_year_delay_winter <- lead_years + 2L
first_delay_mw <- max(requirements_mw[, seq_len(one_year_delay_winter)], stress_mw)
eligible_second <- requirements_mw[, two_year_delay_winter] <= battery_mw
threshold_2h <- max_peak_hours(2, example_headroom_mw, first_delay_mw)
threshold_4h <- max_peak_hours(4, example_headroom_mw, first_delay_mw)
example_recharge_mwh <- efficiency * example_headroom_mw * gap_hours
minimum_soc_4h <- (2 * first_delay_mw * example_peak_hours - example_recharge_mwh) /
  (battery_mw * 4)

# Start before winter 2026/27 (t=0), or before 27/28 (t=1), or before
# 28/29 (t=2). With lead time L, completion is before winter t+L.
# Starting at t=1 is feasible across branches with the qualifying battery.
# The signal at t=1 reveals if the branch can also be covered in 30/31.
# Use the same battery type and first four winter contracts in the fixed
# and adaptive comparisons. Relative to starting now, the first L
# winters of procurement are common. Pay incremental fees at t=L/L+1.
# K is all deferrable capital expenditure, stylised as paid at commitment.
capex <- input_value[["deferrable_capex"]]
discount_rate <- input_value[["annual_discount_rate"]]
fee <- input_value[["incremental_fee_per_winter"]]
example_probability <- input_value[["probability_additional_delay_feasible"]]
discount <- function(year) (1 + discount_rate)^(-year)
fixed_gross <- capex * (1 - discount(1))
second_gross <- capex * (discount(1) - discount(2))
fixed_net <- fixed_gross - fee * discount(lead_years)
second_net <- max(0, second_gross - fee * discount(lead_years + 1L))
fee_ceiling <- fixed_gross / discount(lead_years)

# Check the example explicitly with two half-hourly dispatch windows.
dispatch_check <- function(duration, soc) {
  capacity <- battery_mw * duration
  energy <- capacity * soc
  actions <- c(rep(-first_delay_mw, 4), rep(example_headroom_mw, 4),
               rep(-first_delay_mw, 4))
  residual <- 0
  for (power in actions) {
    if (power > 0) {
      energy <- min(capacity, energy + 0.5 * efficiency * power)
    } else {
      served <- min(energy, -0.5 * power)
      residual <- residual - 0.5 * power - served
      energy <- energy - served
    }
  }
  residual
}

stopifnot(
  first_delay_mw <= battery_mw,
  identical(names(which(eligible_second)), c("CF", "EE")),
  threshold_2h < example_peak_hours,
  threshold_4h >= example_peak_hours,
  abs(dispatch_check(2, 1) - 1.5) < 1e-8,
  abs(dispatch_check(4, 1)) < 1e-8,
  abs(dispatch_check(4, 0.8) - 0.06) < 1e-8,
  abs(dispatch_check(4, minimum_soc_4h)) < 1e-8,
  abs(fee_ceiling - second_gross / discount(lead_years + 1L)) < 1e-8
)

scenario <- data.frame(
  year = rep(seq_along(winters), each = nrow(requirements_mw)),
  name = rep(rownames(requirements_mw), times = length(winters)),
  mw = as.vector(requirements_mw)
)
scenario_labels <- subset(scenario, year == length(winters))
scenario_labels$label_y <- scenario_labels$mw + c(-0.045, 0.045, 0, 0.045)
headroom <- seq(0, battery_mw, length.out = 121L)
duration_curve <- data.frame(
  headroom = rep(headroom, 2L),
  max_hours = c(max_peak_hours(2, headroom, first_delay_mw),
                max_peak_hours(4, headroom, first_delay_mw)),
  battery = rep(c("2 h", "4 h"), each = length(headroom))
)
finance_curve <- data.frame(p = seq(0, 1, length.out = 101L))
finance_curve$gross <- finance_curve$p * second_gross / 1000
finance_curve$net <- finance_curve$p * second_net / 1000

ink <- "#202A35"
muted <- "#5C6874"
guide <- "#AEB9C4"
teal <- "#216D65"
red <- "#AB5351"
blue <- "#3C5886"
scenario_palette <- c(HT = blue, CF = "#8764A0", EE = teal, HE = red)
duration_palette <- c("2 h" = red, "4 h" = teal)
base_style <- theme_classic(base_family = "sans", base_size = 10) +
  theme(
    text = element_text(colour = ink),
    axis.text = element_text(colour = ink),
    axis.title.x = element_text(margin = margin(t = 6)),
    axis.title.y = element_text(margin = margin(r = 6)),
    axis.line = element_line(linewidth = 0.28, colour = ink),
    axis.ticks = element_line(linewidth = 0.28, colour = ink),
    plot.title = element_text(face = "bold", size = 11, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 9, colour = muted, lineheight = 1.1,
                                 margin = margin(b = 10)),
    plot.margin = margin(4, 9, 3, 9)
  )

demand_plot <- ggplot(scenario, aes(year, mw, colour = name)) +
  geom_hline(yintercept = battery_mw, colour = guide, linetype = "dashed",
             linewidth = 0.42) +
  geom_line(linewidth = 0.68, show.legend = FALSE) +
  geom_point(size = 1.45, show.legend = FALSE) +
  geom_text(data = scenario_labels,
            aes(x = year + 0.13, y = label_y, label = name),
            hjust = 0, size = 3, show.legend = FALSE) +
  annotate("text", x = 1.12, y = battery_mw + 0.11,
           label = "Battery power", hjust = 0, size = 2.9, colour = muted) +
  scale_colour_manual(values = scenario_palette) +
  scale_x_continuous(breaks = seq_along(winters), labels = winters,
                     limits = c(0.82, 5.62), expand = c(0, 0)) +
  scale_y_continuous(breaks = seq(0, 1.6, by = 0.4), limits = c(0, 1.77)) +
  labs(title = "A  Published flexibility needs",
       subtitle = "March 2026 DNOA scenarios\nOct. HT: 0.7 MW now, 1.2 MW within 3 yr",
       x = "Winter", y = "Flexibility needed (MW)") +
  base_style

deliverability_plot <- ggplot(duration_curve, aes(headroom, max_hours, colour = battery)) +
  geom_hline(yintercept = example_peak_hours, colour = guide,
             linetype = "dashed", linewidth = 0.42) +
  geom_line(linewidth = 0.82, show.legend = FALSE) +
  annotate("segment", x = example_headroom_mw, xend = example_headroom_mw,
           y = 0.85, yend = threshold_4h, colour = guide, linewidth = 0.36,
           linetype = "dotted") +
  annotate("point", x = example_headroom_mw, y = threshold_2h, size = 2.25,
           colour = red) +
  annotate("point", x = example_headroom_mw, y = threshold_4h, size = 2.25,
           colour = teal) +
  annotate("text", x = 0.95, y = 1.54, label = "2 h battery", size = 3,
           colour = red) +
  annotate("text", x = 0.95, y = 3.01, label = "4 h battery", size = 3,
           colour = teal) +
  annotate("text", x = 0.82, y = 2.12, label = "2 h per call", hjust = 0,
           size = 2.85, colour = muted) +
  scale_colour_manual(values = duration_palette) +
  scale_x_continuous(breaks = seq(0, 1.2, by = 0.3), limits = c(0, 1.2)) +
  scale_y_continuous(breaks = c(1, 1.5, 2, 2.5, 3), limits = c(0.85, 3.2)) +
  labs(title = "B  Battery coverage",
       subtitle = "Two 1.2 MW peaks with a 2 h gap\n1.2 MW batteries, full at first call",
       x = "Charging headroom between peaks (MW)",
       y = "Maximum duration per peak (h)") +
  base_style

option_plot <- ggplot(finance_curve, aes(p)) +
  geom_line(aes(y = gross), colour = blue, linewidth = 0.84) +
  geom_line(aes(y = net), colour = teal, linewidth = 0.84) +
  annotate("segment", x = example_probability, xend = example_probability,
           y = 0, yend = example_probability * second_gross / 1000,
           colour = guide, linewidth = 0.36, linetype = "dotted") +
  annotate("point", x = example_probability, y = example_probability * second_gross / 1000,
           colour = blue, size = 2.25) +
  annotate("point", x = example_probability, y = example_probability * second_net / 1000,
           colour = teal, size = 2.25) +
  annotate("text", x = 0.78, y = 28.3, label = "Before extra fee", colour = blue, size = 2.95) +
  annotate("text", x = 0.86, y = 8.6, label = "After £15k fee", colour = teal, size = 2.95) +
  annotate("text", x = 0.365, y = example_probability * second_gross / 1000 + 0.95,
           label = sprintf("%.1f", example_probability * second_gross / 1000),
           hjust = 1, colour = blue, size = 2.95) +
  annotate("text", x = 0.365, y = example_probability * second_net / 1000 + 0.65,
           label = sprintf("%.1f", example_probability * second_net / 1000),
           hjust = 1, colour = teal, size = 2.95) +
  scale_x_continuous(breaks = seq(0, 1, by = 0.2),
                     labels = function(p) paste0(100 * p, "%")) +
  scale_y_continuous(breaks = seq(0, 30, by = 10), limits = c(0, 31)) +
  labs(title = "C  Value of waiting for information",
       subtitle = "Above a fixed one-year delay\nPer £1m of deferrable capex, 3% discount rate",
       x = "Chance that year 2 of delay is feasible",
       y = "Incremental present value (£k)") +
  base_style

panels <- plot_grid(demand_plot, deliverability_plot, option_plot, nrow = 1L,
                    align = "h", axis = "tb", rel_widths = c(0.98, 1.04, 1.03))
figure <- ggdraw() +
  draw_label("Aldreth 33/11 kV substation", x = 0.012, y = 0.955,
             hjust = 0, colour = ink, fontface = "bold", size = 16) +
  draw_plot(panels, y = 0.12, height = 0.78) +
  draw_label(paste(
    "With a 3-year reinforcement lead time, delaying commitment by one year requires four winters of cover.",
    "Panels B and C show sensitivities. Battery operation assumes 90% round-trip efficiency.",
    sep = "\n"
  ), x = 0.012, y = 0.064, hjust = 0, colour = muted, size = 9, lineheight = 1.12)

ggsave(file.path(output_dir, "aldreth_storage_deferral.png"), figure,
       device = "png", type = getOption("bitmapType"), width = 255,
       height = 103, units = "mm", dpi = 300, bg = "white")

cat(sprintf("October HT needs now / next 3 years: %.1f / %.1f MW\n",
            october_ht_now_mw, october_ht_next_3_years_mw))
cat(sprintf("Maximum hours per peak at %.1f MW headroom: %.3f / %.3f h (2 h / 4 h)\n",
            example_headroom_mw, threshold_2h, threshold_4h))
cat(sprintf("Residual overload for 2 h / 4 h battery at full charge: %.2f / %.2f MWh\n",
            dispatch_check(2, 1), dispatch_check(4, 1)))
cat(sprintf("Minimum initial SoC for 4 h battery in example: %.2f%%\n", 100 * minimum_soc_4h))
cat(sprintf("Second-year eligible March branches: %s\n",
            paste(names(which(eligible_second)), collapse = ", ")))
cat(sprintf("Fixed one-year deferral (gross / net): GBP %.2f / %.2f k\n",
            fixed_gross / 1000, fixed_net / 1000))
cat(sprintf("Option value at %.0f%% chance (gross / net): GBP %.2f / %.2f k\n",
            100 * example_probability, example_probability * second_gross / 1000,
            example_probability * second_net / 1000))
cat(sprintf("Adaptive total (gross / net): GBP %.2f / %.2f k\n",
            (fixed_gross + example_probability * second_gross) / 1000,
            (fixed_net + example_probability * second_net) / 1000))
cat(sprintf("Per-extra-winter fee ceiling at the time of payment: GBP %.2f k\n",
            fee_ceiling / 1000))

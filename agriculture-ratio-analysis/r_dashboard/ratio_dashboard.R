# =============================================================================
# FINANCIAL RATIO DASHBOARD: 10 U.S. AGRICULTURE COMPANIES, FY2020-FY2024
# Team project, MGMT 340, University of New Mexico
# Team: Devan Zepeda, Ashley Muniz Gonzalez, Cree Shupla, Khang Tran
# Data: data/MGMT340_Ratio_Analysis_Data.xlsx, Inputs sheet (10-K values via SEC EDGAR XBRL, US$ thousands)
# Output: 15 charts in figures/, ratios.csv, ratios.xlsx, trend_summary.csv
# =============================================================================
# Prerequisites (run once):
#   install.packages(c("tidyverse", "readxl", "writexl",
#                      "ggrepel", "patchwork", "scales", "RColorBrewer"))
# =============================================================================

library(tidyverse)
library(readxl)
library(writexl)
library(ggrepel)
library(patchwork)
library(scales)
library(RColorBrewer)

# ── 0. Setup ─────────────────────────────────────────────────────────────────

dir.create("figures", showWarnings = FALSE)   # charts are saved here

# Colour palette (one colour per company, colour-blind friendly)
company_colours <- c(
  "Fresh Del Monte"     = "#1B7837",
  "Local Bounti"        = "#762A83",
  "Sadot Group"         = "#E08214",
  "Arcadia Biosciences" = "#4393C3",
  "Alico"               = "#D6604D",
  "Tejon Ranch"         = "#35978F",
  "Corteva"             = "#F1A340",
  "Limoneira"           = "#998EC3",
  "Edible Garden"       = "#01665E",
  "Village Farms"       = "#8C510A"
)

save_fig <- function(filename, width = 14, height = 8) {
  ggsave(file.path("figures", filename),
         width = width, height = height, dpi = 150, bg = "white")
  message("Saved figures/", filename)
}

# ── 1. Load 10-K Inputs and Compute Ratios ──────────────────────────────────
# Inputs come from the Inputs sheet of the project workbook (US$ thousands, from
# each company's 10-K via SEC EDGAR XBRL). The ratios are computed here from
# the raw inputs, so this script is an independent check of the Excel formulas.

# Turn headers like "Cash & equivalents" into "cash_equivalents"
clean_col <- function(x) gsub("^_|_$", "", gsub("[^a-z0-9]+", "_", tolower(x)))

inputs <- read_excel("data/MGMT340_Ratio_Analysis_Data.xlsx", sheet = "Inputs", skip = 4) %>%
  rename_with(clean_col) %>%
  select(ticker, company, year = fiscal_year,
         at = total_assets, act = current_assets, lct = current_liabilities,
         che = cash_equivalents, invt = inventory, sale = sales_revenue,
         cogs, gp = gross_profit, ebit = ebit_operating_income,
         xint = interest_expense, ni = net_income, lt = total_liabilities,
         seq = shareholders_equity, ar = accounts_receivable) %>%
  filter(!is.na(ticker))

short_names <- c(FDP = "Fresh Del Monte", CTVA = "Corteva", VFF = "Village Farms",
                 LMNR = "Limoneira", ALCO = "Alico", TRC = "Tejon Ranch",
                 SDOT = "Sadot Group", LOCL = "Local Bounti",
                 RKDA = "Arcadia Biosciences", EDBL = "Edible Garden")

# Average of this year and last year for the same company (ending balance if no prior year)
avg_bal <- function(x) ifelse(is.na(lag(x)), x, (x + lag(x)) / 2)
safe_div <- function(n, d) ifelse(is.na(n) | is.na(d) | d == 0, NA_real_, n / d)

df <- inputs %>%
  arrange(ticker, year) %>%
  group_by(ticker) %>%
  mutate(
    current_ratio        = safe_div(act, lct),
    acid_test            = safe_div(act - coalesce(invt, 0), lct),   # quick ratio
    cash_ratio           = safe_div(che, lct),
    debt_ratio           = safe_div(lt, at),
    interest_coverage    = ifelse(!is.na(xint) & xint > 0, ebit / xint, NA_real_),
    debt_to_equity       = ifelse(!is.na(seq) & seq > 0, lt / seq, NA_real_),
    asset_turnover       = safe_div(sale, avg_bal(at)),
    inventory_turnover   = ifelse(avg_bal(invt) > 0, cogs / avg_bal(invt), NA_real_),
    receivables_turnover = safe_div(sale, avg_bal(ar)),
    days_to_turnover     = ifelse(inventory_turnover > 0, 365 / inventory_turnover, NA_real_),  # days inventory outstanding
    gp_margin            = safe_div(gp, sale),
    operating_margin     = safe_div(ebit, sale),
    roa                  = safe_div(ni, avg_bal(at)),
    # ROE only when equity is positive at both the start and end of the year
    roe                  = ifelse(!is.na(seq) & seq > 0 & (is.na(lag(seq)) | lag(seq) > 0),
                                  ni / avg_bal(seq), NA_real_)
  ) %>%
  ungroup() %>%
  filter(year >= 2020) %>%                      # FY2019 rows exist only to build FY2020 averages
  mutate(company = short_names[ticker], year = as.integer(year))

glimpse(df)

# ── 2. Export Consolidated Ratios ────────────────────────────────────────────

ratios_out <- df %>%
  select(year, company,
         current_ratio, acid_test, cash_ratio,
         debt_ratio, interest_coverage, debt_to_equity,
         asset_turnover, inventory_turnover, receivables_turnover, days_to_turnover,
         gp_margin, operating_margin, roa, roe) %>%
  arrange(company, year)

write_csv(ratios_out,  "ratios.csv")
write_xlsx(ratios_out, "ratios.xlsx")
message("Saved ratios.csv and ratios.xlsx")

# ── 3. Helper: Time-Series Plot for One Ratio ────────────────────────────────
# Generates a clean faceted line chart per company for a given ratio.

plot_timeseries <- function(data, ratio_col, title, y_label,
                            y_pct = FALSE, ylim_cap = NULL) {
  p_data <- data %>%
    select(year, company, value = {{ ratio_col }}) %>%
    filter(!is.na(value))
  
  if (!is.null(ylim_cap)) {
    p_data <- p_data %>%
      mutate(value = pmin(pmax(value, -ylim_cap), ylim_cap))
  }
  
  p <- ggplot(p_data, aes(x = year, y = value, colour = company, group = company)) +
    geom_line(linewidth = 0.9) +
    geom_point(size = 2.2) +
    scale_colour_manual(values = company_colours, name = NULL) +
    scale_x_continuous(breaks = unique(p_data$year)) +
    labs(title = title, x = "Year", y = y_label) +
    theme_minimal(base_size = 12) +
    theme(
      legend.position   = "bottom",
      legend.text       = element_text(size = 9),
      plot.title        = element_text(face = "bold", size = 14),
      panel.grid.minor  = element_blank(),
      strip.text        = element_text(face = "bold")
    ) +
    guides(colour = guide_legend(nrow = 2))
  
  if (y_pct) p <- p + scale_y_continuous(labels = percent_format(accuracy = 0.1))
  
  p
}

# ── 4. TIME-SERIES PLOTS: LIQUIDITY RATIOS ───────────────────────────────────

message("\n── Liquidity ratios ──")

p_current <- plot_timeseries(df, current_ratio, "Current Ratio by Company",
                             "Current Ratio", ylim_cap = 10)
p_acid    <- plot_timeseries(df, acid_test,     "Acid-Test (Quick) Ratio by Company",
                             "Quick Ratio",    ylim_cap = 10)
p_cash    <- plot_timeseries(df, cash_ratio,    "Cash Ratio by Company",
                             "Cash Ratio",     ylim_cap = 6)

(p_current / p_acid / p_cash) +
  plot_annotation(
    title    = "Liquidity Ratios - Time Series by Company",
    subtitle = "Capped at ±10 / ±6 to improve readability",
    theme    = theme(plot.title = element_text(face = "bold", size = 16))
  )
save_fig("01_liquidity_timeseries.png", height = 18)

# ── 5. TIME-SERIES PLOTS: LEVERAGE / SOLVENCY ────────────────────────────────

message("── Leverage ratios ──")

p_debt_r  <- plot_timeseries(df, debt_ratio,      "Debt Ratio by Company",
                             "Debt Ratio",        ylim_cap = 2)
p_de      <- plot_timeseries(df, debt_to_equity,  "Debt-to-Equity by Company",
                             "D/E Ratio",         ylim_cap = 15)
p_int_cov <- plot_timeseries(df, interest_coverage,"Interest Coverage by Company",
                             "Coverage (×)",      ylim_cap = 50)

(p_debt_r / p_de / p_int_cov) +
  plot_annotation(
    title    = "Leverage & Solvency Ratios - Time Series by Company",
    subtitle = "Extreme outliers winsorised for legibility",
    theme    = theme(plot.title = element_text(face = "bold", size = 16))
  )
save_fig("02_leverage_timeseries.png", height = 18)

# ── 6. TIME-SERIES PLOTS: EFFICIENCY RATIOS ──────────────────────────────────

message("── Efficiency ratios ──")

p_at  <- plot_timeseries(df, asset_turnover,       "Asset Turnover by Company",
                         "Turnover (×)",            ylim_cap = 12)
p_inv <- plot_timeseries(df, inventory_turnover,   "Inventory Turnover by Company",
                         "Turnover (×)",            ylim_cap = 100)
p_rec <- plot_timeseries(df, receivables_turnover, "Receivables Turnover by Company",
                         "Turnover (×)",            ylim_cap = 100)
p_dtt <- plot_timeseries(df, days_to_turnover,     "Days Inventory Outstanding (365 / Inventory Turnover)",
                         "Days",                    ylim_cap = 200)

(p_at / p_inv) / (p_rec / p_dtt) +
  plot_annotation(
    title = "Efficiency Ratios - Time Series by Company",
    theme = theme(plot.title = element_text(face = "bold", size = 16))
  )
save_fig("03_efficiency_timeseries.png", height = 20)

# ── 7. TIME-SERIES PLOTS: PROFITABILITY RATIOS ───────────────────────────────

message("── Profitability ratios ──")

p_gpm  <- plot_timeseries(df, gp_margin,       "Gross Profit Margin by Company",
                          "GP Margin", y_pct = TRUE, ylim_cap = 2)
p_om   <- plot_timeseries(df, operating_margin,"Operating Margin by Company",
                          "Op. Margin", y_pct = TRUE, ylim_cap = 2)
p_roa  <- plot_timeseries(df, roa,             "Return on Assets (ROA) by Company",
                          "ROA", y_pct = TRUE, ylim_cap = 1.5)
p_roe  <- plot_timeseries(df, roe,             "Return on Equity (ROE) by Company",
                          "ROE", y_pct = TRUE, ylim_cap = 3)

(p_gpm / p_om) / (p_roa / p_roe) +
  plot_annotation(
    title = "Profitability Ratios - Time Series by Company",
    theme = theme(plot.title = element_text(face = "bold", size = 16))
  )
save_fig("04_profitability_timeseries.png", height = 20)

# ── 8. SIDE-BY-SIDE COMPARISONS: BAR CHARTS ──────────────────────────────────
# Faceted bar charts: one panel per year, bars = companies.

plot_comparison <- function(data, ratio_col, title, y_label,
                            y_pct = FALSE, ylim_cap = NULL) {
  p_data <- data %>%
    select(year, company, value = {{ ratio_col }}) %>%
    filter(!is.na(value))
  
  if (!is.null(ylim_cap)) {
    p_data <- p_data %>%
      mutate(value = pmin(pmax(value, -ylim_cap), ylim_cap))
  }
  
  p <- ggplot(p_data, aes(x = reorder(company, value), y = value, fill = company)) +
    geom_col(width = 0.7, alpha = 0.9) +
    geom_hline(yintercept = 0, linewidth = 0.4, colour = "grey30") +
    facet_wrap(~ year, scales = "free_x", nrow = 1) +
    scale_fill_manual(values = company_colours, guide = "none") +
    coord_flip() +
    labs(title = title, x = NULL, y = y_label) +
    theme_minimal(base_size = 10) +
    theme(
      plot.title       = element_text(face = "bold", size = 13),
      strip.text       = element_text(face = "bold"),
      panel.grid.major.y = element_blank()
    )
  
  if (y_pct) p <- p + scale_y_continuous(labels = percent_format(accuracy = 1))
  p
}

message("\n── Cross-company comparison charts ──")

# Liquidity
plot_comparison(df, current_ratio, "Current Ratio - Cross-Company Comparison",
                "Current Ratio", ylim_cap = 10)
save_fig("05_comp_current_ratio.png", width = 18, height = 7)

plot_comparison(df, acid_test, "Quick Ratio - Cross-Company Comparison",
                "Quick Ratio", ylim_cap = 10)
save_fig("06_comp_acid_test.png", width = 18, height = 7)

# Leverage
plot_comparison(df, debt_ratio, "Debt Ratio - Cross-Company Comparison",
                "Debt Ratio", ylim_cap = 2)
save_fig("07_comp_debt_ratio.png", width = 18, height = 7)

plot_comparison(df, debt_to_equity, "Debt-to-Equity - Cross-Company Comparison",
                "D/E Ratio", ylim_cap = 15)
save_fig("08_comp_debt_equity.png", width = 18, height = 7)

# Efficiency
plot_comparison(df, asset_turnover, "Asset Turnover - Cross-Company Comparison",
                "Asset Turnover (×)", ylim_cap = 12)
save_fig("09_comp_asset_turnover.png", width = 18, height = 7)

# Profitability
plot_comparison(df, gp_margin, "Gross Profit Margin - Cross-Company Comparison",
                "GP Margin", y_pct = TRUE, ylim_cap = 1.5)
save_fig("10_comp_gp_margin.png", width = 18, height = 7)

plot_comparison(df, operating_margin, "Operating Margin - Cross-Company Comparison",
                "Op. Margin", y_pct = TRUE, ylim_cap = 1.5)
save_fig("11_comp_op_margin.png", width = 18, height = 7)

plot_comparison(df, roa, "ROA - Cross-Company Comparison",
                "ROA", y_pct = TRUE, ylim_cap = 1)
save_fig("12_comp_roa.png", width = 18, height = 7)

plot_comparison(df, roe, "ROE - Cross-Company Comparison",
                "ROE", y_pct = TRUE, ylim_cap = 3)
save_fig("13_comp_roe.png", width = 18, height = 7)

# ── 9. HEATMAP: Ratio Rankings per Year ──────────────────────────────────────
# For each ratio, rank companies 1 (best) to N (worst) within each year.

message("\n── Heatmap of ratio rankings ──")

rank_ratios <- df %>%
  select(year, company,
         `Current Ratio`    = current_ratio,
         `Quick Ratio`      = acid_test,
         `Cash Ratio`       = cash_ratio,
         `Debt Ratio`       = debt_ratio,
         `D/E`              = debt_to_equity,
         `Int. Coverage`    = interest_coverage,
         `Asset Turnover`   = asset_turnover,
         `Inv. Turnover`    = inventory_turnover,
         `GP Margin`        = gp_margin,
         `Op. Margin`       = operating_margin,
         `ROA`              = roa,
         `ROE`              = roe
  ) %>%
  pivot_longer(-c(year, company), names_to = "ratio", values_to = "value") %>%
  filter(!is.na(value)) %>%
  group_by(year, ratio) %>%
  # Higher = better for all except Debt Ratio and D/E
  mutate(rank_pct = case_when(
    ratio %in% c("Debt Ratio", "D/E") ~ percent_rank(-value),
    TRUE                               ~ percent_rank(value)
  )) %>%
  ungroup()

ggplot(rank_ratios, aes(x = factor(year), y = company, fill = rank_pct)) +
  geom_tile(colour = "white", linewidth = 0.4) +
  facet_wrap(~ ratio, ncol = 4) +
  scale_fill_distiller(palette = "RdYlGn", direction = 1,
                       name = "Percentile\n(green = better)",
                       labels = percent_format(accuracy = 1)) +
  labs(
    title    = "Financial Ratio Performance Heatmap",
    subtitle = "Percentile rank within each year (green = top performer, red = bottom)",
    x = "Year", y = NULL
  ) +
  theme_minimal(base_size = 9) +
  theme(
    axis.text.x      = element_text(angle = 45, hjust = 1),
    plot.title       = element_text(face = "bold", size = 14),
    strip.text       = element_text(face = "bold", size = 8),
    legend.position  = "right"
  )
save_fig("14_heatmap_rankings.png", width = 18, height = 13)

# ── 10. DASHBOARD-STYLE SUMMARY ──────────────────────────────────────────────
# One-page panel combining key ratios for the most recent complete year.

message("\n── Dashboard summary ──")

latest_year <- df %>%
  count(year) %>%
  filter(n == max(n)) %>%          # year with most companies reporting
  slice_max(year, n = 1) %>%
  pull(year)

dash_data <- df %>%
  filter(year == latest_year) %>%
  mutate(company_short = str_trunc(company, 18, side = "right", ellipsis = "…"))

make_dash_bar <- function(data, col, title, pct = FALSE, cap = NULL) {
  d <- data %>%
    select(company_short, v = {{ col }}) %>%
    filter(!is.na(v))
  if (!is.null(cap)) d <- mutate(d, v = pmin(pmax(v, -cap), cap))
  
  p <- ggplot(d, aes(x = reorder(company_short, v), y = v,
                     fill = v > 0)) +
    geom_col(alpha = 0.85, width = 0.7, show.legend = FALSE) +
    geom_hline(yintercept = 0, linewidth = 0.5) +
    coord_flip() +
    scale_fill_manual(values = c("TRUE" = "#2166AC", "FALSE" = "#D6604D")) +
    labs(title = title, x = NULL, y = NULL) +
    theme_minimal(base_size = 9) +
    theme(plot.title = element_text(face = "bold", size = 9),
          panel.grid.major.y = element_blank())
  if (pct) p <- p + scale_y_continuous(labels = percent_format(accuracy = 1))
  p
}

d1  <- make_dash_bar(dash_data, current_ratio,    "Current Ratio",    cap = 10)
d2  <- make_dash_bar(dash_data, acid_test,        "Quick Ratio",      cap = 10)
d3  <- make_dash_bar(dash_data, debt_ratio,       "Debt Ratio",       cap = 2)
d4  <- make_dash_bar(dash_data, debt_to_equity,   "D/E Ratio",        cap = 15)
d5  <- make_dash_bar(dash_data, asset_turnover,   "Asset Turnover")
d6  <- make_dash_bar(dash_data, inventory_turnover,"Inv. Turnover",   cap = 80)
d7  <- make_dash_bar(dash_data, gp_margin,        "GP Margin",  pct = TRUE, cap = 1.5)
d8  <- make_dash_bar(dash_data, operating_margin, "Op. Margin", pct = TRUE, cap = 1.5)
d9  <- make_dash_bar(dash_data, roa,              "ROA",        pct = TRUE, cap = 1)
d10 <- make_dash_bar(dash_data, roe,              "ROE",        pct = TRUE, cap = 3)

(d1 | d2 | d3 | d4 | d5) /
  (d6 | d7 | d8 | d9 | d10) +
  plot_annotation(
    title    = glue::glue("Financial Dashboard - {latest_year}"),
    subtitle = "Key ratio snapshot across all companies  |  Capped at extreme outliers",
    caption  = "Blue = positive / above zero   |   Red = negative / below zero",
    theme    = theme(
      plot.title    = element_text(face = "bold", size = 16),
      plot.subtitle = element_text(size = 11),
      plot.caption  = element_text(colour = "grey50")
    )
  )
save_fig("15_dashboard_summary.png", width = 20, height = 11)

# ── 11. TREND SUMMARY TABLE ───────────────────────────────────────────────────
# Print a quick narrative summary: for each company, did each key ratio improve
# or worsen from first to last available year?

message("\n── Trend summary (first vs last year per company) ──")

trend_summary <- df %>%
  select(year, company, current_ratio, debt_ratio,
         gp_margin, operating_margin, roa, roe) %>%
  group_by(company) %>%
  filter(!is.na(roa)) %>%
  summarise(
    across(current_ratio:roe,
           list(
             first = ~ first(na.omit(.x)),
             last  = ~ last(na.omit(.x)),
             trend = ~ ifelse(last(na.omit(.x)) > first(na.omit(.x)),
                              "Up", "Down")
           ),
           .names = "{.col}__{.fn}")
  ) %>%
  select(company, contains("__trend")) %>%
  rename_with(~ str_remove(.x, "__trend")) %>%
  # Label each change as better or worse. For the debt ratio, DOWN is better.
  mutate(
    across(c(current_ratio, gp_margin, operating_margin, roa, roe),
           ~ ifelse(.x == "Up", "Improved", "Declined")),
    debt_ratio = ifelse(debt_ratio == "Down", "Improved", "Declined")
  )

print(trend_summary, n = Inf, width = Inf)
write_csv(trend_summary, "trend_summary.csv")
message("Saved trend_summary.csv")

message("\nDone. Check figures/ for 15 charts, and ratios.xlsx / ratios.csv.")
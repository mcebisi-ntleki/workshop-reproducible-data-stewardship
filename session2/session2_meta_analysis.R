# =============================================================================
# Reproducible Data Stewardship in Life Sciences
# Session 2: Reproducible Workflows in R — Meta-Analysis Pipeline with metafor,
# metadat and tidyverse
# =============================================================================
# Author:       Dr Mcebisi Ntleki
# Affiliation:  University of Oxford
# Date:         15 December 2026
# R version:    4.3+ recommended
#
# Data source:  dat.colditz1994 (metadat R package)
#               Colditz et al. (1994). Efficacy of BCG vaccine in the
#               prevention of tuberculosis. JAMA, 271(9), 698-702.
#               doi:10.1001/jama.1994.03510330076038
#
# Description:  Full reproducible meta-analysis pipeline covering:
#               data loading, inspection, cleaning, effect size calculation,
#               random-effects modelling, moderator analysis, and visualisation.
# =============================================================================


# =============================================================================
# SECTION 0: Load packages
# =============================================================================
# WHY: Every script should declare its dependencies at the top.
# This makes it immediately clear what is needed to run the script,
# and ensures packages are loaded before any functions are called.

# install.packages(c("metafor", "metadat", "ggplot2", "dplyr", "here"))
# (Already installed in Posit Cloud — run the above only if working locally)

library(metafor)   # Meta-analysis models, plots, diagnostics
library(metadat)   # Meta-analysis example datasets including dat.colditz1994
library(ggplot2)   # Publication-quality visualisation
library(dplyr)     # Tidy data manipulation
library(tibble)    # Modern data frames
library(here)      # Reliable file paths relative to project root

# Create output directory if it doesn't exist
dir.create(here("outputs"), showWarnings = FALSE, recursive = TRUE)

# =============================================================================
# SECTION 1: Load and inspect the data
# =============================================================================

# Load BCG vaccine dataset into a clean tibble
dat <- dat.colditz1994 %>% 
  as_tibble()

# Examine raw data structure using tidyverse tools
cat("=== Dataset dimensions ===\n")
glimpse(dat)

# Variable glossary (from metadat documentation):
#   trial  — trial number
#   author — study author(s)
#   year   — publication year
#   tpos   — TB cases in the vaccinated (treated) group
#   tneg   — non-cases in the vaccinated group
#   cpos   — TB cases in the control group
#   cneg   — non-cases in the control group
#   ablat  — absolute latitude of the study location (degrees)
#   alloc  — method of treatment allocation (random, alternate, systematic)

# Check for missing values across all columns
cat("\n=== Missing values per column ===\n")
dat %>% 
  summarise(across(everything(), ~ sum(is.na(.)))) %>% 
  print()

# Summary statistics for numeric variables
cat("\n=== Summary statistics ===\n")
dat %>% 
  select(year, ablat, tpos, cpos) %>% 
  summary() %>% 
  print()

# Distribution of allocation methods
cat("\n=== Studies by allocation method ===\n")
dat %>% 
  count(alloc, name = "study_count") %>% 
  print()


# =============================================================================
# SECTION 2: Calculate effect sizes
# =============================================================================

# WHY: Convert 2x2 contingency counts into standard effect size log risk ratios 
# (logRR).
# A logRR < 0 (or RR < 1.0) indicates that the BCG vaccine reduced TB risk.

dat <- dat %>%
  escalc(
    measure = "RR",             # Risk Ratio
    ai = tpos, bi = tneg,       # Vaccinated cases / non-cases
    ci = cpos, di = cneg,       # Control cases / non-cases
    data = .,
    slab = paste(author, year)  # Study labels
  ) %>%
  as_tibble()

cat("=== Effect sizes added (yi: logRR, vi: sampling variance) ===\n")
dat %>% 
  select(author, year, yi, vi) %>% 
  print(n = 13) 

# EXTENSION TASK:
# Try changing measure = "RR" to measure = "OR" (odds ratio) or "RD" (risk difference).
# How do the yi values change? Does the interpretation change?

###############################################################################
#
#                     TRY IT YOURSELF BEFORE READING FURTHER
#
###############################################################################

# For Odds Ratio:
dat_OR <- dat %>%
  escalc(measure = "OR", 
         ai = tpos, bi = tneg, 
         ci = cpos, di = cneg, 
         data = ., slab = paste(author, year))

dat_OR %>%
  select(author, year, yi, vi) %>%
  print()


# For Risk Difference:
dat_RD <- dat %>%
  escalc(measure = "RD", 
         ai = tpos, bi = tneg, 
         ci = cpos, di = cneg, 
         data = ., slab = paste(author, year))

dat_RD %>%
  select(author, year, yi, vi) %>%
  print()

# =============================================================================
# SECTION 3: Fit a random-effects model
# =============================================================================

res <- rma(
  yi     = yi,
  vi     = vi,
  data   = dat,
  method = "REML"   # Restricted Maximum Likelihood
)

cat("=== Random-effects meta-analysis results ===\n")
print(res)

# Convert pooled log RR back to natural Risk Ratio scale using dplyr
pooled_summary <- tibble(
  pooled_RR = exp(as.numeric(res$beta)),          # or exp(unname(coef(res)))
  ci_lb     = exp(res$ci.lb),                    # Direct from the rma object
  ci_ub     = exp(res$ci.ub),                    # Direct from the rma object
  pct_reduc = (1 - pooled_RR) * 100              # 51% reduction in risk
)

cat("\n=== Pooled result (Risk Ratio scale) ===\n")
cat(sprintf("Pooled RR: %.3f (95%% CI: %.3f to %.3f)\n",
            pooled_summary$pooled_RR, pooled_summary$ci_lb, pooled_summary$ci_ub))
cat(sprintf("Interpretation: BCG vaccination associated with %.0f%% reduction in TB risk\n",
            pooled_summary$pct_reduc))


# =============================================================================
# SECTION 4: Forest plot (ggplot2 approach)
# =============================================================================

# Extract study-level and pooled metrics into a single tidy dataframe for plotting
forest_df <- dat %>%
  mutate(
    study     = paste(author, year, sep = ", "),
    rr        = exp(yi),
    ci_lb     = exp(yi - 1.96 * sqrt(vi)),
    ci_ub     = exp(yi + 1.96 * sqrt(vi)),
    weight    = (1 / vi) / sum(1 / vi) * 100
  ) %>%
  arrange(desc(year))

# Build ggplot2 Forest Plot
p_forest <- ggplot(forest_df, aes(x = rr, y = reorder(study, year))) +
  geom_vline(xintercept = 1.0, linetype = "dashed", color = "gray50") +
  geom_errorbar(aes(xmin = ci_lb, xmax = ci_ub), height = 0.2, 
                color = "#2b5c8f", orientation = "y") +
  geom_point(aes(size = weight), shape = 15, color = "#2b5c8f") +
  # Add overall pooled model estimate as a diamond at bottom
  annotate("polygon", 
           x = c(pooled_summary$ci_lb, pooled_summary$pooled_RR, pooled_summary$ci_ub, pooled_summary$pooled_RR),
           y = c(0, 0.3, 0, -0.3), fill = "darkred") +
  scale_x_log10(breaks = c(0.1, 0.25, 0.5, 1.0, 2.0, 4.0)) +
  scale_size_continuous(guide = "none") +
  labs(
    title = "BCG Vaccine Efficacy Against Tuberculosis",
    subtitle = "Meta-Analysis of 13 Studies (Colditz et al., 1994)",
    x = "Risk Ratio (Log Scale)",
    y = NULL,
    caption = "Square sizes proportional to study weights. Red diamond = Pooled REML Estimate."
  ) +
  theme_minimal(base_size = 12)

# Save ggplot output
ggsave(
  filename = here("outputs", "fig01_forest_plot_bcg.png"),
  plot     = p_forest,
  width    = 9,
  height   = 6,
  dpi      = 300
)

cat("Forest plot saved to: outputs/fig01_forest_plot_bcg.png\n")


# =============================================================================
# SECTION 5: Heterogeneity and funnel plot
# =============================================================================

cat("\n=== Heterogeneity ===\n")
cat(sprintf("I^2 = %.1f%%\n", res$I2))
cat(sprintf("tau^2 = %.4f (between-study variance)\n", res$tau2))
cat(sprintf("Q(%d) = %.2f, p = %.4f\n", res$k - 1, res$QE, res$QEp))

# 1. Prepare data for the funnel plot
funnel_df <- dat %>%
  mutate(rr = exp(yi), se = sqrt(vi))

# 2. Create data for the 95% pseudo-confidence interval (funnel) lines
# We span SE from 0 up to slightly above the maximum SE in our data
se_seq <- seq(0, max(funnel_df$se, na.rm = TRUE) * 1.05, length.out = 100)
pooled_est <- as.numeric(coef(res))

funnel_lines <- tibble(
  se    = se_seq,
  lower = pooled_est - 1.96 * se_seq,
  upper = pooled_est + 1.96 * se_seq
)

# 3. Build ggplot2 Funnel Plot with boundaries
p_funnel <- ggplot(funnel_df, aes(x = yi, y = se)) +
  # Draw the V-shaped pseudo-confidence limit lines
  geom_line(data = funnel_lines, aes(x = lower, y = se), linetype = "dashed", color = "gray50") +
  geom_line(data = funnel_lines, aes(x = upper, y = se), linetype = "dashed", color = "gray50") +
  # Center vertical line for the pooled estimate
  geom_vline(xintercept = pooled_est, linetype = "dashed", color = "darkred") +
  # Study points
  geom_point(size = 3, color = "#2b5c8f", alpha = 0.8) +
  scale_y_reverse() + # Standard meta-analysis convention: inverted SE axis
  labs(
    title = "Funnel Plot — BCG Vaccine Studies",
    x = "Log Risk Ratio (yi)",
    y = "Standard Error (se)"
  ) +
  theme_minimal(base_size = 12)

# Save ggplot output
ggsave(
  filename = here("outputs", "fig02_funnel_plot_bcg.png"),
  plot     = p_funnel,
  width    = 7,
  height   = 5, 
  dpi      = 300
)

cat("Funnel plot saved to: outputs/fig02_funnel_plot_bcg.png\n")

cat("\n=== Egger's test for publication bias ===\n")
regtest(res)

# =============================================================================
# SECTION 6: Moderator analysis (meta-regression)
# =============================================================================

res_mod <- rma(
  yi   = yi,
  vi   = vi,
  mods = ~ ablat,
  data = dat,
  method = "REML"
)

cat("=== Moderator analysis: latitude ===\n")
print(res_mod)

# Prepare prediction dataset for meta-regression curve
pred_grid <- tibble(ablat = seq(min(dat$ablat), max(dat$ablat), length.out = 100))
preds <- predict(res_mod, newmods = pred_grid$ablat)

pred_df <- pred_grid %>%
  mutate(
    fit_yi = preds$pred,
    ci_lb  = preds$ci.lb,
    ci_ub  = preds$ci.ub,
    fit_rr = exp(fit_yi)
  )

meta_reg_df <- dat %>%
  mutate(
    rr     = exp(yi),
    weight = 1 / vi
  )

p_reg <- ggplot(meta_reg_df, aes(x = ablat, y = yi)) +
  geom_ribbon(data = pred_df, aes(x = ablat, y = fit_yi, ymin = ci_lb, ymax = ci_ub), 
              fill = "#2b5c8f", alpha = 0.2) +
  geom_line(data = pred_df, aes(x = ablat, y = fit_yi), color = "#2b5c8f", linewidth = 1) +
  geom_point(aes(size = weight), color = "#2b5c8f", alpha = 0.7) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
  scale_size_continuous(guide = "none") +
  labs(
    title = "BCG Efficacy vs Absolute Latitude — Meta-Regression",
    subtitle = sprintf("Variance Explained (R^2): %.1f%%", res_mod$R2),
    x = "Absolute Latitude (degrees from equator)",
    y = "Log Risk Ratio (yi)"
  ) +
  theme_minimal(base_size = 12)

ggsave(
  filename = here("outputs", "fig03_meta_regression_latitude.png"),
  plot     = p_reg,
  width    = 8,
  height   = 5,
  dpi      = 300
)

cat("Meta-regression plot saved to: outputs/fig03_meta_regression_latitude.png\n")
cat(sprintf("\nR^2 (variance explained by latitude): %.1f%%\n", res_mod$R2))

# EXTENSION TASK:
# Add year as a second moderator: mods = ~ ablat + year
# Does time of publication explain additional heterogeneity?


# EXTENSION TASK: Multivariable Meta-Regression
res_multi <- rma(
  yi     = yi, 
  vi     = vi, 
  mods   = ~ ablat + I(year - 1970), 
  data   = dat, 
  method = "REML"
)

cat("=== Multivariable Meta-Regression: Latitude + Publication Year ===\n")
print(res_multi)

cat(sprintf("\nNew R^2 (variance explained by both moderators): %.1f%%\n", res_multi$R2))


# =============================================================================
# SECTION 7: Export summary table
# =============================================================================

summary_table <- dat %>%
  mutate(
    RR    = round(exp(yi), 3),
    CI_lo = round(exp(yi - 1.96 * sqrt(vi)), 3),
    CI_hi = round(exp(yi + 1.96 * sqrt(vi)), 3)
  ) %>%
  select(author, year, alloc, ablat, tpos, cpos, RR, CI_lo, CI_hi)

cat("\n=== Study-level summary table ===\n")
print(summary_table) 

write.csv(
  summary_table,
  file = here("outputs", "table01_study_level_results.csv"),
  row.names = FALSE
)

cat("Summary table saved to: outputs/table01_study_level_results.csv\n")


# =============================================================================
# SECTION 8: sessionInfo — always last
# =============================================================================

cat("\n=== Session Information ===\n")
sessionInfo()

# =============================================================================
# END OF SESSION 2
# =============================================================================
# Key takeaways:
#   1. escalc() converts raw counts to effect sizes — document which measure
#   2. Random-effects models are almost always preferable in biomedical MA
#   3. High I^2 motivates moderator analysis — don't just report it, explore it
#   4. Save all figures with explicit dimensions and resolution
#   5. Export tables as CSV — not as printed output only
#   6. sessionInfo() at the end of every script
#
# Next session: Python for text data, NLP, and connecting R and Python
# using the reticulate package.
# =============================================================================

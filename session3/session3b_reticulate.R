# =============================================================================
# Reproducible Data Stewardship in Life Sciences
# Session 3b: Integrating R and Python with reticulate
# =============================================================================
# Author:       Dr Mcebisi Ntleki
# Affiliation:  University of Oxford
# Date:         16 December 2026
# R version:    4.3+ recommended
#
# Description:  Loads the CSV output from session3_pubmed_nlp.py into R
#               using reticulate, then produces publication-quality
#               visualisations of the NLP results.
#               Demonstrates a unified R + Python pipeline.
#
# Prerequisites: session3_pubmed_nlp.py must have been run first,
#               producing outputs/article_summary_for_R.csv
# =============================================================================


# =============================================================================
# SECTION 0: Setup
# =============================================================================

library(reticulate)   # R-Python bridge
library(ggplot2)      # visualisation
library(dplyr)        # data manipulation
library(tidyr)        # reshaping data
library(readr)        # for read_csv
library(here)         # reliable file paths

# Confirm reticulate can find Python
py_config()

# Check which Python is being used — important for reproducibility
cat("Python version in use:\n")
py_version <- py_run_string("import sys; x = sys.version", local = TRUE)
cat(py_version$x, "\n")

# Create output directory
dir.create(here("outputs"), showWarnings = FALSE, recursive = TRUE)


# =============================================================================
# WORKSHOP ROUTE CONFIGURATION
# =============================================================================
# Choose your workflow route:
#   TRUE  = Route A (Full Pipeline: Run Python via reticulate, then load data)
#   FALSE = Route B (Fast Track: Skip Python fetch, load pre-computed CSV 
#           from disk)

RUN_PYTHON_PIPELINE <- FALSE  # <-- Flip to TRUE if you don't want to skip the API call

# =============================================================================
# SECTION 1: Python Pipeline Execution (Route A vs Route B)
# =============================================================================

if (RUN_PYTHON_PIPELINE) {
  cat("=== ROUTE A SELECTED: Running Python NLP pipeline via reticulate ===\n")
  source_python(here("session3", "session3_pubmed_nlp.py"))
  cat("Python pipeline complete. Outputs written to disk.\n\n")
  
} else {
  cat("=== ROUTE B SELECTED: Skipping Python execution (using cached data) ===\n\n")
}


# =============================================================================
# SECTION 2: Load Data into R (The Universal Handoff)
# =============================================================================
# Regardless of whether you chose Route A or Route B, R now reads 
# the standardised CSV file produced by the pipeline.

summary_path <- here("outputs", "article_summary_for_R.csv")

if (!file.exists(summary_path)) {
  stop(
    "article_summary_for_R.csv not found in outputs/.\n",
    "Please set RUN_PYTHON_PIPELINE <- TRUE and re-run to generate it."
  )
}

df <- read_csv(summary_path)

cat("=== Data successfully loaded into R ===\n")
glimpse(df)

# -----------------------------------------------------------------------------
# ADVANCED NOTE FOR INSTRUCTORS (Optional mention for participants):
# Alternatively, instead of reading from a CSV file, reticulate lets 
# you pull 
# objects directly from Python memory:
#   df_from_py <- py$summary_df
# We use the CSV approach here because writing and reading flat files 
# creates a permanent, reproducible audit trail.
# -----------------------------------------------------------------------------

# =============================================================================
# SECTION 3: Visualisation 1 — Article count by year
# =============================================================================

df$year <- as.integer(df$year)

# The following code says in words: 'Take the dataframe, drop missing years, 
# count the totals per year, and pipe them straight into a bar chart'.
p1 <- df %>%
  filter(!is.na(year)) %>%
  count(year) %>%
  ggplot(aes(x = year, y = n)) +
  geom_col(fill = "#3B6D9E", width = 0.7) +
  geom_text(aes(label = n), vjust = -0.5, size = 3.5, colour = "grey30") +
  scale_x_continuous(breaks = unique(df$year[!is.na(df$year)])) +
  labs(
    title    = "PubMed Articles Retrieved by Year",
    subtitle = paste0('Query: "vaccine efficacy"[Title] AND "randomized controlled trial"[pt]'),
    x        = "Publication year",
    y        = "Number of articles",
    caption  = paste0("Source: PubMed E-utilities API. Retrieval date: ",
                      unique(df$retrieval_date))
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title    = element_text(face = "bold"),
    plot.subtitle = element_text(colour = "grey50", size = 9),
    plot.caption  = element_text(colour = "grey60", size = 8)
  )

print(p1)

ggsave(
  filename = here("outputs", "fig04_articles_by_year.png"),
  plot     = p1,
  width    = 8,
  height   = 5,
  dpi      = 300
)
cat("Saved: fig04_articles_by_year.png\n")


# =============================================================================
# SECTION 4: Visualisation 2 — Top terms frequency bar chart
# =============================================================================

freq_path <- here("outputs", "corpus_word_frequencies.csv")

if (file.exists(freq_path)) {
  freq_df <- read_csv(freq_path)

  p2 <- freq_df %>%
    slice_head(n = 20) %>%
    mutate(term = reorder(term, count)) %>%
    ggplot(aes(x = count, y = term)) +
    geom_col(fill = "#3B7A57", width = 0.7) +
    geom_text(aes(label = count), hjust = -0.2, size = 3.2, colour = "grey30") +
    xlim(0, max(freq_df$count[1:20]) * 1.15) +
    labs(
      title    = "Top 20 Terms in Vaccine Efficacy Abstracts",
      subtitle = "After stopword removal (English + domain-specific)",
      x        = "Term frequency (corpus-level)",
      y        = NULL,
      caption  = paste0("n = ", nrow(df), " abstracts. Source: PubMed.")
    ) +
    theme_minimal(base_size = 12) +
    theme(
      plot.title    = element_text(face = "bold"),
      plot.subtitle = element_text(colour = "grey50", size = 9),
      plot.caption  = element_text(colour = "grey60", size = 8)
    )

  print(p2)

  ggsave(
    filename = here("outputs", "fig05_top_terms.png"),
    plot     = p2,
    width    = 8,
    height   = 6,
    dpi      = 300
  )
  cat("Saved: fig05_top_terms.png\n")

} else {
  cat("corpus_word_frequencies.csv not found — skipping term frequency plot.\n")
}


# =============================================================================
# SECTION 5: Visualisation 3 — Target term hits per article
# =============================================================================

p3 <- df %>%
  filter(!is.na(target_hits)) %>%
  ggplot(aes(x = target_hits)) +
  geom_histogram(
    binwidth = 1,
    fill     = "#8B4E9E",
    colour   = "white",
    linewidth = 0.3
  ) +
  scale_x_continuous(breaks = 0:max(df$target_hits, na.rm = TRUE)) +
  labs(
    title    = "Distribution of Target Term Hits per Abstract",
    subtitle = 'Terms: "adverse event", "efficacy", "safety", "immunogenicity", "seroconversion"',
    x        = "Number of target terms matched",
    y        = "Number of abstracts",
    caption  = paste0("n = ", nrow(df), " abstracts")
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title    = element_text(face = "bold"),
    plot.subtitle = element_text(colour = "grey50", size = 9),
    plot.caption  = element_text(colour = "grey60", size = 8)
  )

print(p3)

ggsave(
  filename = here("outputs", "fig06_target_hits_distribution.png"),
  plot     = p3,
  width    = 7,
  height   = 5,
  dpi      = 300
)
cat("Saved: fig06_target_hits_distribution.png\n")


# =============================================================================
# SECTION 6: Explore top 5 terms per article
# =============================================================================
# The top5_terms column is pipe-delimited (e.g. 
# "vaccine|efficacy|trial|dose|week")
# We can split it and analyse which terms are most 
# characteristic per article.

top5_expanded <- df %>%
  select(pmid, year, top5_terms) %>%
  mutate(term = strsplit(top5_terms, "\\|")) %>%
  unnest(term) %>%
  filter(term != "")

top5_expanded <- df %>%
  select(pmid, year, top5_terms) %>%
  filter(!is.na(top5_terms), top5_terms != "") %>%
  mutate(term = strsplit(top5_terms, "\\|")) %>%
  unnest(term) %>%
  mutate(term = trimws(term)) %>%
  filter(term != "")

cat("\n=== Most common top-5 terms across articles ===\n")
top5_expanded %>%
  count(term, sort = TRUE) %>%
  slice_head(n = 15) %>%
  print()

# EXTENSION: Make a heatmap of which terms appear in which year

##############################################################################
#                                                                            #  
# ATTEMPT THE PROBLEM BEFORE PROCEEDING TO THE SUGGESTED SOLUTION BELOW      #
#                                                                            #
##############################################################################

top10_terms <- top5_expanded %>%
  count(term, sort = TRUE) %>%
  slice_head(n = 10) %>%
  pull(term)

top5_expanded %>%
  filter(term %in% top10_terms, year != "Unknown") %>%
  count(year, term) %>%
  mutate(term = factor(term, levels = rev(top10_terms))) %>%
  ggplot(aes(x = factor(year), y = term, fill = n)) +
  geom_tile(color = "white", linewidth = 0.3) +
  scale_fill_gradient(low = "#EBF2F7", high = "#3B6D9E", name = "Articles") +
  labs(
    title = "Top-10 Terms Across Publication Years",
    x = "Publication Year",
    y = NULL
  ) +
  theme_minimal()



# =============================================================================
# SECTION 7: sessionInfo — always last
# =============================================================================

cat("\n=== Session Information ===\n")
sessionInfo()

# =============================================================================
# END OF SESSION 3b
# =============================================================================
# Key takeaways:
#   1. source_python() lets you run a Python script from R — one entry point
#   2. py$ accesses Python objects directly from R (no CSV needed)
#   3. Clean CSVs are the safest interoperability format between languages
#   4. ggplot2 + outputs from Python NLP = unified reproducible pipeline
#   5. ggsave() with explicit width, height, dpi for all saved figures
#
# Workshop complete. All outputs are in the outputs/ folder.
# 
# =============================================================================

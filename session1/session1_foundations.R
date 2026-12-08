# =============================================================================
# Reproducible Data Stewardship in Life Sciences
# Session 1: Foundations — Data Stewardship and Reproducible Thinking
# =============================================================================
# Author:       Dr Mcebisi Ntleki
# Affiliation:  University of Oxford
# Date:         14 December 2026
# R version:    4.3+ recommended
# Description:  Introduction to FAIR principles, file organisation,
#               README writing, and Posit Cloud orientation.
#               No prior R experience required for this session.
# =============================================================================

# HOW TO USE THIS SCRIPT
# ----------------------
# Work through each section in order. Lines beginning with # are comments
# explaining what is happening and why. Lines without # are code — run them
# by placing your cursor on the line and pressing Ctrl+Enter (Cmd+Enter on Mac),
# or by clicking the Run button in the top right of the script panel.


# =============================================================================
# SECTION 0: Check your environment
# =============================================================================

# First, confirm R is working and check the current version.
R.version.string   # Should return R version 4.6.1 or higher

# Check your working directory — this is where R looks for files by default.
# In Posit Cloud, this should already point to the shared project folder.
getwd()

# Expected console output

# > getwd()
# [1] "/cloud/project"

# List files in the current directory.
list.files()

# Expected console output

# > list.files()
# [1] "my_project"    "my-env"        "outputs"       "project.Rproj"
# [5] "README.md"      "session1"      "session2"      "session3"

# If you see the workshop files listed above, your environment is set up correctly.
# If not, raise your hand and the helper will assist you.


# =============================================================================
# SECTION 1: Why does file organisation matter?
# =============================================================================

# Before we write any code, we should first think about the problem 
# we're trying to solve.
#
# Exercise 1.1 — DISCUSSION (no code needed)
# ------------------------------------------
# Look at the two folder structures below. Which one would you rather
# inherit from a colleague and Why?
#
# FOLDER A (bad):
#   analysis_FINAL.R
#   analysis_FINAL_v2.R
#   analysis_FINAL_v2_REVISED.R
#   data.csv
#   data_new.csv
#   results.png
#   results_better.png
#   results_USE_THIS_ONE.png
#
# FOLDER B (good):
#   raw/
#     vaccine_trials_01-06-2026.csv
#   processed/
#     vaccine_trials_clean.csv
#   analysis/
#     01_clean_data.R
#     02_fit_model.R
#     03_plot_results.R
#   outputs/
#     forest_plot_15-06-2026.png
#   README.md
#
# The key differences:
#   - Dates in filenames (DDMMYYYY) make ordering unambiguous
#   - Numbered scripts show the intended order of execution
#   - Folders separate raw data (never touch) from outputs (can regenerate)
#   - README tells the next person (or future you) what everything is


# =============================================================================
# SECTION 2: File naming conventions in practice
# =============================================================================

# R can help us think about naming. Let's look at some examples.

# Good file names: descriptive, dated, no white spaces
good_names <- c(
  "01062024_vaccine_trials_raw.csv",       # date first -> sorts chronologically
  "15062024_vaccine_trials_clean.csv",
  "01_load_and_clean.R",                   # numbered -> clear execution order
  "02_fit_meta_analysis.R",
  "fig01_forest_plot_bcg.png"              # figure number -> matches paper
)

# Bad file names: vague, no dates, spaces, or version chaos
bad_names <- c(
  "data.csv",             # What data? From when?
  "analysis FINAL.R",     # Spaces break many tools; FINAL never is
  "results2.png",         # Which results? Version 2 of what?
  "untitled.R"            # Please, no.
)

# Print them side by side for comparison
cat("=== Good names ===\n")
cat(paste(good_names, collapse = "\n"), "\n\n")

cat("=== Bad names ===\n")
cat(paste(bad_names, collapse = "\n"), "\n")


# =============================================================================
# SECTION 3: Building a project folder structure
# =============================================================================

# We'll create a reproducible folder structure programmatically.
# This means the structure itself is documented and recreatable.

# Define the folders we want
project_folders <- c(
  "raw",        # Original data — never modify these files directly
  "processed",  # Cleaned or transformed data
  "analysis",   # R and Python scripts
  "outputs",    # Figures, tables, reports
  "docs"        # README, metadata, notes
)

# Create them (in a subfolder called 'my_project' so we don't clutter things)
project_root <- "my_project"

for (folder in project_folders) {
  dir.create(
    path      = file.path(project_root, folder),
    recursive = TRUE,   # creates parent directories if needed
    showWarnings = FALSE
  )
}

# Verify the structure was created
list.files(project_root, include.dirs = TRUE, recursive = TRUE)

# WHY DO THIS IN CODE?
# If you set up folders by hand, there's no record of how you did it.
# Doing it in a script means: (1) it's documented, (2) it's reproducible,
# (3) collaborators can recreate your structure exactly.


# =============================================================================
# SECTION 4: The here package — reliable file paths
# =============================================================================

# One of the most common reproducibility failures is broken file paths.
# Absolute paths like "C:/Users/John/Desktop/project/data.csv" break
# immediately on any other computer.
#
# The `here` package solves this by always building paths relative to the
# project root — wherever that happens to be on any given machine.

# Install if needed (already installed in Posit Cloud)
# install.packages("here")
library(here)

# here() returns the project root
here()

# Build a path to a (hypothetical) data file
here("raw", "vaccine_trials_2024-03-01.csv")

# This path will work identically on your laptop, your collaborator's machine,
# and on Posit Cloud — as long as the project structure is the same.

# RULE: Never use setwd() in a script you intend to share.
# Use here() instead.


# =============================================================================
# SECTION 5: Writing a README
# =============================================================================

# A README is the first thing anyone reads when they encounter your project.
# It should answer: What is this? How do I use it? What do I need?

# Let's write a README programmatically and save it to our project folder.
# Again — doing this in code means it's part of your reproducible record.

readme_content <- "
# Project: BCG Vaccine Meta-Analysis Workshop

## Overview
This project reproduces a meta-analysis of BCG vaccine efficacy against
tuberculosis using the `dat.colditz1994` dataset from the `metadat` R package.
Created as part of the Reproducible Data Stewardship workshop (Oxford, 2026).

## Data source
- Dataset: `dat.colditz1994` (metadat R package, v1.6+)
- Original publication: Colditz et al. (1994), JAMA, 271(9), 698-702.
  doi:10.1001/jama.1994.03510330076038
- No external data files required — data loads directly from the R package.

## Requirements
- R >= 4.3.0
- Packages: metafor, metadat, ggplot2, dplyr, here
- Python >= 3.9 (Session 3 only)
- Python packages: pandas, nltk, spacy, biopython (Session 3 only)
- Computing environment: Posit Cloud (shared workspace provided)

## File structure
  raw/           Original data (if any external files are added)
  processed/     Cleaned or derived data files
  analysis/      R and Python scripts (numbered in execution order)
  outputs/       Figures and tables generated by scripts
  docs/          Additional documentation and metadata

## How to reproduce
1. Open the Posit Cloud shared workspace (link provided by facilitator)
2. Run scripts in numbered order from the analysis/ folder
3. Outputs will appear in the outputs/ folder

## Scripts
  01_clean_data.R          Load and inspect the BCG dataset
  02_fit_meta_analysis.R   Fit random-effects model and moderator analysis
  03_plot_results.R        Generate forest and funnel plots
  (Session 3 scripts in Python)

## Contact
Dr Mcebisi Ntleki — mcebisi.ntleki@bioch.ac.uk

## Licence
Code: MIT. Data: see metadat package documentation (GPL).
"

# Write the README to the project folder
writeLines(readme_content, con = file.path(project_root, "docs", "README.md"))

# Confirm it was written
cat(readLines(file.path(project_root, "docs", "README.md")), sep = "\n")


# =============================================================================
# SECTION 6: FAIR self-assessment exercise
# =============================================================================

# FAIR stands for: Findable, Accessible, Interoperable, Reusable
#
# It defines NOT a binary pass/fail, but a spectrum. The goal is to improve,
# not to achieve perfection immediately.
#
# Exercise 6.1 — Score a dataset you know (or the BCG dataset we'll use)
# -----------------------------------------------------------------------
# For each FAIR principle, give a score from 1 to 3:
#   1 = Not addressed
#   2 = Partially addressed
#   3 = Fully addressed
#
# FINDABLE
#   - Does the dataset have a persistent identifier (DOI)?
#   - Is it indexed in a searchable resource?
#   - Does it have rich metadata?
#
# ACCESSIBLE
#   - Can anyone retrieve it without special permission?
#   - If restricted, is there a clear process for access?
#   - Is the access protocol open and free?
#
# INTEROPERABLE
#   - Does it use standard file formats (CSV, not proprietary)?
#   - Does it use controlled vocabularies or ontologies?
#   - Can it be linked to other datasets?
#
# REUSABLE
#   - Does it have a clear licence?
#   - Is it well-documented (README, codebook)?
#   - Does it follow community standards for this data type?

# Let's score the dat.colditz1994 dataset as a group example:
fair_scores <- data.frame(
  principle   = c("Findable", "Accessible", "Interoperable", "Reusable"),
  score       = c(3, 3, 2, 3),   # Change these based on your discussion
  justification = c(
    "Has DOI via JAMA publication; in metadat package with metadata",
    "Freely available via CRAN package; no barriers to access",
    "Standard R data frame; variables use common statistical terms but no ontology",
    "Clear licence (GPL); documented in package help page; citable"
  )
)

print(fair_scores)

# Calculate and display total
cat("\nTotal FAIR score:", sum(fair_scores$score), "/ 12\n")
cat("Areas for improvement: ",
    fair_scores$principle[fair_scores$score < 3], "\n")

# Now score YOUR OWN dataset or a recent project in your groups.
# What would you change to improve the lowest-scoring principle?


# =============================================================================
# SECTION 7: Session info — always end scripts with this
# =============================================================================

# sessionInfo() records the exact R version and package versions used.
# This is essential for reproducibility — results can differ across versions.
# Always include it at the end of any analysis script.

cat("\n=== Session Information ===\n")
sessionInfo()

# =============================================================================
# END OF SESSION 1
# =============================================================================
# Key takeaways:
#   1. File naming and folder structure are the foundation of reproducibility
#   2. Use here() instead of setwd() or absolute paths
#   3. Write READMEs — future you will thank present you
#   4. FAIR is a spectrum; identify one thing you can improve today
#
# Next session: we load the real BCG vaccine dataset and build a full
# meta-analysis pipeline in R.
# =============================================================================

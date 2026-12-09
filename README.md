# Reproducible Data Stewardship in Life Sciences
## Workshop Scripts — Master README

---

## Overview

This repository contains all teaching scripts for the 
**Reproducible Data Stewardship in Life Sciences** workshop (Oxford, 2026). 
The workshop is delivered over three consecutive half-days and provides hands-on 
training in reproducible workflows using `R` and Python, including 
cross-language integration via `reticulate`.

All scripts are designed to run in the shared **Posit Cloud** workspace provided 
by the facilitator. No local installation is required.

---

## Sessions and scripts

| Session | Script | Language | Topic |
|---|---|---|---|
| 1 | `session1/session1_foundations.R` | `R` | FAIR principles, file organisation, README writing |
| 2 | `session2/session2_meta_analysis.R` | `R` | Meta-analysis pipeline using `dat.colditz1994` |
| 3a | `session3/session3_pubmed_nlp.py` | Python | PubMed retrieval and NLP pipeline |
| 3b | `session3/session3b_reticulate.R` | `R` | `reticulate` integration and visualisation |

Scripts within each session are numbered in execution order. 
Run them in sequence.

---

## Data sources

### Session 2 — Meta-analysis
- **Dataset:** `dat.colditz1994` from the `metadat` `R` package
- **Source:** Colditz GA et al. (1994). Efficacy of BCG vaccine in the prevention of tuberculosis. *JAMA*, 271(9), 698–702. doi:[10.1001/jama.1994.03510330076038](https://doi.org/10.1001/jama.1994.03510330076038)
- **Access:** `library(metadat); dat <- dat.colditz1994` — no download required
- **Licence:** GPL (see metadat package documentation)

### Session 3 — Text data
- **Source:** PubMed abstracts via NCBI E-utilities API (no API key required)
- **Query:** `"vaccine efficacy"[Title] AND "randomized controlled trial"[pt] AND 2018:2023[dp]`
- **Note:** Data is retrieved live during the session and a snapshot sent to outputs/pubmed_raw_[date].csv alongside outputs/provenance_[date].json.
- **Licence:** PubMed abstracts are freely available; see [NLM terms of service](https://www.nlm.nih.gov/databases/download/terms_and_conditions.html)

---

## Requirements

### R packages
```r
install.packages(c("metafor", "metadat", "ggplot2", "dplyr", "tidyr",
                   "here", "reticulate"))
```

### Python packages
```bash
pip install biopython pandas nltk
python -m nltk.downloader punkt stopwords punkt_tab
```

*All packages are pre-installed in the Posit Cloud shared workspace.*

---

## Folder structure

```bash
workshop_scripts/
├── README.md                        ← this file
├── session1/
│   └── session1_foundations.R
├── session2/
│   └── session2_meta_analysis.R
├── session3/
│   ├── session3_pubmed_nlp.py       ← run first
│   └── session3b_reticulate.R       ← run second
└── outputs/                         ← initially empty (do not edit), but after scripts run populated by the files below 
    ├── fig01_forest_plot_bcg.png
    ├── fig02_funnel_plot_bcg.png
    ├── fig03_meta_regression_latitude.png
    ├── fig04_articles_by_year.png
    ├── fig05_top_terms.png
    ├── fig06_target_hits_distribution.png
    ├── table01_study_level_results.csv
    ├── pubmed_raw_[date].csv
    ├── corpus_word_frequencies.csv
    ├── target_term_extractions.csv
    ├── article_summary_for_R.csv
    └── provenance_[date].json
```

where `workshop_scripts` is actually `<your-github-repo-name>`
---

## How to reproduce

1. Join the Posit Cloud shared workspace (link provided by Dr Mcebisi Ntleki)
2a. Open the workshop project
2b. Open `project.Rproj` in RStudio (or open the project in Posit Cloud) so `here::here()` resolves paths relative to the repository root.
3. Run `session1/session1_foundations.R` to set up foundational project structure and run the introductory exercises.
4. Run `session2/session2_meta_analysis.R` to execute the meta-analysis workflow and write outputs to `outputs/`.
5. Run `session3/session3_pubmed_nlp.py` first to run the Python PubMed NLP pipeline and generate its outputs.
6. Run `session3/session3b_reticulate.R` next to work with the R-to-Python integration and generate figures `04–06` (`source_python()` is included as a fallback route in `session3b_reticulate.R` and is not expected to be needed under normal runs).

All outputs land in `outputs/`. The provenance JSON records every pipeline decision.

---

## Licence

- Code: [MIT licence](https://opensource.org/licenses/MIT) — freely reusable and adaptable
- Data: see individual data source licences above
- Workshop materials: [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/) — reuse with attribution

---

## Citation

If you reuse these materials, please cite:

> Ntleki, M. (2026). *Reproducible Data Stewardship in Life Sciences: Hands-on Workflows in R and Python*. Workshop materials. University of Oxford. Available at: [repository URL]

---

## Contact

Dr Mcebisi Ntleki — mcebisi.ntleki@bioch.ox.ac.uk

# =============================================================================
# Reproducible Data Stewardship in Life Sciences
# Session 3: Python — Text Data, NLP, and Reproducible Pipelines
# =============================================================================
# Author:       Dr Mcebisi Ntleki
# Affiliation:  University of Oxford
# Date:         16 December 2026
# Python:       3.9+ recommended
#
# Data source:  PubMed abstracts retrieved via NCBI E-utilities API
#               Query: "vaccine efficacy"[Title] AND "randomized controlled
#               trial"[pt] AND 2018:2023[dp]
#               Retrieval date: [fill in on the day]
#
# Description:  Full NLP pipeline covering:
#               PubMed retrieval, text cleaning, tokenisation,
#               frequency analysis, keyword extraction, and structured output.
#               Results are saved as CSV for downstream use in R (Session 3b).
#
# Packages:     biopython, pandas, nltk, pathlib
# =============================================================================


# =============================================================================
# SECTION 0: Imports and setup
# =============================================================================
# WHY: All imports at the top makes dependencies visible immediately.
# Anyone reading this script can see what they need to install beforehand .

# ==========================================
# IMPORT STATEMENTS & LIBRARIES
# ==========================================

# 1. json: For reading and writing JavaScript Object Notation (JSON) files 
#    - Needed for parsing API responses, configuration files, and structured text data.
import json

# 2. csv: For reading and writing tabular data in CSV (Comma-Separated Values) format
#    - Useful for exporting your processed text datasets and summary metrics.
import csv

# 3. re: Regular Expressions (RegEx) 
#    - Essential for pattern matching, text cleaning, tokenisation, and stripping out 
#      unwanted characters (like punctuation or HTML tags) during NLP preprocessing.
import re

# 4. pathlib: Modern, object-oriented file system path handling
#    - The Python equivalent of R's 'here' package; makes file paths safe 
#      and cross-platform compatible without worrying about forward/backward slashes.
from pathlib import Path

# 5. datetime: For working with dates and timestamps
#    - Useful for tracking metadata, parsing publication dates, or timestamping output logs.
from datetime import date

# 6. collections (Counter): High-performance container datatypes
#    - Specifically for the Counter class, which makes it effortless to count word frequencies 
#      and build vocabulary dictionaries for text analysis.
from collections import Counter

# 1. Create a dedicated virtual environment
#reticulate::virtualenv_create("my-env")

# 2. Install all required packages at once
#reticulate::virtualenv_install("my-env", c("pandas", "biopython", "nltk"))

# 3. Tell reticulate to use this new environment
#reticulate::use_virtualenv("my-env", required = TRUE)

# To install pandas: in your terminal/bash tab, run: pip install pandas  
import pandas as pd


from Bio import Entrez   # biopython — for PubMed API access


# nltk for text processing
import nltk

# Download required nltk resources (only needed once per environment)
# In Posit Cloud these are pre-downloaded; uncomment if working locally.
# nltk.download("punkt")
# nltk.download("stopwords")
# nltk.download("punkt_tab")

from nltk.tokenize import word_tokenize, sent_tokenize
from nltk.corpus import stopwords
#nltk.download('punkt_tab')      # You may have to run this if you have not already done so

# =============================================================================
# CONFIGURATION — edit these values
# =============================================================================
# YOUR EMAIL: Required by NCBI. They use it to contact you if your script
# causes problems. Do not leave this as a placeholder in production code.
Entrez.email = "mcebisi.ntleki@bioch.ox.ac.uk"

# Search parameters — document these so the query is reproducible
SEARCH_QUERY = (
    '"vaccine efficacy"[Title] AND '
    '"randomized controlled trial"[pt] AND '
    '2018:2023[dp]'
)
MAX_RESULTS = 30       # to keep manageable for the workshop session
RETRIEVAL_DATE = str(date.today())   # record when we fetched this

# Output directory (relative path — portable across machines)
OUTPUT_DIR = Path("outputs")
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

print(f"Configuration loaded.")
print(f"Query: {SEARCH_QUERY}")
print(f"Max results: {MAX_RESULTS}")
print(f"Retrieval date: {RETRIEVAL_DATE}")


# =============================================================================
# SECTION 1: Fetch abstracts from PubMed
# =============================================================================
# WHY document the query and retrieval date?
# PubMed is updated daily. The same query run on different dates returns
# different results. Recording the date makes your retrieval reproducible
# in the sense that you can report exactly what was retrieved and when.

def search_pubmed(query, max_results):
    """
    Search PubMed and return a list of PMIDs matching the query.

    Parameters
    ----------
    query : str
        PubMed search string using standard E-utilities syntax.
    max_results : int
        Maximum number of records to retrieve.

    Returns
    -------
    list of str
        PubMed IDs (PMIDs) of matching records.
    """
    handle = Entrez.esearch(
        db     = "pubmed",
        term   = query,
        retmax = max_results
    )
    record = Entrez.read(handle)
    handle.close()

    pmids = record["IdList"]
    
    print(f"Found {record['Count']} total matches; retrieving {len(pmids)}.")
    
    return pmids


def fetch_abstracts(pmids):
    """
    Fetch full abstract records for a list of PMIDs.

    Parameters
    ----------
    pmids : list of str
        PubMed IDs to retrieve.

    Returns
    -------
    list of dict
        Each dict contains: pmid, title, abstract, authors, journal, year.
    """
    handle = Entrez.efetch(
        db      = "pubmed",
        id      = ",".join(pmids),
        rettype = "xml",
        retmode = "xml"
    )
    records = Entrez.read(handle)
    handle.close()

    articles = []
    for record in records["PubmedArticle"]:
        try:
            article  = record["MedlineCitation"]["Article"]
            pmid     = str(record["MedlineCitation"]["PMID"])
            title    = str(article.get("ArticleTitle", ""))
            journal  = str(article["Journal"]["Title"])

            # Abstract may be structured (multiple sections) or plain text
            abstract_data = article.get("Abstract", {}).get("AbstractText", [])
            if isinstance(abstract_data, list):
                abstract = " ".join(str(a) for a in abstract_data)
            else:
                abstract = str(abstract_data)

            # Authors
            author_list = article.get("AuthorList", [])
            authors = "; ".join(
                f"{a.get('LastName', '')} {a.get('Initials', '')}".strip()
                for a in author_list
                if "LastName" in a
            )

            # Publication year
            pub_date = article["Journal"]["JournalIssue"]["PubDate"]
            raw_year = pub_date.get("Year") or pub_date.get("MedlineDate") or ""
            match = re.search(r"\b\d{4}\b", str(raw_year))
            year = match.group(0) if match else "Unknown"

            articles.append({
                "pmid":     pmid,
                "title":    title,
                "authors":  authors,
                "journal":  journal,
                "year":     year,
                "abstract": abstract
            })

        except (KeyError, IndexError) as e:
            # Skip malformed records but note them — never silently swallow errors
            print(f"Warning: could not parse record. Error: {e}")
            continue

    return articles


# Run the retrieval
print("\n=== Fetching from PubMed ===")
pmids    = search_pubmed(SEARCH_QUERY, MAX_RESULTS)
articles = fetch_abstracts(pmids)
print(f"Successfully parsed {len(articles)} articles.")

# Preview the first result
if articles:
    print(f"\nFirst result:")
    print(f"  PMID:    {articles[0]['pmid']}")
    print(f"  Title:   {articles[0]['title'][:80]}...")
    print(f"  Authors: {articles[0]['authors'][:60]}...")
    print(f"  Year:    {articles[0]['year']}")
    print(f"  Abstract length: {len(articles[0]['abstract'])} characters")


# =============================================================================
# SECTION 2: Save raw data — preserve the original
# =============================================================================
# RULE: Always save the raw retrieved data before any processing.
# This means you can always rerun the processing without re-fetching,
# and you have a record of exactly what was retrieved.

raw_output_path = OUTPUT_DIR / f"pubmed_raw_{RETRIEVAL_DATE}.csv"

with open(raw_output_path, "w", newline="", encoding="utf-8") as f:
    fieldnames = ["pmid", "title", "authors", "journal", "year", "abstract",
                  "query", "retrieval_date"]
    writer = csv.DictWriter(f, fieldnames=fieldnames)
    writer.writeheader()
    for article in articles:
        writer.writerow({
            **article,
            "query":          SEARCH_QUERY,
            "retrieval_date": RETRIEVAL_DATE
        })

print(f"\nRaw data saved to: {raw_output_path}")
print("This file records the query and retrieval date alongside the data.")


# =============================================================================
# SECTION 3: Text cleaning
# =============================================================================
# Before any analysis, text needs to be cleaned. We document every step
# so that cleaning decisions are explicit and reproducible.


STOP_WORDS = set(stopwords.words("english"))

# Add domain-specific stopwords that don't carry analytic signal
DOMAIN_STOPWORDS = {
    "study", "studies", "trial", "trials", "patients", "results",
    "methods", "conclusion", "conclusions", "background", "objective",
    "objectives", "design", "setting", "intervention", "outcome",
    "outcomes", "also", "used", "using", "however", "among", "within",
    "two", "three", "one", "may", "95", "ci", "p", "vs", "et", "al"
}
STOP_WORDS.update(DOMAIN_STOPWORDS)


def clean_text(text):
    """
    Clean a text string for NLP processing.

    Steps (each is a reproducible, documented decision):
    1. Lowercase — removes case variation
    2. Remove numbers and numeric patterns — not analytically meaningful here
    3. Remove punctuation and special characters
    4. Strip extra whitespace

    Parameters
    ----------
    text : str
        Raw text to clean.

    Returns
    -------
    str
        Cleaned text.
    """
    text = text.lower()
    # remove standalone numbers
    text = re.sub(r"(?<![\w.-])[+-]?(?:\d+\.?\d*|\.\d+)(?![\w.-])", "", text)   
    text = re.sub(r"[^\w\s]", " ", text)          # remove punctuation
    text = re.sub(r"\s+", " ", text).strip()      # collapse whitespace
    
    return text


def tokenize_and_filter(text):
    """
    Tokenise text and remove stopwords.

    Parameters
    ----------
    text : str
        Cleaned text string.

    Returns
    -------
    list of str
        List of meaningful tokens.
    """
    tokens = word_tokenize(text)
    tokens = [t for t in tokens if t not in STOP_WORDS]  # remove stopwords
    tokens = [t for t in tokens if len(t) > 2]          # skip very short tokens
    tokens = [t for t in tokens if any(c.isalpha() for c in t)]        # letters only
    
    return tokens


# Apply cleaning to all abstracts
print("\n=== Cleaning and tokenising ===")
for article in articles:
    article["abstract_clean"]  = clean_text(article["abstract"])
    article["tokens"]          = tokenize_and_filter(article["abstract_clean"])
    article["token_count"]     = len(article["tokens"])
    article["sentence_count"]  = len(sent_tokenize(article["abstract"]))

print(f"Cleaned {len(articles)} abstracts.")
print(f"Example tokens from first abstract: {articles[0]['tokens'][:15]}")


# =============================================================================
# SECTION 4: Corpus-level word frequency analysis
# =============================================================================
# Pool all tokens across all abstracts and count frequencies.
# This gives an overview of the dominant terminology in this literature.

all_tokens = []
for article in articles:
    all_tokens.extend(article["tokens"])

word_freq = Counter(all_tokens)
top_30 = word_freq.most_common(30)

print("\n=== Top 30 terms across all abstracts ===")
for term, count in top_30:
    bar = "█" * (count // 2)
    print(f"  {term:<20} {count:>4}  {bar}")

# Save frequency table
freq_df = pd.DataFrame(top_30, columns=["term", "count"])
freq_df["rank"] = range(1, len(freq_df) + 1)
freq_path = OUTPUT_DIR / "corpus_word_frequencies.csv"
freq_df.to_csv(freq_path, index=False)
print(f"\nFrequency table saved to: {freq_path}")


# =============================================================================
# SECTION 5: Keyword extraction — target term search
# =============================================================================
# Extract sentences containing terms of interest.
# This simulates a common task in systematic review automation:
# identifying relevant passages for screening.

TARGET_TERMS = [
    "adverse event",
    "adverse events",
    "efficacy",
    "safety",
    "immunogenicity",
    "seroconversion"
]

def extract_sentences_with_terms(abstract, terms):
    """
    Extract sentences from an abstract that contain any of the target terms.

    Parameters
    ----------
    abstract : str
        Raw abstract text.
    terms : list of str
        Terms to search for (case-insensitive).

    Returns
    -------
    list of dict
        Each dict contains the matched sentence and which term triggered it.
    """
    sentences = sent_tokenize(abstract)
    matches = []
    for sentence in sentences:
        sentence_lower = sentence.lower()
        for term in terms:
            if term in sentence_lower:
                matches.append({
                    "sentence": sentence.strip(),
                    "matched_term": term
                })
                break   # avoid duplicate matches per sentence
    return matches


# Apply to all articles
print("\n=== Extracting target-term sentences ===")
extraction_rows = []
for article in articles:
    matches = extract_sentences_with_terms(article["abstract"], TARGET_TERMS)
    for match in matches:
        extraction_rows.append({
            "pmid":         article["pmid"],
            "title":        article["title"],
            "year":         article["year"],
            "matched_term": match["matched_term"],
            "sentence":     match["sentence"]
        })

print(f"Found {len(extraction_rows)} target-term sentences across {len(articles)} abstracts.")

# Save extractions
extract_df = pd.DataFrame(extraction_rows)
extract_path = OUTPUT_DIR / "target_term_extractions.csv"
extract_df.to_csv(extract_path, index=False, encoding="utf-8")
print(f"Saved to: {extract_path}")

# Quick summary: which terms appear most often?
if not extract_df.empty:
    print("\nTarget term frequency:")
    print(extract_df["matched_term"].value_counts().to_string())


# =============================================================================
# SECTION 6: Article-level summary — structured output for R
# =============================================================================
# Create a tidy per-article summary CSV that will be passed to R
# in Section 3b via reticulate.
#
# KEY PRINCIPLE: the output of a Python script should be a clean, documented
# CSV — not a Python-specific object. This ensures interoperability.

summary_rows = []
for article in articles:
    # Top 5 terms for this article
    top5 = [t for t, _ in Counter(article["tokens"]).most_common(5)]
    
    # Count target term hits
    abstract_lower = (article.get("abstract") or "").lower()
    term_hits = sum(
      1 for t in TARGET_TERMS
      if t.lower() in abstract_lower  # Defensive programming just in case
      )
    summary_rows.append({
        "pmid":           article["pmid"],
        "title":          article["title"][:120],
        "authors":        article["authors"][:80],
        "journal":        article["journal"][:80],
        "year":           article["year"],
        "token_count":    article["token_count"],
        "sentence_count": article["sentence_count"],
        "top5_terms":     "|".join(top5),   # pipe-delimited for CSV compatibility
        "target_hits":    term_hits,
        "query":          SEARCH_QUERY,
        "retrieval_date": RETRIEVAL_DATE
    })

summary_df = pd.DataFrame(summary_rows)
summary_path = OUTPUT_DIR / "article_summary_for_R.csv"
summary_df.to_csv(summary_path, index=False, encoding="utf-8")

print(f"\n=== Article-level summary saved ===")
print(f"Path: {summary_path}")
print(f"Rows: {len(summary_df)}")
print(f"\nPreview:")
print(summary_df[["pmid", "year", "token_count", "target_hits", "top5_terms"]].head(n=30))


# =============================================================================
# SECTION 7: Provenance record
# =============================================================================
# WHY: A provenance record documents exactly how the data was produced.
# This is the computational equivalent of a lab notebook entry.
# Without it, the CSV file in outputs/ is uninterpretable in 6 months.

provenance = {
    "script":          "session3_pubmed_nlp.py",
    "author":          Entrez.email,
    "retrieval_date":  RETRIEVAL_DATE,
    "query":           SEARCH_QUERY,
    "max_results":     MAX_RESULTS,
    "articles_parsed": len(articles),
    "target_terms":    TARGET_TERMS,
    "domain_stopwords_added": list(DOMAIN_STOPWORDS),
    "outputs": {
        "raw_data":     str(raw_output_path),
        "frequencies":  str(freq_path),
        "extractions":  str(extract_path),
        "summary_for_r": str(summary_path)
    }
}

provenance_path = OUTPUT_DIR / f"provenance_{RETRIEVAL_DATE}.json"
with open(provenance_path, "w", encoding="utf-8") as f:
    json.dump(provenance, f, indent=2)

print(f"\nProvenance record saved to: {provenance_path}")
print("This file records every decision made in this pipeline.")


# =============================================================================
# EXTENSION TASKS
# =============================================================================
# For homework, try one of the following:
#
# 1. CHANGE THE QUERY
#    Modify SEARCH_QUERY to retrieve abstracts on a different topic.
#    What changes in the top 30 terms? Rerun from Section 1.
#
# 2. spaCy NAMED ENTITY RECOGNITION
#    import spacy
#    nlp = spacy.load("en_core_sci_sm")   # biomedical NLP model
#    doc = nlp(articles[0]["abstract"])
#    for ent in doc.ents:
#        print(ent.text, ent.label_)
#    (Requires: pip install scispacy en_core_sci_sm)
#
# 3. TF-IDF
#    from sklearn.feature_extraction.text import TfidfVectorizer
#    texts = [a["abstract_clean"] for a in articles]
#    vec = TfidfVectorizer(max_features=50, stop_words="english")
#    tfidf = vec.fit_transform(texts)
#    Compare TF-IDF top terms to raw frequency top terms — what changes?


# =============================================================================
# END OF SESSION 3a (Python)
# =============================================================================
# Key takeaways:
#   1. Document your API query, date, and parameters — retrievals are not static
#   2. Save raw data before processing — never overwrite the original
#   3. Every cleaning step should be explicit and clearly commented
#   4. Output tidy CSVs — not Python objects — for interoperability
#   5. Write a provenance record alongside your outputs
#
# Next: session3b_reticulate.R — load this CSV into R and visualise.
# =============================================================================

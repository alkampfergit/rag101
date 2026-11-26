# Dataset candidates for long-document question answering

**Research date:** 2026-11-26  
**Status:** LooGLE (both question sets), QASPER and LiteraryQA selected and downloaded; measurements in section 2.2.

## 1. Objective

Identify publicly accessible datasets containing long documents (ideally entire books), annotated questions and reference answers, to evaluate a document ingestion, retrieval and question-answering system. Prefer datasets with supporting evidence so retrieval can be evaluated separately from answer generation.

Selection criteria:

- Availability of complete original source documents, not just summaries or selected passages.
- Independently annotated questions and reference answers; distinguish human annotations from synthetic ones.
- Supporting evidence (paragraphs, sentences, pages, document IDs or offsets).
- Questions involving multiple paragraphs, chapters or documents, as well as simple factual retrieval.
- Unanswerable questions, where available.
- Document length, diversity, language and corpus size.
- Downloadability, licensing, reproducibility and ease of automated evaluation.
- Ability to keep benchmark questions and answers out of the indexed corpus.

This document began as preliminary research from published descriptions. The four selected datasets have since been downloaded and measured (section 2.2); the other candidates are still described from their publications only. Dataset-specific schema examples below are illustrative, not guaranteed representations of upstream field names or nesting. Confirm the release, schema and license before implementing adapters.

## 2. Selection

| Role | Choice | State |
|---|---|---|
| Long documents, hard questions | **LooGLE**, long-dependency questions (`longdep_qa`) | **Selected.** |
| Keyword search and highlighting | **LooGLE**, short-dependency questions (`shortdep_qa`) | **Selected**, by the measurements in 2.2. |
| Retrieval scored against evidence | **QASPER** | **Selected.** |
| Whole books | **LiteraryQA** | **Selected.** |
| Reserve | GutenQA | Not selected. |

`scripts/download-corpus all` downloads everything above into `corpus/`, one folder per dataset, every file checked against its SHA-256:

| Folder | Content | Size |
|---|---|---:|
| `corpus/loogle/` | `longdep_qa.jsonl`, `shortdep_qa.jsonl` | 334 MB |
| `corpus/qasper/` | `train`, `validation`, `test`, one Parquet file each | 26 MB |
| `corpus/literaryqa/` | questions (`train`, `validation`, `test` `.jsonl`), the list of book addresses (`literaryqa_urls.tsv`) | 6 MB |
| `corpus/literaryqa/books/` | the 650 books, one plain-text UTF-8 file each, named by Gutenberg number | 309 MB |

How the LiteraryQA books are obtained: LiteraryQA's own Python script downloads them from gutenberg.org, which restricts automated downloads; the Internet Archive copies listed in `literaryqa_urls.tsv` are fixed in time but slow (6 to 8 seconds a book, and connections refused when fetching several at once). Our scripts take the plain-text files from a Project Gutenberg mirror (mirrorservice.org), which downloads all 650 books in about two minutes. `scripts/literaryqa-books.sha256` records each book's checksum, Gutenberg number and file name on the mirror (432 `N-0.txt`, 216 `N.txt`, 2 `N-8.txt`). Six files are in Latin-1 and are converted to UTF-8. The mirror holds Gutenberg's current version, not the 2024 copy LiteraryQA used, and Gutenberg sometimes corrects a book: a book that no longer matches its checksum is kept, with a warning.

Still open on the downloads:

- **LiteraryQA books keep Project Gutenberg's header and licence** around the text (about 19,000 characters a book). 645 books mark the start and end of the text with `*** START OF` and `*** END OF` lines; 5 older files do not. LiteraryQA's script also cleans the text (poems, dialogue); ours does not.
- **QASPER format.** The scripts fetch Hugging Face's Parquet conversion. Reading Parquet from .NET needs a library; the original release is two JSON archives (11 MB and 4 MB), easier to read but not yet checksummed.

Why LooGLE's short-dependency questions were chosen for keyword search and highlighting (figures from 2.2):

- The question's words are in its evidence: half or more of the content words in 89% of questions, against 52% for QASPER and 33% for the long-dependency questions.
- The question finds its document. Ranking the 185 LooGLE documents by the rare question words they contain put the right document first for 71% of a sample of short-dependency questions. The same test over QASPER's 1,585 papers put the right paper first for 11%, because QASPER questions rarely name their paper ("What are the results?").
- 81% of evidence strings are an exact copy of document text, so a Fragment can be checked against the evidence.
- 28 of 30 questions reviewed by hand had a correct reference answer.
- Same format and fields as the long-dependency file. 60 documents have both kinds of question: the short-dependency questions can be used first and the long-dependency questions on the same documents later.

Known weaknesses of the short-dependency questions:

- They were generated by a language model. Of 32 inspected (the 30 above and 2 earlier), 3 have a wrong or malformed answer, for example "Did José Luis Picardo receive any awards or recognition for his work?" answered "No.", while its own evidence says he was elected to the Real Academia de Bellas Artes de San Fernando. Questions used in a demo must be picked and checked by hand.
- Many questions do not name their subject ("How was the victim killed?"); only 38% share a word with the document title. Keyword search still finds the right document for most, through other rare words.
- All 105 documents are Wikipedia articles; the screenplays have only long-dependency questions.
- 199 MB, because every line repeats the full document.

How the other datasets compare for this role:

- **QASPER** (section 4.2): questions written by people, evidence copied verbatim from the paper (84% of evidence strings are whole paragraphs), and unanswerable questions. Its limit, confirmed in 2.2, is that questions rarely identify their paper, so they suit known-document search better than search across all papers. It keeps the role of scoring retrieval against evidence.
- **LiteraryQA** (section 4.3): no evidence passages, so retrieval cannot be scored, and questions were written from summaries. Its dataset card also states two different licences (CC BY-SA 4.0 in the tag, CC BY-NC-SA 4.0 in the text). It keeps the role of whole books and answer quality.
- **GutenQA** (section 4.9): whole public-domain books and generated questions that point at one passage, but its text arrives already cut into chunks.
- **QuALITY**: questions were designed so that simple search is not enough.

### 2.1 What this selection rests on

Until 2026-11-26 the selection rested on Hugging Face metadata and four LooGLE rows and one QASPER paper. All files have since been downloaded and the measurements below were run over all rows, except where a sample is stated. The scripts used for the measurements are not kept in the repository; each figure states what was counted.

How the earlier single-row observations held up:

| Observation from one document or paper | Over all rows |
|---|---|
| LooGLE's two files share documents | Partly: 60 documents are in both files; 80 only in the long-dependency file, 45 only in the short-dependency file. |
| LooGLE `doc_id` differs between files for the same document | Confirmed for all 60 shared documents. `title` and the hash of `context` both identify a document; no title has two different texts. |
| LooGLE evidence is not always verbatim | Confirmed, and much worse for long-dependency questions: 28% of their evidence strings are exact copies, 43% after normalising whitespace and case. Short-dependency: 81% and 83%. |
| LooGLE short-dependency answers can be wrong | 2 of 30 in a random sample; less often than the first 2 suggested. |
| LooGLE short-dependency questions name their subject | Only 38% share a word with the title. See 2 for why they work anyway. |
| Some LooGLE long-dependency questions are multiple choice | 116 of 1,101 (11%) have numbered options; 106 of those ask to put events in order, with answers such as "3,5,1,4,2". |
| QASPER evidence is verbatim; question words appear in it | Verbatim confirmed: 84% whole paragraphs, 4% after normalising, 9% are figures or tables ("FLOAT SELECTED"), 3% not found. Question words: half or more in 52% of questions. |
| QASPER questions do not name their paper | Confirmed: 30% share a word with the title, and keyword ranking finds the right paper first for 11%. |

Not checked yet:

- whether GutenQA's chunks cover whole books
- how often keyword search with highlighting, as built in the application, returns a Fragment containing the evidence

### 2.2 Measurements

Counts over all rows unless a sample is stated. Lengths are in characters. "Content words" are words of three letters or more, without common English words. "Keyword ranking" scores each document by the sum of the inverse document frequency of the question's content words it contains: a rough stand-in for BM25, used only to see whether a question points at its document.

**LooGLE documents**

| | Long-dependency | Short-dependency | Both files |
|---|---:|---:|---:|
| Questions | 1,101 | 1,951 | |
| Distinct documents | 140 | 105 | 185 (60 shared) |
| Questions per document, median | 8 | 17 | |
| Document length, median | 119,319 | 84,577 | 109,525 |
| Document length, range | 59,718 – 277,117 | 57,904 – 249,446 | |

Kinds of document: 105 Wikipedia articles (titles such as "2023 Turkey–Syria earthquake", "Urban planning of Barcelona") and 80 screenplays of 2022 films (titles such as "Amsterdam-2022-screenplay"). No arXiv paper was found, although the paper describing LooGLE mentions them. Screenplays are longer (median 135,038) and appear only in the long-dependency file.

**Evidence found in the document**

| | LooGLE long | LooGLE short | QASPER |
|---|---:|---:|---:|
| Evidence strings | 3,429 | 1,951 | 12,761 |
| Exact copy of document text | 28% | 81% | 84% (whole paragraph) |
| Found after normalising whitespace and case | 43% | 83% | 88% |
| Every sentence of the string found | 47% | 83% | |
| 90% or more of its words are in the document | 95% | 99% | |

Long-dependency evidence is mostly paraphrased ("one of brothers died" where the document has "one of whom died"), so it can score retrieval only with fuzzy matching. Short-dependency and QASPER evidence can be matched as text.

**Question words and finding the document**

| | LooGLE long | LooGLE short | QASPER |
|---|---:|---:|---:|
| Questions with half or more of their content words in the evidence | 33% | 89% | 52% |
| Questions sharing a word with the document title | 23% | 38% | 30% |
| Keyword ranking: right document first | 53% | 71% | 11% |
| Keyword ranking: right document in the top 5 (QASPER: top 10) | 67% | 89% | 25% |
| Documents searched | 185 | 185 | 1,585 |
| Questions sampled | 300 | 300 | 505 |

**Other LooGLE findings**

- 116 long-dependency questions have numbered options; 106 are "reorder the timeline" questions whose answer is a sequence of numbers. Answer scoring must handle them, or they are left out.
- Hand review of 30 random short-dependency questions: 28 correct; 1 wrong (the share of land that was "sagebrush and farmland" answered "11", where the evidence gives 88% and 11%); 1 malformed (asks for the subject of an investigation and answers with the question's own words).

**QASPER**

- 1,585 papers (888 train, 281 validation, 416 test); median length 23,269, range 1,069 – 169,186; median 44 paragraphs. One paper has no paragraphs.
- 5,049 questions; for 410 (8%) every annotator marked the question unanswerable.
- Annotations by kind: 4,142 extractive, 1,931 free-form, 1,110 yes/no, 810 unanswerable.

**LiteraryQA** (all 650 books)

- 650 books, 19,061 questions (465 / 13,859 train, 47 / 1,417 validation, 138 / 3,785 test); median 29 questions per book; two reference answers per question, except 244 test questions with one. Reference answers are short (median 3 words).
- Book length without the Gutenberg header and licence: median 371,232, range 430 – 1,964,769 ("Anna Karenina"); 306 million characters in all. 425 books are longer than the longest LooGLE document; 70 are longer than 1,000,000. The shortest are genuine short texts (Beatrix Potter tales, "The Cask of Amontillado", Lincoln's first inaugural address), except "Night of the Living Dead": Gutenberg holds the film, and the text file is only the catalogue header (430 characters of text), so its 30 questions cannot be answered.
- Mostly novels from the 19th and early 20th century (median publication year 1898); the most common genre tags are romance, historical fiction, fantasy, comedy and science fiction.
- 51% of questions have every content word somewhere in the book, which says little in a text this long. Only 23% share a word with the title. 35% of reference answers appear verbatim in the book.
- Keyword ranking over the 650 books put the right book first for 26% of a sample of 300 questions, in the top 5 for 50%. Questions name characters ("Why does Ben beat Harry?") rather than the book, and character names repeat across books.

What the results decide:

- **One set of LooGLE documents for both question sets**, recognised by title (or hash of `context`), never by `doc_id`.
- **Short-dependency questions for keyword search and highlighting**, with demo questions picked by hand.
- **Retrieval scored by text match** for short-dependency and QASPER evidence; long-dependency evidence needs fuzzy matching.
- **Reorder questions** need their own scoring or are left out.
- **Whole-document records**: LooGLE documents are at most 277,117 characters, but LiteraryQA books reach almost 2 million. Check that one record per whole document works at that size in MongoDB (16 MB limit per record, so it fits) and Elasticsearch (highlighting is limited to the first 1,000,000 characters of a field by default, `index.highlight.max_analyzed_offset`).

## 3. Candidate overview

Ratings are preliminary judgments of suitability for the proposed system, not published benchmark scores or final selection decisions.

| Dataset | Scope | QA volume | Evidence | Preliminary suitability |
|---|---|---:|---|---:|
| **LooGLE** — **selected** | Heterogeneous long documents; typically 24K+ tokens | 1,101 long-dependency and 1,951 short-dependency QA examples | Supporting sentences, close to the text but not always verbatim (see 4.1) | 10/10 |
| QASPER | 1,585 scientific papers | 5,049 questions | Paragraph-level evidence | 10/10 |
| LiteraryQA | Full books; 138 books in test set | 3,785 test questions | No explicit evidence spans | 9/10 |
| NovelHopQA | 83 novels, 64K–128K token contexts in the paper | 4,000 reported examples | Evidence/context reconstruction needs verification | 9/10 (conditional) |
| XL-DocBench | 292 professional documents | 1,345 questions | Pages and supporting evidence | 9/10 |
| DocBench | 229 real PDFs | 1,102 questions | Varies by question | 9/10 |
| NarrativeQA | 1,567 books and movie scripts | ~47,000 QA examples | No explicit evidence spans | 8/10 |
| NovelQA | 89 novels | 2,305 questions | Release and access restrictions need checking | 9/10 (conditional) |
| FinanceBench | Financial reports | 150 publicly released QA examples | Yes | 9/10 |
| QuALITY | 381 long articles and stories (reported corpus count) | 6,737 questions | Limited; inspect annotations | 8/10 |
| INDAQA | 362 Italian literary documents | Verify split counts | Inspect release | 8/10 |
| EnterpriseRAG-Bench | ~512,000 documents | 500 questions | Document identifiers | 9/10 (scale testing) |
| GutenQA — runner-up for keyword search | 100 Project Gutenberg books | 3,000 generated questions | A quoted substring of the supporting passage | 8/10 (conditional) |

## 4. Detailed candidates

### 4.1 LooGLE — long-document and long-dependency QA

A heterogeneous long-context benchmark containing documents published after 2022, with questions explicitly designed to require dependencies across the document. The benchmark includes short-dependency QA, long-dependency QA, summarization and other tasks. The long-dependency subset is particularly relevant for comprehension, chronological reasoning, calculations and multi-hop retrieval.

Reported document lengths are typically above 24K tokens, with more than 1,100 human-crafted long-dependency QA examples. Supporting evidence is described by the benchmark; inspect the released data to confirm its exact representation, coverage and whether the supporting sentences can be mapped back to the document.

Conceptual import representation (not the raw upstream schema):

```json
{
  "id": "question-id",
  "doc_id": "document-id",
  "title": "Document title",
  "context": "Complete document text",
  "question": "Question about the document",
  "answer": "Ground truth answer",
  "evidence": ["First supporting sentence", "Second supporting sentence"],
  "task": "longdep_qa"
}
```

Candidate loading approach (verify supported configuration and split with the installed `datasets` version):

```python
from datasets import load_dataset

data = load_dataset("bigai-nlco/LooGLE", "longdep_qa", split="test")
```

The upstream data may group multiple QA pairs in a single document record; the adapter should flatten questions while deduplicating documents. Check whether fields are serialized JSON strings and whether the direct JSONL path still exists.

Sources:

- [Hugging Face dataset and schema](https://huggingface.co/datasets/bigai-nlco/LooGLE)
- [Repository](https://github.com/bigai-nlco/LooGLE/)
- [Paper, ACL 2024](https://aclanthology.org/2024.acl-long.859/)
- [Candidate direct JSONL path](https://huggingface.co/datasets/bigai-nlco/LooGLE/resolve/main/data/longdep_qa.jsonl) — verify availability; use the repository file listing if unavailable.

**Why choose it:** promising first benchmark for heterogeneous long documents and complex questions, particularly if evidence is usable in the public release.

**Checked on 2026-11-26** against the dataset card, the file listing and two rows of each question file (four rows in all, so the last three points are observations, not statistics):

- Revision `4b50b4cb9333b48b3f7ddfd307c1d13369be5d1e`, licence CC BY-SA 4.0, English, not gated.
- Files are JSON Lines under `data/`: `longdep_qa.jsonl` (1,101 rows, 135 MB), `shortdep_qa.jsonl` (1,951 rows, 199 MB), `shortdep_cloze.jsonl` (2,880 rows, 394 MB), `summarization.jsonl` (516 rows, 49 MB). The direct path listed above exists.
- Fields are `id`, `doc_id`, `task`, `context`, `question`, `answer`, `evidence`, `title`. There is no `type` field, although the card describes one.
- Every row holds the full document in `context`, so a document is repeated once per question. Ingestion must store it once.
- `evidence` is a list of strings in the long-dependency file and a single string in the short-dependency file.
- `doc_id` is not stable across files: the same document ("José Luis Picardo", 68,760 characters) has a different `doc_id` in each file. Use `title` or a hash of `context` to recognise the same document.
- Evidence is close to the document text but not always a verbatim copy: of five evidence strings, two matched exactly after normalising whitespace; the others joined non-adjacent sentences or differed by a few characters. Scoring retrieval needs matching by sentence with some tolerance, not exact substring search.
- Some long-dependency questions carry numbered answer options inside the question text, with the option number as the answer.

### 4.2 QASPER — scientific papers with evidence annotations

QASPER contains 5,049 questions across 1,585 NLP research papers. Question writers initially saw only the title and abstract; other annotators answered using the full paper and identified supporting evidence.

It supports extractive answers, free-form answers, yes/no questions and unanswerable questions. Multiple annotations can exist for one question.

Conceptual hierarchy:

```text
Paper
 ├── Title and abstract
 ├── Sections
 │    └── Paragraphs
 └── Questions
      └── Answers
           ├── Extractive spans
           ├── Free-form answer
           ├── Yes/no answer
           ├── Unanswerable flag
           ├── Evidence
           └── Highlighted evidence (where available)
```

Candidate loading approach:

```python
from datasets import load_dataset

data = load_dataset("allenai/qasper", split="test")
```

If the dataset loader is incompatible with the installed library, obtain the original JSON archive from the official repository. Preserve section and paragraph boundaries and all answer annotations.

Sources:

- [Hugging Face dataset](https://huggingface.co/datasets/allenai/qasper)
- [Official baseline and dataset instructions](https://github.com/allenai/qasper-led-baseline)
- [Paper](https://aclanthology.org/2021.naacl-main.365/)

**Why choose it:** strong candidate for testing chunking, retrieval, hybrid search, reranking, abstention and generation independently. Limitation: narrow scientific domain, and papers are generally shorter than entire books.

**Checked on 2026-11-26** against the Hugging Face metadata and one paper of the validation split (so the last three points are observations on one paper):

- Revision `fdc9d8214fbab5dd782958601db4d678e6934a54`, licence CC BY 4.0.
- 888 training, 281 validation and 416 test papers; 26 MB as Parquet in total. The repository itself holds a loading script, not data files.
- The paper had 46 paragraphs and about 26,000 characters, far shorter than a LooGLE document (about 69,000 characters in the one inspected).
- All evidence paragraphs were verbatim paragraphs of the paper. Text keeps citation markers such as `BIBREF19`, and some extractive answers are only those markers.
- Questions refer to the paper without naming it ("which datasets did they experiment with?"), so they are ambiguous when searched across all papers.

### 4.3 LiteraryQA — entire books

Published at EMNLP 2025, LiteraryQA revisits NarrativeQA, cleaning documents, removing problematic questions and correcting answers. The reported test set contains 138 books and 3,785 questions. Books are obtained from Project Gutenberg using the project's cleaning procedure. Multiple reference answers may be available.

Conceptual normalized representation:

```json
{
  "document_id": "...",
  "gutenberg_id": "...",
  "title": "Book title",
  "text": "Complete book text",
  "qas": [{"question": "...", "answers": ["...", "..."]}]
}
```

Candidate download procedure from the project documentation (check current CLI options and dependencies):

```bash
git clone https://github.com/sapienzanlp/LiteraryQA.git
cd LiteraryQA
uv run scripts/download_and_clean_books.py
```

Sources:

- [Repository and download instructions](https://github.com/sapienzanlp/LiteraryQA)
- [Hugging Face dataset](https://huggingface.co/datasets/sapienzanlp/LiteraryQA)
- [Paper, EMNLP 2025](https://aclanthology.org/2025.emnlp-main.1729/)

**Why choose it:** realistic whole-book ingestion and narrative QA. The paper reports that simple word-overlap metrics are poor substitutes for human evaluation of narrative answers. The absence of explicit supporting evidence makes independent retrieval evaluation difficult. The annotations have a noncommercial license according to the preliminary research; verify its exact terms and the copyright status of each original book in the applicable jurisdiction. Public availability is not necessarily permission for every use.

### 4.4 NovelHopQA — multi-hop reasoning across novels

The EMNLP 2025 benchmark reports 4,000 questions derived from 83 novels, with contexts ranging from 64K to 128K tokens and reasoning requirements of up to four hops.

Reported average accuracy across six evaluated models:

| Reasoning hops | 64K context | 96K context | 128K context |
|---:|---:|---:|---:|
| 1 | 86.73% | 83.71% | 81.99% |
| 2 | 80.48% | 77.18% | 74.14% |
| 3 | 78.13% | 75.66% | 72.66% |
| 4 | 74.69% | 72.87% | 69.65% |

These are published comparison figures recorded in the preliminary research, not measurements of our system. Check the paper's precise evaluation settings before comparing results.

Sources:

- [Project website](https://novelhopqa.github.io/)
- [Hugging Face data](https://huggingface.co/datasets/abhaygupta1266/novelhopqa)
- [Paper, EMNLP 2025](https://aclanthology.org/2025.emnlp-main.1328/)

**Open issue:** the initially inspected Hugging Face listing showed roughly 7.3 MB compressed and 4,345 rows, rather than the paper's 4,000 long-context examples. This suggests that full contexts might need to be reconstructed, but that has not been established. Inspect the actual records, book identifiers, source availability and reconstruction instructions before adoption.

**Why choose it:** controlled comparison of context length and reasoning difficulty, if full source documents can be reproduced.

### 4.5 XL-DocBench — long professional documents

Microsoft's benchmark covers six professional domains, with long individual documents and document series. The public release was reported to contain:

| Property | Value |
|---|---:|
| Documents | 292 |
| Expert-verified questions | 1,345 |
| Cross-document questions | 154 |
| Unanswerable questions | 188 |
| Largest document-series context | 2,935 pages |

Approximately 76% of questions with parseable page annotations reportedly require evidence from multiple pages. The release provides source URLs, annotated evidence, reference answers, evaluation code and baselines.

Source: [Dataset and documentation](https://huggingface.co/datasets/microsoft/XL-DocBench).

**Why choose it:** realistic professional documents, multi-page evidence, cross-document reasoning and abstention. Filter visual-only questions for a text-only system, or categorize them as a separate multimodal ingestion test. Confirm that the referenced original documents remain downloadable and licensed for the intended use.

### 4.6 DocBench — raw PDF ingestion

Contains 229 real-world PDFs across five domains and 1,102 questions, including a mixture of human and synthetically generated annotations. Unlike datasets shipping only extracted text, the raw PDFs enable evaluation of the entire ingestion pipeline.

Sources:

- [Repository and documentation](https://github.com/Anni-Zou/DocBench)
- [Original documents and annotations](https://drive.google.com/drive/folders/1yxhF1lFF2gKeTNc8Wh0EyBdMT3M4pDYr?usp=sharing)

**Why choose it:** measure PDF parsing, tables and layout extraction, indexing, retrieval, and QA together. Separate textual and visual questions and verify download permissions.

### 4.7 INDAQA — Italian literature

The preliminary research identified a collection of 362 Italian literary documents from Wikisource, with texts, metadata, questions and multiple reference answers. Questions were reportedly generated using Gemini and subsequently filtered and manually validated. Inspect the public release to confirm annotation procedures, full-text coverage, counts and usage rights.

Source: [INDAQA on Hugging Face](https://huggingface.co/datasets/sapienzanlp/indaqa).

**Why choose it:** measure Italian-language document understanding, retrieval and multilingual embeddings. Report its results separately from English datasets and distinguish generated from human-authored questions.

### 4.8 Other candidates to investigate

| Dataset | Potential use | Source |
|---|---|---|
| NarrativeQA | Original narrative benchmark: books and movie scripts, many QA pairs. Prefer full stories rather than summary-only task; original texts can require reconstruction. Compare overlap with LiteraryQA. | [Official repository](https://github.com/google-deepmind/narrativeqa) |
| NovelQA | Full-novel QA, useful for long-context testing. Verify access to original novels, question sets and evidence before selection. | [Project website](https://novelqa.github.io/) |
| FinanceBench | Financial reports with reference answers and evidence; useful for numerical questions and tables. Public release contains 150 examples. | [Official repository](https://github.com/patronus-ai/financebench) |
| QuALITY | Long articles and stories with multiple-choice questions; deterministic grading and challenging reading comprehension. Inspect any evidence annotations. | [Official repository](https://github.com/nyu-mll/quality) |
| EnterpriseRAG-Bench | Large corpus (~512K documents) and ~500 questions; potential stress test for corpus-scale retrieval and distractors. Validate the current release and source identifier mappings. | [Dataset discovery](https://huggingface.co/datasets?search=EnterpriseRAG-Bench) |

These secondary candidates were not examined to the same depth as the preceding datasets. Their links and published counts should be rechecked before selection.

### 4.9 GutenQA — public-domain books with passage-level questions

Added from a separate research pass on 2026-11-26. 100 Project Gutenberg books, 30 questions each. Every question has an answer and a `Chunk Must Contain` substring that locates the supporting passage, so retrieval can be scored under any chunking. Questions were generated by gpt-3.5-turbo as "needle in a haystack" items, which makes them friendly to keyword search and less useful for showing what embeddings add.

- Two Parquet files, about 26 MB together, at revision `5f0f6f10d92a819f8efac7c10c0c983033bbe430`.
- Tagged MIT on Hugging Face; the GitHub repository has no licence file.
- The book text is published as sequential chunks. Whether they cover whole books has not been checked.

Sources: [Hugging Face dataset](https://huggingface.co/datasets/LumberChunker/GutenQA), [paper](https://arxiv.org/abs/2406.17526).

Other datasets ruled out in that pass: FairytaleQA (expert questions with evidence, Apache-2.0, but short children's tales), MS MARCO, CRAG and NFCorpus (non-commercial or academic-only licences), SQuAD, HotpotQA and BEIR (passages, no whole documents).

## 5. Proposed normalized benchmark format

Keep the original dataset files immutable. Implement independent adapters to create a common format rather than coupling the benchmark runner to upstream schemas.

```text
benchmark/
├── datasets/                    # Original downloaded releases
│   ├── loogle/
│   ├── literaryqa/
│   ├── qasper/
│   └── docbench/
├── corpus/                      # Only source content to be indexed
│   ├── books/
│   ├── scientific-papers/
│   └── general-documents/
├── ground-truth/                # Never indexed or exposed to the tested agent
│   ├── documents.jsonl
│   └── questions.jsonl
└── results/
```

A document manifest entry might look like:

```json
{
  "id": "loogle-doc-001",
  "dataset": "loogle",
  "source_id": "original-id",
  "title": "Document title",
  "language": "en",
  "path": "corpus/general-documents/loogle-doc-001.txt",
  "source_url": null,
  "license": null,
  "sha256": null
}
```

Proposed normalized question record:

```json
{
  "id": "loogle-00001",
  "dataset": "loogle",
  "split": "test",
  "document_ids": ["loogle-doc-001"],
  "question": "...",
  "expected_answers": ["..."],
  "evidence": [
    {
      "document_id": "loogle-doc-001",
      "text": "Supporting paragraph",
      "page": null,
      "start_offset": null,
      "end_offset": null
    }
  ],
  "answerable": true,
  "reasoning_hops": null,
  "category": "multi-hop"
}
```

The final schema should accommodate multiple independent annotators, alternative valid evidence sets, answer types, multiple-choice options and unknown fields. Use `null` for unknown metadata, and distinguish missing evidence annotations from a confirmed empty evidence set. Define offset units and normalization rules explicitly. Derive offsets by locating the source evidence in the normalized text, recording ambiguous or failed matches rather than silently guessing.

### Import validation checklist

- Pin dataset release/revision and record download URL, date, checksums and license.
- Verify complete source texts are present and question IDs are unique.
- Deduplicate documents; keep stable IDs across imports and configurations.
- Validate question-to-document and evidence-to-document references.
- Measure document length distribution with a specified tokenizer; record truncation and missing files.
- Inspect representative raw records, multi-hop questions and unanswerable examples manually.
- Preserve answer alternatives and question types without converting unavailable annotations into invented ground truth.
- Record which questions need images, tables or OCR and which require multiple documents.
- Maintain document-level separation between development and held-out test sets; check overlap between datasets such as LiteraryQA and NarrativeQA.
- Never expose reference answers, question annotations, gold evidence or dataset-generated summaries to the index or tested agent. Gold evidence is allowed only in a dedicated oracle baseline.

## 6. Proposed initial benchmark

The following is an optional pilot, not a decision to adopt all five datasets. Choose the actual corpus after reviewing feasibility, licensing and validation results.

| Dataset | Proposed questions | Main purpose |
|---|---:|---|
| LooGLE | 100 | Long-document retrieval and reasoning |
| QASPER | 100 | Evidence retrieval, abstention and generation |
| LiteraryQA | 100 | Whole-book comprehension |
| DocBench | 50 | PDF ingestion |
| INDAQA | 50 | Italian language performance |
| **Total** | **400** | Initial pilot |

Use seeded sampling stratified by document length, question type, answerability and reasoning difficulty where metadata permits. Use complete source documents in the index, not only their evidence passages. Report the number of distinct documents as well as questions. Freeze the pilot manifest for comparisons.

### Test configurations

| Configuration | Purpose |
|---|---|
| LLM without documents | Estimate prior knowledge and possible contamination (not proof of contamination) |
| LLM with the complete source document(s) | Long-context baseline, when the full source fits |
| RAG/document QA system | Real retrieval and generation quality |
| LLM with annotated gold evidence | Oracle baseline to separate retrieval from generation/reasoning failures |

If the full document exceeds the context budget, report the case as unavailable for the full-context baseline or use a separately labeled truncation strategy. Do not silently truncate and call it a full-document result. Use the same model and generation settings when comparing retrieval strategies; document all context budgets and tokenizers.

An additional useful distinction is **known-document QA** (the correct document is provided to the system) versus **corpus-wide QA** (the system must identify relevant documents among distractors). Evaluate them separately, because they test different capabilities.

## 7. Metrics

| Metric | Interpretation |
|---|---|
| Document Recall@K | Fraction of required documents found among the first K retrieved results |
| Evidence Recall@K | Fraction of annotated evidence units retrieved in the first K results |
| All-evidence recall / success@K | Fraction of questions for which a complete valid evidence set was retrieved |
| Evidence Precision@K | Fraction of retrieved items that match annotated evidence; interpret cautiously when evidence annotations are incomplete |
| MRR | Reciprocal rank of the first relevant result, averaged across questions |
| Answer correctness | Exact match, token F1, multiple-choice accuracy or semantic grading as appropriate to the task |
| Answer faithfulness | Whether claims in the answer are supported by the retrieved source text |
| Abstention accuracy | Correct handling of answerable and unanswerable questions; also report each class separately |
| Input/output tokens | Context efficiency and generation cost |
| Retrieval latency | Search and reranking performance |
| End-to-end latency | Total time to produce an answer; report median and tail latency |
| Index size | Storage efficiency |
| Ingestion time | Document processing and indexing performance |

For narrative and free-form answers, retain original reference alternatives. Use dataset-native evaluators when possible and calibrate any LLM judge against a manually reviewed sample. Do not treat exact match or token overlap alone as definitive. Evidence-based metrics should be reported only on questions with usable evidence annotations.

Store per-question outputs, retrieved document/chunk IDs, ranks, token counts, evaluation decisions, run configuration and dataset revision to support error analysis and reproducibility.

## 8. Decision guidance (not a final selection)

| Priority | Dataset | Rationale |
|---:|---|---|
| 1 | LooGLE | Long heterogeneous documents and complex questions; verify public evidence schema |
| 2 | QASPER | Strong evidence annotations and unanswerable questions, suitable for retrieval development |
| 3 | LiteraryQA | Whole-book ingestion and narrative comprehension |
| 4 | XL-DocBench | Professional documents, multi-page and cross-document questions |
| 5 | NovelHopQA | Controlled multi-hop and context length tests, conditional on source reconstruction |
| 6 | INDAQA | Italian-language evaluation |

DocBench is particularly valuable if raw PDF ingestion is a primary objective. FinanceBench adds numerical/table-heavy QA, and EnterpriseRAG-Bench could be considered later for large-scale retrieval stress testing.

A sensible first comparison is LooGLE versus QASPER for retrieval with ground truth, followed by LiteraryQA for realistic full-book workloads. The first three rows have since been selected (section 2); the remaining rows stay as guidance for later additions.

## 9. Remaining work and limitations

- Verify links, versions, counts, licences and field names of the candidates not selected, especially NovelHopQA and the secondary candidates.
- Confirm that full documents are obtainable in the applicable jurisdiction and that intended use (including commercial evaluation, if applicable) is permitted. LiteraryQA's two different licence statements are unresolved.
- Decide whether Ingestion removes the Project Gutenberg header and licence from LiteraryQA books.
- Leave out "Night of the Living Dead" (Gutenberg number 23053): Gutenberg holds the film, not a text, so its 30 questions cannot be answered from the Corpus.
- Choose the sampling strategy and evaluation method only after the above checks.

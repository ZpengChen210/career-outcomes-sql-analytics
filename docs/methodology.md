# Methodology

**Career Outcomes & Recruitment Analytics**  
SQL and Python portfolio project | Technical documentation

[Back to project overview](../README.md) · [Data dictionary](data_dictionary.md)

## 1. Analytical design

The project uses descriptive analysis of a relational career database and a separate alumni survey. Its purpose is to examine recruitment activity, compensation, recorded student outcomes, and the reliability of the underlying reporting process. It does not estimate causal effects or claim to represent actual university placements or the broader labor market.

Three units of analysis are distinguished throughout:

| Unit | Definition | Example metrics |
| --- | --- | --- |
| Offer | One recorded job offer | Acceptance rate, mean salary, monthly offer volume |
| Student | One student ID, including students without recorded offers | Offer coverage, number of offers per student |
| Company | One company ID | Recruiting participation, offers per company |

Alumni survey records constitute a separate unit during cleaning and matching. A survey response is not assumed to represent a verified individual merely because it has a valid-looking email or a unique name match.

## 2. Workflow and data handling

```mermaid
flowchart TD
    A[Authorized SQLite database] --> B[Read-only database exploration]
    A --> C[Private working database]
    D[Authorized alumni CSV] --> E[Python CSV validation and staging]
    E --> F[SQL cleaning and audit]
    C --> F
    F --> G[Integrated alumni table]
    F --> H[Cleaning audit table]
    C --> I[Recruitment and career analytics]
    G --> J[Data quality checks]
    H --> J
    I --> K[Python visualization notebook]
    J --> K
    K --> L[Private analytical figures]
```

Original inputs are retained in `data/raw/`. A separate copy of the SQLite database is created in `data/private/` before cleaning. Exploration and analytical queries use read-only connections in the documented execution workflow. Only the working database is modified by the cleaning runner.

## 3. Database exploration

**Implementation:** `sql/01_database_exploration.sql`

The first module identifies the three core tables, counts their records, summarizes student academic characteristics and home-country coverage, counts industries, and identifies the observed offer issue date range. These checks establish the scope of the subsequent analysis. The observed dates describe the dataset rather than a complete recruiting calendar.

## 4. Alumni data cleaning and integration

**Implementation:** `run_data_cleaning.py` and `sql/02_data_cleaning.sql`

Python's standard-library `csv` module reads the survey and checks the expected column names and number of fields per row. Parameterized SQLite inserts load records into a staging table with text columns. The SQL script then applies the following transformations.

| Stage | Implemented procedure | Purpose |
| --- | --- | --- |
| Import | Recreate the staging table and insert survey rows | Isolate the original survey from analytical tables |
| Normalize | Apply `lower()` and `trim()` to names, email addresses and company names | Reduce case and whitespace inconsistencies |
| Remove embedded headers | Delete rows matching the expected header markers | Exclude repeated headers mistaken for observations |
| Filter email addresses | Exclude NULL, empty, basic pattern failures and two specified disposable email domains | Remove records that fail the defined contact checks |
| Deduplicate | Retain the minimum `rowid` for each normalized email | Keep the first imported response per email |
| Standardize | Map known company aliases; remove currency symbols and commas from salary text; convert empty cleaned salary strings to NULL | Harmonize selected names and preserve missing salaries |
| Match | Join normalized first and last names to students, retaining only responses with exactly one candidate student | Exclude unmatched and ambiguous names from the integrated table |
| Audit | Store ordered row counts in `cleaning_audit` | Make record attrition visible and reproducible |

The runner rebuilds the staging table before each execution, then executes the SQL transformations within a transaction. It reports the stage counts, match rate and retention rate. The import and subsequent transformations are separate transaction stages; the workflow is not a single atomic transaction covering both.

**Match rate** = uniquely matched survey records / cleaned staging records.

**Retention rate** = uniquely matched survey records / imported survey records.

The runner reports an unavailable rate when the corresponding denominator is zero. The `alumni_updates` table retains only uniquely matched survey records, while the staging table retains cleaned records regardless of matching outcome.

The email filter is a heuristic rather than a full email validation or deliverability check. Deduplication by email does not establish uniqueness by person, and keeping the first submission may discard later corrections. The SQL standardizes specified company aliases only. Cleaned survey salary values remain text; residual non-digit content is checked separately rather than silently converted to a numeric value.

## 5. Recruitment and compensation analysis

**Implementation:** `sql/03_recruitment_analytics.sql`

- Aggregate offer counts, accepted and declined offers, mean base salary and offer-level acceptance rate.
- Group offers by issue month using `strftime('%Y-%m', offer_issue_date)` to describe recruiting activity and acceptance. The first and last observed months may be partial months.
- Compare average base salary across acceptance statuses and calculate offer acceptance within salary categories.
- Join offers to companies by company ID to compare industry-level volume, salary and acceptance.
- Summarize cash compensation, reported equity coverage and total compensation under a stated missing-equity assumption.

For records with valid binary acceptance status, the acceptance percentage is `100 * avg(offer_accepted)`. SQLite averages ignore NULL values; nonbinary values could distort this expression, so Module 05 checks for invalid or missing statuses. The current queries do not explicitly filter nonbinary statuses before aggregation.

Salary bands are defined as follows; thresholds are analytical conventions inherited from the coursework rather than external market benchmarks.

| Category | Base salary (USD) |
| --- | --- |
| Standard | Below 150,000 |
| Competitive | At least 150,000 and below 190,000 |
| Premium | At least 190,000 |
| Unknown | NULL salary |

Cash compensation equals salary plus bonus. Total compensation additionally includes equity. Treating missing equity as zero is an explicit analytical assumption, not a verified property of the data.

## 6. Student and employer outcomes

**Implementation:** `sql/04_career_outcomes.sql`

Student-level queries use a `left join` from students to offers and aggregate by student ID before summarizing outcomes. Counting `o.id` rather than `count(*)` ensures that students without matching offers receive a count of zero. This preserves students without recorded offers in the coverage denominator.

**Offer coverage rate** = students with at least one recorded offer / all students in the student table.

The module also compares offer coverage and mean offers per student across US, non-US and unknown home-country groups where present. Home country is not interpreted as citizenship, visa status or work authorization.

Sponsorship comparisons and the industry analysis of non-US home-country students use matched offer records. These are offer-level comparisons; students receiving several offers can contribute multiple observations. Distinct student counts are reported alongside offer counts where applicable.

Recruiter participation is classified using the two recruiting-cycle indicators. Company-level summaries use a left join to retain companies without recorded offers, count distinct companies, and divide offer volume by the company count. Acceptance is measured at the offer level, not as an equally weighted mean of company acceptance rates.

## 7. Data quality and analytical sensitivity

**Implementation:** `sql/05_data_quality_checks.sql`

| Check | Method and interpretation |
| --- | --- |
| Database integrity | `pragma integrity_check` tests SQLite structural integrity, not the correctness of every business record. |
| Reference coverage | Left joins identify offers without matching student or company IDs. |
| Missing and invalid values | Conditional counts identify missing salary, bonus and equity, plus missing or nonbinary acceptance status. |
| Compensation sensitivity | Compare complete-case compensation with a zero-equity assumption; report the denominator for each estimate and their difference. |
| Join weighting | Compare mean GMAT over joined offer rows with mean GMAT over distinct matched students. |
| Cleaning audit | Retrieve ordered stage counts for inspection and reconciliation with table totals. |
| Residual staging issues | Count duplicate or missing emails, rule-defined invalid emails, missing salary and salary text containing non-digit characters. |
| Final uniqueness | Compare promoted records with distinct emails and student IDs; check unmatched student references. |
| Matching ambiguity | Separate responses with zero, one or multiple candidate students. |

The quality checks are diagnostic queries that return results for review. They are not an automated pass/fail test suite and do not automatically repair the core student, company or offer tables.

### 7.1 Missing-equity sensitivity

Let cash compensation be salary plus bonus. The complete-case estimate averages cash plus equity only for offers where all three components are available. The alternative estimate replaces NULL equity with zero using `coalesce(equity, 0)`; records with missing salary or bonus still do not contribute to this average.

Because these estimates can use different populations, their difference reflects both the missing-equity assumption and the change in included offers. It is not a direct estimate of measurement error or a causal effect. The SQL calculates the difference before rounding.

### 7.2 Join weighting

Joining student profiles to offers gives students with more matched offers greater weight in an average of student characteristics. To estimate the mean GMAT among students with recorded offers, the alternative query first selects distinct student IDs from offers and joins these IDs to student profiles. Neither calculation is inherently wrong; each answers a different question.

## 8. Visualization

**Implementation:** `notebooks/career_outcomes_visualization.ipynb`

The notebook reads SQL statements from Modules 03–05, uses `sqlite3.complete_statement()` to identify complete statements, and loads query results into pandas DataFrames through a read-only SQLite connection. Matplotlib produces six figures directly from the query outputs rather than hard-coded numerical results.

| Figure | Visualization | Analytical purpose |
| --- | --- | --- |
| 01 | Monthly line chart | Compare total and accepted offer volume |
| 02 | Salary-band bar chart | Compare acceptance percentages and offer counts |
| 03 | Horizontal industry salary chart | Compare average base salary with group sizes |
| 04 | Student offer-count bar chart | Show the distribution of recorded offers, including zero |
| 05 | Horizontal cleaning-stage chart | Show record counts through cleaning and matching |
| 06 | Compensation comparison bar chart | Illustrate sensitivity to missing-equity assumptions and denominators |

Figures are saved as PNG files at 200 DPI in `data/private/figures/`. Notebook outputs may also contain course-derived values and must be cleared before public sharing unless permission has been obtained.

## 9. Reproducibility and interpretation

Follow the [README instructions](../README.md) to install dependencies, prepare authorized inputs, create the working database, run the cleaning script and execute the notebook. The workflow was exercised locally by the project author. Exact package versions are not yet pinned. A separately generated fictional dataset now supports external reproduction; see the README.

The principal limitations are the scope of the course dataset, unequal group sizes, incomplete record linkage, missing compensation information, and the descriptive nature of the analysis. No recorded offer is not equivalent to unemployment. Comparisons by salary, industry, student characteristics and recruiting participation are associations rather than causal effects. No regression, hypothesis testing or causal identification strategy is implemented in this version.

The original data, working database and unapproved derived outputs are retained locally. Public release of course-derived materials remains subject to permission. This document describes the implemented methods without reproducing individual records or numerical findings from the course dataset.

## 10. Project contribution and AI use

This project extends individual database coursework through modular SQL analyses, a Python cleaning runner, a cleaning audit trail, additional comparisons and validation checks, a visualization notebook, and project documentation. ChatGPT assisted with design, drafting and refactoring code, debugging, interpretation and documentation. The project author executed the workflow locally and reviewed its outputs. The methodology distinguishes implemented features from possible future improvements.

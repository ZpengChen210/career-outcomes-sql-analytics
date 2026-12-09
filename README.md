# Career Outcomes & Recruitment Analytics

**An end-to-end SQL and Python portfolio project for recruitment analysis, alumni data integration, and analytical reliability.**

## Project overview

This project explores how a career management team could use relational data to understand recruitment activity, compare compensation and offer acceptance, and integrate alumni survey responses into an existing student database. It also examines how missing values, unmatched records, and repeated observations can affect the reliability of business metrics.

The project extends four database coursework exercises into a unified analytical workflow with modular SQL scripts, automated CSV ingestion, a cleaning audit trail, additional descriptive analyses, and a Python visualization notebook.

## Business questions

- When is recruitment activity most concentrated, and how does offer acceptance vary over time?
- How do base salary, offer acceptance, and compensation differ across salary bands and industries?
- What proportion of students have recorded offers, and how do outcomes vary across student and recruiter groups?
- How can inconsistent alumni survey records be cleaned, deduplicated, and matched to student records?
- How sensitive are business metrics to missing compensation values and the choice of statistical unit?

## Data and relational structure

The original inputs are a course-provided SQLite database (`careers.db`) and an alumni survey CSV (`alumni_updates.csv`). The main tables are:

| Table | Role |
| --- | --- |
| `students` | Student profiles and academic characteristics |
| `companies` | Company information, industries, and recruiting participation |
| `offers` | Offer dates, compensation components, acceptance status, and links to students and companies |
| `alumni_updates_staging` | Imported and cleaned survey records |
| `alumni_updates` | Survey records with a unique candidate match in the student table |
| `cleaning_audit` | Record counts at successive cleaning stages |

The `offers` table connects students and companies through their IDs. Alumni responses are matched using normalized first and last names, because the student table does not contain email addresses. A unique name match is not proof of identity.

**Data access:** This release uses independently generated fictional records, not anonymized copies of course records. The original course inputs, working database, and course-derived outputs are excluded. The synthetic generator uses a fixed seed and intentionally introduces selected quality issues for demonstration.

## Analytical workflow

| Module | Main tasks |
| --- | --- |
| 01 — Database exploration | Inspect core tables, record counts, student profiles, industry coverage, and the recruitment period. |
| 02 — Data cleaning | Import the survey, normalize text, remove embedded headers and invalid emails, deduplicate by email, standardize company aliases and salary text, and retain unique-name matches. |
| 03 — Recruitment analytics | Calculate offer-level KPIs, monthly trends, acceptance by salary band, industry comparisons, and compensation metrics. |
| 04 — Career outcomes | Examine student-level offer coverage, offer-count distributions, home-country groups, sponsorship status, and recruiter participation. |
| 05 — Data quality checks | Audit database integrity, unmatched references, missing values, cleaning counts, record uniqueness, and the effect of different analytical assumptions. |
| Python visualization | Read the SQL query results and generate six figures without hard-coding analytical values. |

## Analytical insights and interpretation

The analysis is designed to support three complementary perspectives:

- **Recruitment performance:** Monthly offer counts, acceptance rates, and compensation comparisons help identify recruiting patterns and motivate further investigation of offer decisions.
- **Student outcomes:** Student-level offer coverage is distinguished from offer-level acceptance. Counting each student once avoids giving extra weight to students who receive multiple offers.
- **Data reliability:** Missing equity can change the denominator and value of a compensation estimate. An inner join can silently omit unmatched records, and a one-to-many join can change the weighting of student characteristics. The cleaning audit makes changes in record counts visible across the pipeline.

These analyses are descriptive, not causal. The synthetic demonstration contains 120 fictional students, 6 fictional companies, and 180 offers. Its offer acceptance rate is 56.11%; 71.67% of students have at least one recorded offer. Of 37 raw survey rows, 32 remain after cleaning, and 30 have unique name matches (93.75% of clean records). These values demonstrate the workflow only; they are not real placement outcomes or labor-market estimates.

## Visualizations

The notebook generates the following six PNG figures from SQL query outputs:

1. Monthly recruitment trends
2. Offer acceptance by salary band
3. Average base salary by industry
4. Recorded offers per student
5. Alumni data cleaning and matching pipeline
6. Compensation estimates under different missing-equity assumptions

The notebook saves local figures in `data/private/figures/`. The following examples were generated exclusively from the fictional demonstration inputs.

![Synthetic demo: monthly recruitment](figures/01_monthly_recruitment.png)

![Synthetic demo: salary band acceptance](figures/02_salary_band_acceptance.png)

![Synthetic demo: industry salary](figures/03_industry_salary.png)

![Synthetic demo: student offer distribution](figures/04_student_offer_distribution.png)

![Synthetic demo: alumni cleaning pipeline](figures/05_alumni_cleaning_pipeline.png)

![Synthetic demo: compensation sensitivity](figures/06_compensation_sensitivity.png)

See the [synthetic executive summary](docs/executive_summary.md) for interpretation.

## Tools and skills

- **SQL and SQLite:** joins, common table expressions, aggregation, conditional logic, subqueries, staging tables, and data quality checks.
- **Python:** CSV ingestion, parameterized database inserts, filesystem operations, and automated SQL execution with `sqlite3`.
- **pandas and Matplotlib:** query-based data preparation and visualization.
- **Jupyter Notebook:** an integrated analytical narrative and reproducible visualization workflow.
- **Git and Markdown:** project organization, documentation, and version-control preparation.

## Project structure

```text
career-outcomes-sql-analytics/
├── sql/
│   ├── 01_database_exploration.sql
│   ├── 02_data_cleaning.sql
│   ├── 03_recruitment_analytics.sql
│   ├── 04_career_outcomes.sql
│   └── 05_data_quality_checks.sql
├── notebooks/
│   └── career_outcomes_visualization.ipynb
├── docs/                  # Data dictionary, methods, and demo report
├── figures/               # Synthetic demonstration figures
├── generate_demo_data.py  # Generate fictional inputs locally
├── data/                  # Generated local directories (not distributed)
│   ├── raw/               # Original authorized inputs
│   └── private/           # Working database and generated figures
├── run_data_cleaning.py
├── requirements.txt
├── .gitignore
└── README.md
```

The `data/` directory is generated locally and excluded from version control. The public figures are synthetic examples only.

## How to run locally

Run the commands from the project root in a terminal with Python installed. The workflow uses Python's built-in `sqlite3` module; a separate SQLite command-line executable is not required.

### 1. Install dependencies

```bash
python -m pip install -r requirements.txt
```

### 2. Generate fictional demo inputs and a working copy

```bash
python generate_demo_data.py
```

Run this in a fresh copy of the public repository. It creates the compatible SQLite database, raw survey CSV, and working copy in ignored local directories. It refuses to overwrite any existing inputs or working database. No original course files are needed.

### 3. Execute the cleaning pipeline

```bash
python run_data_cleaning.py
```

This imports the survey into a staging table, runs Module 02 on the working database, and reports counts, matching rate, and retention rate. Re-running the pipeline rebuilds the staging and integrated alumni tables.

### 4. Explore and visualize the results

Open `notebooks/career_outcomes_visualization.ipynb` in VS Code or Jupyter and run all cells. The notebook executes Modules 03–05 against the working database in read-only mode and saves the six figures under `data/private/figures/`.

Module 01 can also be executed separately against the original database in read-only mode:

```bash
python -c "import sqlite3; c=sqlite3.connect('file:data/raw/careers.db?mode=ro', uri=True); print('\n\n'.join(str(c.execute(q).fetchall()) for q in open('sql/01_database_exploration.sql', encoding='utf-8').read().split(';') if q.strip()))"
```

## Limitations and responsible interpretation

- The public demonstration is entirely fictional and is not evidence of the labor market or actual university placement outcomes.
- No recorded offer does not necessarily mean a student is unemployed.
- Home country is not a measure of citizenship or immigration status.
- Salary and acceptance comparisons do not establish causal effects; group sizes and other characteristics may differ.
- Treating missing equity as zero is an explicit assumption, not a verified fact. Complete-case and zero-equity estimates use different denominators.
- Email checks are rule-based, and name matching cannot establish identity with certainty. The first response per email is retained, which may discard later corrections.
- A successful SQLite integrity check does not guarantee business-level data quality.

## Project background and AI disclosure

This portfolio project builds on individual coursework in database analytics and was developed further for QMSS 5021 Assignment 7. The original exercises provided the starting point for the SQL analyses; the portfolio adds a reorganized workflow, automated cleaning, additional comparisons and audit checks, visualization, and documentation.

ChatGPT assisted with planning, drafting and refactoring SQL and Python code, debugging, interpreting results, and preparing documentation. I executed the five SQL modules, the cleaning script, and the visualization notebook in my local environment and reviewed the outputs. The project is an AI-assisted learning and portfolio exercise, not a claim of unaided software development.

## Future development

Refine automated validation checks, and extend the descriptive analysis with appropriate statistical methods if the data and research question support them.

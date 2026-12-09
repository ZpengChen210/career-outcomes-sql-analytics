# Data Dictionary

Career Outcomes & Recruitment Analytics | SQL and Python Portfolio

## 1. Scope and conventions

This dictionary documents the SQLite schema and CSV input used by the project. The workflow originated with course-provided inputs; the public demo uses independently generated fictional records with a compatible schema; the staging, integrated alumni, and audit tables are rebuilt in the private working database by Module 02. Field types below are SQLite declared types, not guarantees that every value conforms to them. No individual records are reproduced here.

| Table | Unit of observation | Role |
| --- | --- | --- |
| `students` | One student profile per ID | Student characteristics |
| `companies` | One company record per ID | Employer and recruiting information |
| `offers` | One recorded offer per ID | Recruitment and compensation analysis |
| `alumni_updates_staging` | One imported survey response per row, before cleaning | Temporary working data; after cleaning, one retained response per normalized email |
| `alumni_updates` | One retained response with exactly one candidate student match | Integrated alumni survey records |
| `cleaning_audit` | One recorded cleaning milestone | Row-count audit trail |

## 2. Source tables

### `students`

| Field | SQLite type | Definition / interpretation |
| --- | --- | --- |
| `id` | INTEGER | Student identifier; primary key. |
| `first_name` | TEXT | Student's given name; private matching field. |
| `last_name` | TEXT | Student's family name; private matching field. |
| `dob` | TEXT | Date of birth; private personal field. |
| `gpa` | REAL | Grade point average as recorded. |
| `gmat` | INTEGER | Recorded GMAT score. |
| `work_experience` | INTEGER | Recorded work experience measure; unit is not specified in the inspected schema. |
| `prior_industry` | TEXT | Industry associated with prior work experience. |
| `sponsored_student` | INTEGER | Sponsorship indicator: 1 = sponsored; 0 = non-sponsored. The source does not specify visa sponsorship. |
| `home_country` | TEXT | Recorded home country; not a direct measure of citizenship or visa status. |

### `companies`

| Field | SQLite type | Definition / interpretation |
| --- | --- | --- |
| `id` | INTEGER | Company identifier; primary key. |
| `name` | TEXT | Company name or employer category. |
| `industry` | TEXT | Recorded industry classification. |
| `number_of_employees` | INTEGER | Recorded employee count. |
| `revenue` | REAL | Recorded company revenue; currency, scale and reference period are not specified in the inspected schema. |
| `headquarters` | TEXT | Recorded headquarters location. |
| `on_campus_recruiter_2025` | INTEGER | Campus recruiting flag for the 2025 cycle: 1 = yes; 0 = no. |
| `on_campus_recruiter_2026` | INTEGER | Campus recruiting flag for the 2026 cycle: 1 = yes; 0 = no. |

### `offers`

| Field | SQLite type | Definition / interpretation |
| --- | --- | --- |
| `id` | INTEGER | Offer identifier; primary key. |
| `student_id` | INTEGER | Intended reference to `students.id`; may lack a matching student. |
| `company_id` | INTEGER | Intended reference to `companies.id`. |
| `salary` | INTEGER | Recorded base salary amount; presented in dollars in the coursework. |
| `bonus` | INTEGER | Recorded bonus amount; presented in dollars. |
| `equity` | INTEGER | Recorded equity compensation amount; NULL may mean no equity or an unknown value. |
| `offer_issue_date` | TEXT | Recorded offer issue date; used to derive the recruitment month. |
| `offer_accepted` | INTEGER | Offer acceptance indicator: 1 = accepted; 0 = declined. |

Compensation timing, equity valuation and pay period are not established by the schema. The project uses recorded amounts as supplied and does not treat them as independently verified annual earnings.

## 3. Survey input and derived tables

### `alumni_updates.csv` and `alumni_updates_staging`

The CSV header contains the five fields below in this order. Python imports all fields into the staging table as TEXT. After cleaning, the staging table retains records whether or not they can be linked to a student.

| Field | SQLite type | Definition / processing |
| --- | --- | --- |
| `first_name` | TEXT | Survey given name; trimmed and converted to lowercase. |
| `last_name` | TEXT | Survey family name; trimmed and converted to lowercase. |
| `email` | TEXT | Survey email; trimmed, lowercased, screened by format and domain rules, and used for deduplication. |
| `company` | TEXT | Self-reported employer; normalized with a limited company alias mapping. Not a company ID. |
| `reported_salary` | TEXT | Self-reported salary; dollar signs and commas removed, whitespace trimmed, blank values converted to NULL. Remains TEXT and should be validated before numeric conversion. |

### `alumni_updates`

Created from staging records that match exactly one student by normalized first and last names.

| Field | SQLite type | Definition / processing |
| --- | --- | --- |
| `student_id` | INT | ID of the uniquely matched student; intended reference to `students.id`. |
| `first_name` | TEXT | Normalized survey given name. |
| `last_name` | TEXT | Normalized survey family name. |
| `email` | TEXT | Retained normalized survey email. |
| `company` | TEXT | Standardized self-reported employer name. |
| `reported_salary` | TEXT | Cleaned self-reported salary text; missing values remain NULL. |

The pipeline deduplicates by email, not by student ID. Multiple distinct emails could match the same student in another input. Module 05 checks final student-level uniqueness rather than assuming it is guaranteed. A unique name match is not proof of identity.

### `cleaning_audit`

| Field | SQLite type | Definition / interpretation |
| --- | --- | --- |
| `step` | INTEGER | Ordered milestone identifier; primary key. |
| `stage` | TEXT | Human-readable cleaning milestone. |
| `records` | INTEGER | Number of records remaining at the milestone. |

The recorded milestones are raw records, after header removal, after email filtering, after deduplication, and uniquely matched records. The first four counts refer to staging; the final count refers to the integrated alumni table.

## 4. Logical relationships

```mermaid
erDiagram
    students ||--o{ offers : "student_id (intended)"
    companies ||--o{ offers : "company_id (intended)"
    students ||--o{ alumni_updates : "student_id (name matched)"
```

- These are intended logical relationships, not enforced foreign-key constraints. The inspected schema has no declared foreign keys; unmatched offers can exist.
- `alumni_updates_staging` is linked to `students` by normalized first and last names during cleaning, not by email.
- `cleaning_audit` is a standalone summary table. The reported company name in the alumni survey is not linked to `companies.id` by the current pipeline.

## 5. Derived metrics and analytical definitions

| Metric | Calculation | Unit / interpretation |
| --- | --- | --- |
| Total offers | `count(*)` from `offers` | Offer records, not distinct students. |
| Offer acceptance rate | `100 * avg(offer_accepted)` | Percentage of valid recorded offer outcomes; assumes binary status, checked in Module 05. |
| Monthly offers | Count grouped by `strftime('%Y-%m', offer_issue_date)` | Recorded offers per issue month. |
| Average base salary | `avg(salary)` | Mean among offers with recorded salary. |
| Salary band | Standard: below 150,000; Competitive: at least 150,000 and below 190,000; Premium: at least 190,000; Unknown: NULL | Project-defined coursework thresholds, not market benchmarks. |
| Cash compensation | `salary + bonus` | Recorded base salary and bonus; requires both values. |
| Total compensation (complete cases) | `avg(salary + bonus + equity)` | Mean among offers with all three components recorded. |
| Total compensation (zero-equity assumption) | `avg(salary + bonus + coalesce(equity, 0))` | Mean assuming NULL equity represents zero equity; salary and bonus must be present. |
| Offer coverage rate | Students with at least one matched offer / all students × 100 | Student-level measure; no recorded offer is not necessarily unemployment. |
| Offers per student | Count of matched offer IDs for each student | Includes students with zero offers through a left join. |
| Offers per company | Number of linked offers / number of companies in a recruiter group | Employer-group measure; includes companies without offers. |
| Home-country group | United States, non-US recorded country, or unknown | Descriptive grouping, not citizenship or immigration status. |
| Recruiter group | Combination of the two campus recruiting flags | Both cycles, new in 2026, 2025 only, neither cycle, or unknown. |
| Offer-weighted GMAT | Mean GMAT after joining students to offers | A student may contribute multiple times. |
| Student-weighted GMAT | Mean GMAT among distinct students with matched offers | Each matched student contributes once. |
| Alumni match rate | Uniquely matched responses / cleaned staging responses × 100 | Calculated after cleaning and deduplication; undefined if denominator is zero. |
| Final retention rate | Uniquely matched responses / raw imported responses × 100 | Share retained through cleaning and matching; undefined if denominator is zero. |

## 6. Data handling and limitations

- Raw inputs, individual records, working databases, and unapproved derived outputs remain local. The project does not distribute the original datasets.
- Names, dates of birth, emails, individual compensation and linked identifiers should not appear in public notebook outputs, screenshots or exports.
- SQL averages ignore NULL values. Empty strings and NULL are distinct; missing survey salary is not zero. Email screening is a basic heuristic, not a deliverability or identity check.
- The first survey submission per normalized email is retained; a later correction may therefore be discarded.
- Offer-level and student-level analyses have different denominators. Group comparisons are descriptive and do not identify causal effects.
- The schema does not establish units for every field or document the original collection procedure; unknown definitions are left unspecified rather than inferred.

## 7. Verification and related files

Field names and declared types were checked against the supplied SQLite database and the rebuilt Module 02 tables using `PRAGMA table_info`. The CSV header was checked against the Python loader; metric definitions follow Modules 03–05. The four binary indicator fields were observed to contain 0 and 1 in the inspected database. This is schema and code documentation, not a guarantee of source accuracy or permission to redistribute the data.

- [Project overview](../README.md)
- [Data cleaning](../sql/02_data_cleaning.sql)
- [Recruitment analytics](../sql/03_recruitment_analytics.sql)
- [Career outcomes](../sql/04_career_outcomes.sql)
- [Data quality checks](../sql/05_data_quality_checks.sql)

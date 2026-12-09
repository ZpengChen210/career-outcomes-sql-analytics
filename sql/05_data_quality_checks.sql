-- ============================================================
-- Project: Career Outcomes & Recruitment Analytics
-- Module 05: Data Quality and Analytical Reliability
-- Purpose: Audit database integrity, join coverage, compensation
--          assumptions, and alumni integration after Module 02.
-- ============================================================

-- 1. Physical database integrity (expected result: ok)
pragma integrity_check;

-- 2. Missing references and unexpected offer values
select count(*) as total_offers,
    sum(case when s.id is null then 1 else 0 end) as unmatched_student_offers,
    sum(case when c.id is null then 1 else 0 end) as unmatched_company_offers,
    sum(case when o.salary is null then 1 else 0 end) as missing_salary,
    sum(case when o.bonus is null then 1 else 0 end) as missing_bonus,
    sum(case when o.equity is null then 1 else 0 end) as missing_equity,
    sum(case when o.offer_accepted is null or o.offer_accepted not in (0, 1)
        then 1 else 0 end) as invalid_acceptance_status
from offers o
left join students s on o.student_id = s.id
left join companies c on o.company_id = c.id;

-- 3. Compare complete-case compensation with a zero-equity assumption
-- NULL equity is treated as zero only for the second estimate.
select count(salary + bonus + equity) as complete_case_offers,
    round(avg(salary + bonus + equity), 2) as complete_case_avg,
    count(salary + bonus + coalesce(equity, 0)) as zero_equity_offers,
    round(avg(salary + bonus + coalesce(equity, 0)), 2) as zero_equity_avg,
    round(avg(salary + bonus + equity)
        - avg(salary + bonus + coalesce(equity, 0)), 2) as difference
from offers;

-- 4. Compare offer-weighted and student-weighted GMAT averages
with matched_students as (
    select distinct student_id from offers
)
select
    (select count(*) from students s join offers o on s.id = o.student_id)
        as joined_offer_rows,
    (select round(avg(s.gmat), 2) from students s join offers o on s.id = o.student_id)
        as offer_weighted_gmat,
    (select count(*) from students s join matched_students m on s.id = m.student_id)
        as distinct_matched_students,
    (select round(avg(s.gmat), 2) from students s join matched_students m on s.id = m.student_id)
        as student_weighted_gmat;

-- 5. Reconcile the cleaning audit with the current tables
select stage, records from cleaning_audit order by step;

-- 6. Check residual issues in the cleaned staging table
select count(*) as clean_records,
    count(*) - count(distinct email) as duplicate_or_missing_emails,
    sum(case when email is null or email = ''
        or email not like '%_@_%._%'
        or email like '%@mailinator.com'
        or email like '%@trashmail.com' then 1 else 0 end) as invalid_emails,
    sum(case when reported_salary is null then 1 else 0 end) as missing_salaries,
    sum(case when reported_salary is not null and
        (reported_salary = '' or reported_salary glob '*[^0-9]*')
        then 1 else 0 end) as non_numeric_salary_text
from alumni_updates_staging;

-- 7. Check final alumni records and student-level uniqueness
select count(*) as promoted_records,
    count(distinct a.email) as distinct_emails,
    count(distinct a.student_id) as distinct_students,
    count(*) - count(distinct a.student_id) as extra_rows_per_student,
    sum(case when s.id is null then 1 else 0 end) as unmatched_student_ids
from alumni_updates a
left join students s on a.student_id = s.id;

-- 8. Distinguish unmatched names from ambiguous names
with name_matches as (
    select a.rowid,
        (select count(*) from students s
         where a.first_name = lower(trim(s.first_name))
           and a.last_name = lower(trim(s.last_name))) as candidate_count
    from alumni_updates_staging a
)
select sum(case when candidate_count = 0 then 1 else 0 end) as unmatched_names,
    sum(case when candidate_count = 1 then 1 else 0 end) as unique_name_matches,
    sum(case when candidate_count > 1 then 1 else 0 end) as ambiguous_names
from name_matches;

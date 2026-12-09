-- ============================================================
-- Project: Career Outcomes & Recruitment Analytics
-- Module 03: Recruitment Analytics
-- Purpose: Analyze recruiting trends, compensation and offer
--          acceptance using offer-level descriptive statistics.
-- ============================================================

-- 1. Overall recruitment KPIs
select
    count(*) as total_offers,
    sum(case when offer_accepted = 1 then 1 else 0 end) as accepted_offers,
    sum(case when offer_accepted = 0 then 1 else 0 end) as declined_offers,
    round(100.0 * avg(offer_accepted), 2) as acceptance_rate_pct,
    round(avg(salary), 2) as avg_base_salary
from offers;

-- 2. Monthly recruitment trends
select
    strftime('%Y-%m', offer_issue_date) as recruitment_month,
    count(*) as total_offers,
    sum(case when offer_accepted = 1 then 1 else 0 end) as accepted_offers,
    round(100.0 * avg(offer_accepted), 2) as acceptance_rate_pct
from offers
group by recruitment_month
order by recruitment_month;

-- 3. Base salary by offer acceptance status
select
    case when offer_accepted = 1 then 'Accepted'
         when offer_accepted = 0 then 'Declined'
         else 'Unknown' end as offer_status,
    count(*) as total_offers,
    round(avg(salary), 2) as avg_base_salary
from offers
group by offer_status
order by offer_status;

-- 4. Acceptance rate across salary bands
-- Thresholds are analytical categories from the original coursework.
select
    case when salary is null then 'Unknown'
         when salary >= 190000 then 'Premium'
         when salary >= 150000 then 'Competitive'
         else 'Standard' end as salary_band,
    count(*) as total_offers,
    sum(case when offer_accepted = 1 then 1 else 0 end) as accepted_offers,
    round(100.0 * avg(offer_accepted), 2) as acceptance_rate_pct
from offers
group by salary_band
order by min(salary);

-- 5. Industry-level recruitment and compensation
select
    c.industry,
    count(*) as total_offers,
    round(avg(o.salary), 2) as avg_base_salary,
    round(100.0 * avg(o.offer_accepted), 2) as acceptance_rate_pct
from offers o
join companies c on o.company_id = c.id
group by c.industry
order by avg_base_salary desc;

-- 6. Compensation and equity coverage
-- Treat missing equity as zero only under the explicit assumption
-- that NULL represents no equity, not unknown compensation.
select
    count(*) as total_offers,
    count(equity) as offers_with_reported_equity,
    round(avg(salary + bonus), 2) as avg_cash_compensation,
    round(avg(salary + bonus + coalesce(equity, 0)), 2)
        as avg_total_compensation_assuming_no_equity
from offers;

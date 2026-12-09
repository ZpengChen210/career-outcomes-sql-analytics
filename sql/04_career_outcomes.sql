-- ============================================================
-- Project: Career Outcomes & Recruitment Analytics
-- Module 04: Career Outcomes
-- Purpose: Compare student-level offer coverage and offer-level
--          outcomes across student and recruiter groups.
-- ============================================================

-- 1. Student-level offer coverage
-- Count each student once, including students without offers.
with student_outcomes as (
    select s.id,
        count(o.id) as total_offers,
        sum(case when o.offer_accepted = 1 then 1 else 0 end) as accepted_offers
    from students s
    left join offers o on s.id = o.student_id
    group by s.id
)
select count(*) as total_students,
    sum(case when total_offers > 0 then 1 else 0 end) as students_with_offers,
    sum(case when total_offers = 0 then 1 else 0 end) as students_without_offers,
    round(100.0 * avg(case when total_offers > 0 then 1.0 else 0 end), 2)
        as offer_coverage_pct,
    sum(case when accepted_offers > 0 then 1 else 0 end) as students_with_accepted_offers
from student_outcomes;

-- 2. Distribution of offers per student
with student_offers as (
    select s.id, count(o.id) as total_offers
    from students s
    left join offers o on s.id = o.student_id
    group by s.id
)
select total_offers as offers_per_student,
    count(*) as total_students,
    round(100.0 * count(*) / (select count(*) from students), 2) as student_share_pct
from student_offers
group by total_offers
order by total_offers;

-- 3. Student-level offer coverage by home-country group
-- Home country is not a measure of citizenship or visa status.
with student_outcomes as (
    select s.id,
        case when s.home_country is null then 'Unknown'
             when s.home_country = 'United States' then 'US home country'
             else 'Non-US home country' end as home_country_group,
        count(o.id) as total_offers
    from students s
    left join offers o on s.id = o.student_id
    group by s.id, home_country_group
)
select home_country_group,
    count(*) as total_students,
    sum(case when total_offers > 0 then 1 else 0 end) as students_with_offers,
    round(100.0 * avg(case when total_offers > 0 then 1.0 else 0 end), 2)
        as offer_coverage_pct,
    round(avg(total_offers), 2) as offers_per_student
from student_outcomes
group by home_country_group
order by home_country_group;

-- 4. Offer-level acceptance by sponsorship status
select case when s.sponsored_student = 1 then 'Sponsored'
            when s.sponsored_student = 0 then 'Non-sponsored'
            else 'Unknown' end as sponsorship_group,
    count(distinct s.id) as students_with_offers,
    count(*) as total_offers,
    round(100.0 * avg(o.offer_accepted), 2) as offer_acceptance_rate_pct
from offers o
join students s on o.student_id = s.id
group by sponsorship_group
order by sponsorship_group;

-- 5. Industry distribution for students with non-US home countries
select c.industry,
    count(*) as total_offers,
    count(distinct s.id) as distinct_students,
    round(avg(o.salary), 2) as avg_base_salary
from offers o
join students s on o.student_id = s.id
join companies c on o.company_id = c.id
where s.home_country <> 'United States'
group by c.industry
order by total_offers desc, c.industry;

-- 6. Recruiter participation and offer volume
-- Include companies without offers and keep the offer-level denominator.
select case when c.on_campus_recruiter_2025 = 1 and c.on_campus_recruiter_2026 = 1 then 'Both cycles'
            when c.on_campus_recruiter_2025 = 0 and c.on_campus_recruiter_2026 = 1 then 'New in 2026'
            when c.on_campus_recruiter_2025 = 1 and c.on_campus_recruiter_2026 = 0 then '2025 only'
            when c.on_campus_recruiter_2025 = 0 and c.on_campus_recruiter_2026 = 0 then 'Neither cycle'
            else 'Unknown' end as recruiter_group,
    count(distinct c.id) as total_companies,
    count(o.id) as total_offers,
    round(1.0 * count(o.id) / count(distinct c.id), 2) as offers_per_company,
    round(100.0 * avg(o.offer_accepted), 2) as offer_acceptance_rate_pct
from companies c
left join offers o on c.id = o.company_id
group by recruiter_group
order by total_offers desc, recruiter_group;

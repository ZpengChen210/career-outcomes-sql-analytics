-- Career Outcomes & Recruitment Analytics
-- Module 02: Alumni data cleaning and integration
-- Run on the private working database after importing the CSV.

drop table if exists cleaning_audit;
create table cleaning_audit (
    step integer primary key,
    stage text,
    records integer
);

insert into cleaning_audit
select 1, 'Raw records', count(*) from alumni_updates_staging;

-- Normalize text and remove embedded headers.
update alumni_updates_staging
set first_name = lower(trim(first_name)),
    last_name = lower(trim(last_name)),
    email = lower(trim(email)),
    company = lower(trim(company));

delete from alumni_updates_staging
where first_name = 'first_name'
    and last_name = 'last_name'
    and email = 'email';

insert into cleaning_audit
select 2, 'After header removal', count(*) from alumni_updates_staging;

-- Remove invalid or disposable email addresses.
delete from alumni_updates_staging
where email is null or email = ''
    or email not like '%_@_%._%'
    or email like '%@mailinator.com'
    or email like '%@trashmail.com';

insert into cleaning_audit
select 3, 'After email filtering', count(*) from alumni_updates_staging;

-- Keep the first submission for each normalized email.
delete from alumni_updates_staging
where rowid not in (
    select min(rowid) from alumni_updates_staging group by email
);

insert into cleaning_audit
select 4, 'After deduplication', count(*) from alumni_updates_staging;

-- Standardize known company aliases and salary formatting.
update alumni_updates_staging
set company = case
    when company in ('mckinsey', 'mckinsey & co', 'mckinsey & company') then 'McKinsey'
    when company in ('goldman sachs', 'goldman sachs & co') then 'Goldman Sachs'
    when company in ('google', 'google llc') then 'Google'
    else company
end,
reported_salary = nullif(trim(replace(replace(reported_salary, '$', ''), ',', '')), '');

-- Match only names that identify exactly one student.
drop table if exists alumni_updates;
create table alumni_updates as
select s.id as student_id, a.first_name, a.last_name,
    a.email, a.company, a.reported_salary
from alumni_updates_staging a
join students s
    on a.first_name = lower(trim(s.first_name))
    and a.last_name = lower(trim(s.last_name))
where (
    select count(*) from students s2
    where a.first_name = lower(trim(s2.first_name))
        and a.last_name = lower(trim(s2.last_name))
) = 1;

insert into cleaning_audit
select 5, 'Uniquely matched records', count(*) from alumni_updates;

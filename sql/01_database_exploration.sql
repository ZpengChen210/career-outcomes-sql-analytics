-- Module 01: Database exploration
select name as table_name from sqlite_master where type = 'table' and name in ('students', 'companies', 'offers') order by name;
select 'Students' as dataset, count(*) as total_records from students
union all select 'Companies', count(*) from companies
union all select 'Offers', count(*) from offers;
select count(*) as total_students, count(distinct home_country) as countries, round(avg(gpa), 2) as average_gpa, round(avg(gmat), 2) as average_gmat from students;
select count(*) as total_companies, count(distinct industry) as industries from companies;
select count(*) as total_offers, date(min(offer_issue_date)) as first_offer_date, date(max(offer_issue_date)) as last_offer_date from offers;

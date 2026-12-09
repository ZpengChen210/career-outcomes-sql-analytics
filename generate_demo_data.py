"""Generate fictional inputs from scratch; no course data are read."""
from pathlib import Path
import csv
import random
import sqlite3
import shutil

root = Path(__file__).resolve().parent
raw = root / 'data/raw'
private = root / 'data/private'
db = raw / 'careers.db'
survey = raw / 'alumni_updates.csv'
working = private / 'careers_working.db'
# Never overwrite existing inputs or a local working database.
if any(p.exists() for p in (db, survey, working)):
    raise SystemExit('Inputs or working database already exist. Use a fresh project copy for the synthetic demo.')
raw.mkdir(parents=True, exist_ok=True)
private.mkdir(parents=True, exist_ok=True)
rng = random.Random(2026)
industries = ['Consulting', 'Technology', 'Financial Services', 'Consumer', 'Healthcare', 'Other']
companies = ['Demo Advisory', 'Demo Systems', 'Demo Capital', 'Demo Retail', 'Demo Health', 'Demo Services']
with sqlite3.connect(db) as c:
    c.executescript("""
    create table students (id integer primary key, first_name text, last_name text, dob text, gpa real, gmat integer, work_experience integer, prior_industry text, sponsored_student integer, home_country text);
    create table companies (id integer primary key, name text, industry text, number_of_employees integer, revenue real, headquarters text, on_campus_recruiter_2025 integer, on_campus_recruiter_2026 integer);
    create table offers (id integer primary key, student_id integer, company_id integer, salary integer, bonus integer, equity integer, offer_issue_date text, offer_accepted integer);
    """)
    students = [(i, f'Demo{i:03d}', 'Student', '2000-01-01', round(rng.uniform(2.7,4),2), rng.randrange(600,791,10), rng.randrange(0,8), rng.choice(industries), int(i%5==0), rng.choice(['United States','Canada','Japan','Brazil'])) for i in range(1,121)]
    # Deliberate duplicate name to exercise ambiguous matching.
    students[-1] = (120, 'Demo119', 'Student', *students[-1][3:])
    c.executemany('insert into students values (?,?,?,?,?,?,?,?,?,?)', students)
    c.executemany('insert into companies values (?,?,?,?,?,?,?,?)', [(i+1,n,industries[i],100+i*50, None,'Fictional location',int(i%3==0),int(i%3!=2)) for i,n in enumerate(companies)])
    offers=[]
    for i in range(1,181):
        salary=rng.randrange(120000,211000,5000)
        year, month=rng.choice([(2025,8),(2025,9),(2025,10),(2025,11),(2025,12),(2026,1),(2026,2),(2026,3)])
        offers.append((i, rng.randint(1,100) if i<180 else 9999, rng.randint(1,6),salary,rng.randrange(0,30001,5000),rng.choice([None,None,20000,40000]),f'{year}-{month:02d}-{rng.randint(1,28):02d}',int(rng.random()<(.35 if salary<150000 else .65 if salary<190000 else .85))))
    c.executemany('insert into offers values (?,?,?,?,?,?,?,?)',offers)
header=['first_name','last_name','email','company','reported_salary']
rows=[[f' Demo{i:03d} ',' STUDENT ',f'demo{i:03d}@example.invalid', companies[i%6], '' if i%9==0 else '$165,000'] for i in range(1,31)]
rows += [header, rows[0].copy(), ['Demo031','Student','',companies[0],''], ['Demo032','Student','invalid-email',companies[1],''], ['Demo033','Student','demo@mailinator.com',companies[2],''], ['NotFound','Student','unmatched@example.invalid',companies[3],'$150,000'], ['Demo119','Student','ambiguous@example.invalid',companies[4],'$160,000']]
with survey.open('w',newline='',encoding='utf-8') as f:
    writer=csv.writer(f); writer.writerow(header); writer.writerows(rows)
shutil.copy2(db,working)
print('Created fictional demo inputs and working database. No course records were used.')

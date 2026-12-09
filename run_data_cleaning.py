from pathlib import Path
import csv
import sqlite3

root = Path(__file__).resolve().parent
csv_path = root / 'data/raw/alumni_updates.csv'
db_path = root / 'data/private/careers_working.db'
sql_path = root / 'sql/02_data_cleaning.sql'

if not db_path.is_file():
    raise FileNotFoundError(db_path)

with csv_path.open(encoding='utf-8-sig', newline='') as f:
    reader = csv.reader(f)
    expected = ['first_name', 'last_name', 'email', 'company', 'reported_salary']
    if next(reader) != expected:
        raise ValueError('Unexpected CSV columns')
    rows = list(reader)
    if any(len(row) != len(expected) for row in rows):
        raise ValueError('Unexpected CSV row length')

conn = sqlite3.connect(db_path)
try:
    with conn:
        conn.execute('drop table if exists alumni_updates_staging')
        conn.execute('''create table alumni_updates_staging (
            first_name text, last_name text, email text,
            company text, reported_salary text
        )''')
        conn.executemany('insert into alumni_updates_staging values (?, ?, ?, ?, ?)', rows)
    conn.executescript('begin;\n' + sql_path.read_text(encoding='utf-8') + '\ncommit;')
    for stage, records in conn.execute('select stage, records from cleaning_audit order by step'):
        print(f'{stage}: {records}')
    clean = conn.execute('select count(*) from alumni_updates_staging').fetchone()[0]
    matched = conn.execute('select count(*) from alumni_updates').fetchone()[0]
    print(f'Unmatched or ambiguous: {clean - matched}')
    print(f'Match rate: {matched / clean:.2%}' if clean else 'Match rate: N/A')
    print(f'Retention rate: {matched / len(rows):.2%}' if rows else 'Retention rate: N/A')
finally:
    conn.close()

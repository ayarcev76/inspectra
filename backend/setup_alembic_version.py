import psycopg2
conn = psycopg2.connect('postgresql://inspectra:inspectra_pass@postgres:5432/inspectra')
cur = conn.cursor()
cur.execute('''
    CREATE TABLE alembic_version (
        version_num VARCHAR(32) NOT NULL PRIMARY KEY
    )
''')
cur.execute("INSERT INTO alembic_version VALUES ('003_safety_rules_flags')")
conn.commit()
cur.execute('SELECT * FROM alembic_version')
print('Current version:', cur.fetchall())
cur.close()
conn.close()

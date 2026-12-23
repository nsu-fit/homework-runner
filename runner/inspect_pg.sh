set -eu
export PGHOST=/tmp PGUSER=postgres PGDATABASE=postgres
export PGOPTIONS='-c statement_timeout=20000 -c lock_timeout=3000 -c idle_in_transaction_session_timeout=20000'
initdb -D /tmp/pg -A trust --no-locale -E UTF8 >/tmp/init.log 2>&1 || { echo "INFRA initdb failed"; exit 80; }
pg_ctl -D /tmp/pg -l /tmp/server.log -o "-k /tmp -h '' -c fsync=off -c shared_buffers=64MB -c max_connections=12" -w start >/tmp/start.log 2>&1 || { echo "INFRA start failed"; exit 81; }
trap 'pg_ctl -D /tmp/pg -m immediate stop >/dev/null 2>&1 || true' EXIT
psql --version
# Run submitted SQL in this disposable server, keep all raw data in the container.
run_file() {
  local stage="$1" file="$2"
  if psql -X -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -f "$file" >/tmp/"$stage".out 2>/tmp/"$stage".err; then
    echo "$stage OK"
    return 0
  fi
  echo "$stage FAILED"
  # Only line numbers and SQLSTATE, no input values or raw SQL.
  grep -Eo ':[0-9]+: (ERROR|FATAL):[[:space:]]+[0-9A-Z]{5}' /tmp/"$stage".err | head -20 || true
  return 1
}
run_file SCHEMA /submission/schema.sql || exit 10
psql -X -v ON_ERROR_STOP=1 -At <<'SQL'
SET search_path=pg_catalog;
SELECT 'TABLE '||json_build_object('schema',n.nspname,'name',c.relname,'columns',
  (SELECT json_agg(json_build_object('name',a.attname,'type',format_type(a.atttypid,a.atttypmod),'not_null',a.attnotnull,'identity',a.attidentity) ORDER BY a.attnum) FROM pg_attribute a WHERE a.attrelid=c.oid AND a.attnum>0 AND NOT a.attisdropped),
  'constraints',(SELECT json_agg(json_build_object('type',k.contype,'definition',pg_get_constraintdef(k.oid)) ORDER BY k.conname) FROM pg_constraint k WHERE k.conrelid=c.oid),
  'indexes',(SELECT json_agg(pg_get_indexdef(i.indexrelid)) FROM pg_index i WHERE i.indrelid=c.oid))::text
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE c.relkind IN ('r','p') AND n.nspname NOT IN ('pg_catalog','information_schema') AND n.nspname NOT LIKE 'pg_%'
ORDER BY n.nspname,c.relname LIMIT 150;
SELECT format('SELECT %L || count(*)::text FROM %I.%I;', 'ROWS '||n.nspname||'.'||c.relname||' ',n.nspname,c.relname)
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE c.relkind IN ('r','p') AND n.nspname NOT IN ('pg_catalog','information_schema') AND n.nspname NOT LIKE 'pg_%'
ORDER BY n.nspname,c.relname LIMIT 150
\gexec
SQL
if test -s /submission/query.sql; then
  run_file QUERY /submission/query.sql || exit 11
fi
if test -f /submission/reference.sql; then
  # Only instructor-authored reference queries with aggregate/assertion output.
  if psql -X -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -At -f /submission/reference.sql >/tmp/reference.out 2>/tmp/reference.err; then
    echo "REFERENCE OK"
    head -c 10000 /tmp/reference.out
  else
    echo "REFERENCE FAILED"
    grep -Eo ':[0-9]+: (ERROR|FATAL):[[:space:]]+[0-9A-Z]{5}' /tmp/reference.err | head -20 || true
    exit 12
  fi
fi

# Test only synthetic rows, never print row contents.
cat >/tmp/fixture.sql <<'SYNTHETIC'
BEGIN;
CREATE TEMP TABLE opts AS SELECT
(SELECT status FROM lesson WHERE status IS NOT NULL ORDER BY status LIMIT 1) AS status1,
(SELECT status FROM lesson WHERE status IS NOT NULL ORDER BY status DESC LIMIT 1) AS status2,
(SELECT lesson_format FROM lesson WHERE lesson_format IS NOT NULL LIMIT 1) AS fmt,
(SELECT difficulty_level FROM subject WHERE difficulty_level IS NOT NULL LIMIT 1) AS difficulty;
TRUNCATE attendance, lesson, teacher_subject, teacher, subject, student;
INSERT INTO teacher(teacher_id,full_name,email,phone,hire_date)
SELECT 1000+i,'T'||i,'t'||i||'@example.invalid','+7999000100'||i,DATE '2020-01-01' FROM generate_series(1,5) i;
INSERT INTO subject(subject_id,name,description,difficulty_level)
SELECT 2000+i,'S'||i,'Synthetic',COALESCE(difficulty,'Начальный') FROM generate_series(1,4) i CROSS JOIN opts;
INSERT INTO student(student_id,full_name,birth_date,email,phone)
SELECT 3000+i,'U'||i,DATE '2010-01-01','u'||i||'@example.invalid','+7999000200'||i FROM generate_series(1,4) i;
INSERT INTO teacher_subject(teacher_id,subject_id) VALUES (1001,2001),(1002,2001),(1002,2002),(1003,2001),(1003,2002),(1004,2003);
INSERT INTO lesson(lesson_id,teacher_id,subject_id,lesson_date,start_time,duration,status,lesson_format)
SELECT id,t,s,dt::date,tm::time,d,COALESCE(CASE WHEN id%2=0 THEN status1 ELSE status2 END,'Запланировано'),COALESCE(fmt,'Очно')
FROM (VALUES (4001,1001,2001,'2026-12-03','10:00',60),(4002,1002,2001,'2026-12-03','10:00',61),(4003,1001,2001,'2026-12-02','09:00',59),(4004,1002,2002,'2026-12-02','11:00',60),(4005,1003,2002,'2026-12-01','12:00',75),(4006,1003,2002,'2026-12-04','12:00',30),(4007,1004,2003,'2026-12-01','13:00',60),(4008,1003,2001,'2026-12-05','12:00',90)) v(id,t,s,dt,tm,d) CROSS JOIN opts;
INSERT INTO attendance(student_id,lesson_id) VALUES (3001,4001),(3002,4001),(3001,4003),(3003,4002),(3004,4002),(3001,4004),(3001,4005),(3001,4006),(3002,4006),(3003,4008);
\o /tmp/candidate.out
\i /submission/query.sql
\o
ROLLBACK;
SYNTHETIC
cat >/tmp/expected.out <<'EXPECTED'
4005|2026-12-01|12:00:00|75|T3|S2
4007|2026-12-01|13:00:00|60|T4|S3
4004|2026-12-02|11:00:00|60|T2|S2
4001|2026-12-03|10:00:00|60|T1|S1
4002|2026-12-03|10:00:00|61|T2|S1
4008|2026-12-05|12:00:00|90|T3|S1
EXPECTED
if psql -X -qAt -F '|' -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -f /tmp/fixture.sql >/tmp/synthetic.log 2>/tmp/synthetic.err; then
 if cmp -s /tmp/candidate.out /tmp/expected.out; then echo 'SYNTHETIC EXPECTED MATCH'; else echo 'SYNTHETIC MISMATCH'; wc -l </tmp/candidate.out; fi
else echo 'SYNTHETIC SETUP OR QUERY FAILED'; grep -Eo ':[0-9]+: (ERROR|FATAL):[[:space:]]+[0-9A-Z]{5}' /tmp/synthetic.err | head -20 || true; fi

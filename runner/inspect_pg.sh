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

# Public artificial fixture. No real records or reference SQL are logged.
psql -X -q -v ON_ERROR_STOP=1 >/tmp/fixture.out 2>/tmp/fixture.err <<'SQL'
TRUNCATE TABLE attendance,report,excursion,visitor,guide,route;
INSERT INTO guide(guide_id,full_name,work_phone,hire_date) VALUES (101,'G1','0','2020-01-01');
INSERT INTO route(route_id,route_name,duration_minutes,description) VALUES (101,'R1',60,NULL),(102,'R2',60,NULL),(103,'R3',60,NULL),(104,'R4',60,NULL),(105,'R5',60,NULL);
INSERT INTO visitor(visitor_id,full_name,email,mobile_phone) SELECT i,'V'||i,'x'||i||'@example.org','0' FROM generate_series(101,106) i;
INSERT INTO excursion(excursion_no,guide_id,route_id,excursion_date,start_time,max_participants,status) VALUES
(101,101,101,'2026-01-02','09:00',20,'Проведена'),
(102,101,101,'2026-01-02','09:00',20,'Проведена'),
(103,101,102,'2026-01-01','10:00',20,'Проведена'),
(104,101,103,'2026-01-03','12:00',20,'Отменена'),
(105,101,103,'2026-01-02','08:00',20,'Проведена'),
(106,101,104,'2026-01-02','07:00',20,'Проведена'),
(107,101,105,'2026-01-02','06:00',20,'Проведена');
INSERT INTO attendance(visitor_id,excursion_no) VALUES
(101,101),(101,102),(101,104),(101,106),(102,101),(102,103),(103,103),(103,105),(104,105),(104,106),(106,104);
ALTER TABLE excursion ALTER COLUMN excursion_date DROP NOT NULL, ALTER COLUMN start_time DROP NOT NULL;
INSERT INTO excursion(excursion_no,guide_id,route_id,excursion_date,start_time,max_participants,status) VALUES (108,101,101,NULL,'13:00',20,'Проведена'),(109,101,101,'2026-01-04',NULL,20,'Проведена');
INSERT INTO attendance VALUES (105,108),(105,109);
SQL
if ! psql -X -qAt -F '|' -P null='__NULL__' -v ON_ERROR_STOP=1 -f /submission/query.sql >/tmp/synthetic.out 2>/tmp/synthetic.err; then echo 'SYNTHETIC QUERY FAILED'; exit 21; fi
cat >/tmp/expected <<'EXPECTED'
101|V101|102|2026-01-02|09:00:00|R1
102|V102|101|2026-01-02|09:00:00|R1
103|V103|105|2026-01-02|08:00:00|R3
104|V104|105|2026-01-02|08:00:00|R3
105|V105|__NULL__|__NULL__|__NULL__|__NULL__
106|V106|__NULL__|__NULL__|__NULL__|__NULL__
EXPECTED
if cmp -s /tmp/synthetic.out /tmp/expected; then echo 'SYNTHETIC EXACT MATCH'; else echo 'SYNTHETIC MISMATCH'; fi
wc -l /tmp/synthetic.out /tmp/expected
sha256sum /tmp/synthetic.out /tmp/expected

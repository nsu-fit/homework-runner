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

# Compare only fabricated fixtures. Never print submitted SQL or actual result rows.
if psql -X -A -F "$(printf '\t')" -P null=__NULL__ -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -f /submission/query.sql >/tmp/original.tsv 2>/tmp/original.err; then
  awk '/^\([0-9]+ rows?\)$/{print "ORIGINAL_RESULT_COUNT " substr($1,2)}' /tmp/original.tsv
else echo ORIGINAL_DIAGNOSTIC_FAILED; exit 13; fi
if ! psql -X -At -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate >/tmp/fixture.out 2>/tmp/fixture.err <<'FIXTURE'
SELECT 'ORIGINAL_EXPECTED_COUNTS '||count(*)||' 3 '||(SELECT count(*) FROM clients) FROM services WHERE price<=3000;
TRUNCATE appointments,clients,cosmetologists,services,cosmetologist_service,cabinets CASCADE;
INSERT INTO clients(id_client,full_name) OVERRIDING SYSTEM VALUE VALUES (901,'A'),(902,'B'),(903,'C'),(904,'D'),(905,'E');
INSERT INTO cosmetologists(id_cosmetologist,full_name) OVERRIDING SYSTEM VALUE VALUES (901,'A'),(902,'B'),(903,'C'),(904,'D'),(905,'E');
INSERT INTO services(id_service,name,price) OVERRIDING SYSTEM VALUE VALUES (901,'B',3000),(902,'A',3000),(903,'C',1000),(904,'D',3001);
INSERT INTO appointments(id_appointment,id_client,id_cosmetologist,appointment_datetime,amount) OVERRIDING SYSTEM VALUE VALUES (901,901,901,'2026-01-01 10:00',50),(902,901,901,'2026-01-01 11:00',50),(903,901,902,'2026-01-01 12:00',50),(904,901,902,'2026-01-01 13:00',50),(905,902,901,'2026-01-01 14:00',50),(906,902,903,'2026-01-01 15:00',200),(907,903,902,'2026-01-01 16:00',50),(908,903,904,'2026-01-01 17:00',100),(909,904,905,'2026-01-01 18:00',NULL);
FIXTURE
then echo FIXTURE_SETUP_FAILED; grep -Eo 'ERROR:[[:space:]]+[0-9A-Z]{5}' /tmp/fixture.err | head -10 || true; exit 14; fi
grep '^ORIGINAL_EXPECTED_COUNTS ' /tmp/fixture.out || true
if ! psql -X -A -F "$(printf '\t')" -P null=__NULL__ -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -f /submission/query.sql >/tmp/synthetic.tsv 2>/tmp/synthetic.err; then echo SYNTHETIC_QUERY_FAILED; grep -Eo ':[0-9]+: (ERROR|FATAL):[[:space:]]+[0-9A-Z]{5}' /tmp/synthetic.err | head -10 || true; exit 15; fi
cat >/tmp/expected <<'EXPECTED'
C 1000
A 3000
B 3000
---
C 200
A 150
B 150
---
A A 2
B A 1
C B 1
D E 1
E __NULL__ 0
EXPECTED
awk '
function norm(s, a,n,j,t) {
  gsub(/[[:space:]]+/, " ", s); sub(/^ /,"",s); sub(/ $/,"",s)
  n=split(s,a," "); t=""
  for(j=1;j<=n;j++){if(a[j]~/^-?[0-9]+\.[0-9]+$/){sub(/0+$/,"",a[j]);sub(/\.$/,"",a[j])} t=t (j>1?" ":"") a[j]}
  return t
}
FNR==NR {if ($0=="---") {eg++;next} ex[eg]=ex[eg] norm($0) "\n";en[eg]++;next}
!active && index($0,"\t") {active=1; next}
active && /^\([0-9]+ rows?\)$/ {
  printf "SYNTHETIC_RESULT %d rows=%d expected=%d exact=%s\n",g+1,count,en[g],(actual==ex[g]?"true":"false")
  if(actual!=ex[g]){bad=1; n=split(actual, ar, "\n"); for(k=1;k<n;k++){s=ar[k]; if(s ~ /^([A-E]|__NULL__|0|1|2|3|5|8|9|50|100|150|200|901|902|903|904|905|1000|3000)( ([A-E]|__NULL__|0|1|2|3|5|8|9|50|100|150|200|901|902|903|904|905|1000|3000))*$/) print "FIXTURE_TOKENS " s; else print "FIXTURE_ROW_REDACTED"}}
  active=0;actual="";count=0;g++;next
}
active {actual=actual norm($0) "\n";count++;next}
END{print "SYNTHETIC_GROUPS " g; if(g!=eg+1||bad)exit 1}
' /tmp/expected /tmp/synthetic.tsv

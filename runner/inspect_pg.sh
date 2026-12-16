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
SELECT 'ORIGINAL_EXPECTED_COUNTS '||count(*)||' 3' FROM products WHERE selling_price<=500 AND selling_price>cost_price;
SELECT 'ORIGINAL_Q3_ELIGIBLE '||count(*) FROM (SELECT c.courier_id,c.vehicle_type,avg(extract(epoch from (d.delivered_at-o.creation_time))/60) av FROM couriers c JOIN deliveries d USING(courier_id) JOIN orders o USING(order_id) WHERE o.status='delivered' AND d.delivered_at IS NOT NULL GROUP BY c.courier_id,c.vehicle_type) x WHERE av<(SELECT avg(extract(epoch from (d.delivered_at-o.creation_time))/60) FROM couriers c JOIN deliveries d USING(courier_id) JOIN orders o USING(order_id) WHERE o.status='delivered' AND d.delivered_at IS NOT NULL AND c.vehicle_type=x.vehicle_type);
TRUNCATE courier_actions,couriers,deliveries,order_items,orders,products,user_actions,users CASCADE;
INSERT INTO users(user_id,registration_date,city) OVERRIDING SYSTEM VALUE VALUES (901,'2025-01-01','X');
INSERT INTO couriers(courier_id,hire_date,vehicle_type,employment_status) OVERRIDING SYSTEM VALUE VALUES (901,'2025-01-01','bike','active'),(902,'2025-01-01','bike','active'),(903,'2025-01-01','bike','active'),(904,'2025-01-01','car','active'),(905,'2025-01-01','car','active'),(906,'2025-01-01','car','active');
INSERT INTO products(product_id,name,selling_price,cost_price) OVERRIDING SYSTEM VALUE VALUES (901,'B',500,200),(902,'A',400,100),(903,'C',501,100),(904,'D',300,300),(905,'E',100,150),(906,'F',450,100);
INSERT INTO orders(order_id,user_id,creation_time,status,delivery_fee,discount_amount) OVERRIDING SYSTEM VALUE SELECT i,901,'2026-01-01 10:00',CASE WHEN i=909 THEN 'cancelled' WHEN i=910 THEN 'confirmed' ELSE 'delivered' END,20,10 FROM generate_series(901,910) AS i;
INSERT INTO deliveries(delivery_id,order_id,courier_id,courier_payment,other_delivery_cost,delivery_status,delivered_at) OVERRIDING SYSTEM VALUE VALUES (901,901,901,1,1,'delivered','2026-01-01 10:10'),(902,902,901,1,1,'delivered','2026-01-01 10:10'),(903,903,902,1,1,'delivered','2026-01-01 10:25'),(904,904,903,1,1,'delivered','2026-01-01 10:40'),(905,905,903,1,1,'delivered','2026-01-01 10:40'),(906,906,903,1,1,'delivered','2026-01-01 10:40'),(907,907,904,1,1,'delivered','2026-01-01 10:20'),(908,908,905,1,1,'delivered','2026-01-01 10:30'),(909,909,901,1,1,'cancelled',NULL),(910,910,902,1,1,'assigned',NULL);
INSERT INTO order_items VALUES (901,901,2,100,50),(902,901,1,150,50),(903,902,4,100,50),(904,903,3,200,100),(905,904,1,200,100),(906,904,1,100,100),(907,906,1,100,100),(908,906,1,100,100),(909,905,20,500,0),(910,905,20,500,0);
FIXTURE
then echo FIXTURE_SETUP_FAILED; grep -Eo 'ERROR:[[:space:]]+[0-9A-Z]{5}' /tmp/fixture.err | head -10 || true; exit 14; fi
grep -E '^ORIGINAL_(EXPECTED_COUNTS|Q3_ELIGIBLE) ' /tmp/fixture.out || true
if ! psql -X -A -F "$(printf '\t')" -P null=__NULL__ -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -f /submission/query.sql >/tmp/synthetic.tsv 2>/tmp/synthetic.err; then echo SYNTHETIC_QUERY_FAILED; grep -Eo ':[0-9]+: (ERROR|FATAL):[[:space:]]+[0-9A-Z]{5}' /tmp/synthetic.err | head -10 || true; exit 15; fi
cat >/tmp/expected <<'EXPECTED'
F 450 100 350
A 400 100 300
B 500 200 300
---
C 300
B 200
A 200
---
901 bike 2 10 27.5
902 bike 1 25 27.5
904 car 1 20 25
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
  if(actual!=ex[g])bad=1
  active=0;actual="";count=0;g++;next
}
active {actual=actual norm($0) "\n";count++;next}
END{print "SYNTHETIC_GROUPS " g; if(g!=eg+1||bad)exit 1}
' /tmp/expected /tmp/synthetic.tsv

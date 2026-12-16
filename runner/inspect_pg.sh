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
SELECT 'ORIGINAL_EXPECTED_COUNTS '||count(*)||' 3 '||(SELECT count(*) FROM genre) FROM book JOIN storage_book USING(book_id) WHERE retail_price<=1000 AND quantity>0;
TRUNCATE author,authorship,book,book_genre,customer,genre,order_item,orders,publisher,seller,storage_book CASCADE;
INSERT INTO publisher(publisher_id,publisher_name) OVERRIDING SYSTEM VALUE VALUES (901,'Pub');
INSERT INTO seller(seller_id,first_name,last_name) OVERRIDING SYSTEM VALUE VALUES (901,'X','X');
INSERT INTO book(book_id,title,retail_price,publisher_id) OVERRIDING SYSTEM VALUE VALUES (901,'A',1000,901),(902,'B',999.5,901),(903,'C',1000,901),(904,'D',1001,901),(905,'E',1000,901);
INSERT INTO storage_book VALUES (901,1),(902,2),(903,0),(904,4),(905,5);
INSERT INTO customer(customer_id,first_name,last_name,middle_name) OVERRIDING SYSTEM VALUE VALUES (901,'A','A','A'),(902,'B','B','B'),(903,'C','C','C'),(904,'D','D','D'),(905,'E','E','E');
INSERT INTO orders(order_id,order_date,status,customer_id,seller_id) OVERRIDING SYSTEM VALUE VALUES (901,'2026-01-01','Выполнен',901,901),(902,'2026-01-01','Отменён',902,901),(903,'2026-01-01','В обработке',903,901),(904,'2026-01-01','Ожидает оплаты',904,901);
INSERT INTO order_item VALUES (901,901,2,60),(902,902,2,60),(903,904,4,50),(904,905,2,50);
INSERT INTO genre(genre_id,genre_name) OVERRIDING SYSTEM VALUE VALUES (901,'G1'),(902,'G2'),(903,'G3'),(904,'G4');
INSERT INTO book_genre VALUES (901,901),(902,901),(904,902),(905,902),(903,903);
FIXTURE
then echo FIXTURE_SETUP_FAILED; grep -Eo 'ERROR:[[:space:]]+[0-9A-Z]{5}' /tmp/fixture.err | head -10 || true; exit 14; fi
grep '^ORIGINAL_EXPECTED_COUNTS ' /tmp/fixture.out || true
if ! psql -X -A -F "$(printf '\t')" -P null=__NULL__ -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -f /submission/query.sql >/tmp/synthetic.tsv 2>/tmp/synthetic.err; then echo SYNTHETIC_QUERY_FAILED; grep -Eo ':[0-9]+: (ERROR|FATAL):[[:space:]]+[0-9A-Z]{5}' /tmp/synthetic.err | head -10 || true; exit 15; fi
cat >/tmp/expected <<'EXPECTED'
902 B Pub 999.5 2
901 A Pub 1000 1
905 E Pub 1000 5
---
903 C C C 200
901 A A A 120
902 B B B 120
---
901 G1 901 A 2
902 G2 904 D 4
903 G3 __NULL__ __NULL__ 0
904 G4 __NULL__ __NULL__ 0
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

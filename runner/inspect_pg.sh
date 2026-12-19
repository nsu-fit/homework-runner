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

if test -f /submission/part1.sql; then
  verify_parts() {
    local label="$1"
    for i in 1 2 3; do
      if psql -X -q -At -F '|' -P null=NULL -v ON_ERROR_STOP=1 -v VERBOSITY=sqlstate -f "/submission/part$i.sql" >"/tmp/part$i.out" 2>"/tmp/part$i.err"; then
        echo "$label QUERY$i OK rows=$(wc -l <"/tmp/part$i.out") sha256=$(sha256sum "/tmp/part$i.out" | cut -d' ' -f1)"
      else
        echo "$label QUERY$i FAILED"; grep -Eo ':[0-9]+: (ERROR|FATAL):[[:space:]]+[0-9A-Z]{5}' "/tmp/part$i.err" || true
        return 1
      fi
    done
  }
  verify_parts ORIGINAL || exit 20
  run_file INDEXES /submission/part4.sql || exit 21
  verify_parts INDEXED || exit 22
  if test -f /submission/synthetic.sql; then
    run_file SYNTHETIC /submission/synthetic.sql || exit 23
    verify_parts SYNTHETIC || exit 24
  fi
fi

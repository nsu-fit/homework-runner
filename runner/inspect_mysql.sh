set -eu
export HOME=/tmp
unset MYSQL_PWD
mkdir -p /tmp/db
mysqld --no-defaults --initialize-insecure --datadir=/tmp/db --log-error=/tmp/init.log --secure-file-priv=NULL --skip-log-bin >/tmp/init.out 2>&1 || { echo "INFRA mysql initialize failed"; exit 80; }
mysqld --no-defaults --datadir=/tmp/db --socket=/tmp/mysql.sock --pid-file=/tmp/mysql.pid --skip-networking --secure-file-priv=NULL --local-infile=0 --skip-log-bin --mysqlx=OFF --log-error=/tmp/server.log --innodb-buffer-pool-size=64M --max-connections=10 >/tmp/server.out 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
root_mysql() { mysql --no-defaults --protocol=socket --socket=/tmp/mysql.sock --user=root --default-character-set=utf8mb4 --batch --skip-column-names --binary-mode --local-infile=0 "$@"; }
for i in $(seq 1 50); do
  if root_mysql -e 'SELECT 1' >/dev/null 2>&1; then break; fi
  sleep 1
done
root_mysql -e 'SELECT VERSION(); CREATE DATABASE homework CHARACTER SET utf8mb4; CREATE USER grader@localhost; GRANT ALL PRIVILEGES ON homework.* TO grader@localhost;' 2>/tmp/setup.err || { echo "INFRA mysql setup failed"; exit 81; }
student_mysql() { mysql --no-defaults --protocol=socket --socket=/tmp/mysql.sock --user=grader --database=homework --default-character-set=utf8mb4 --batch --skip-column-names --binary-mode --local-infile=0 "$@"; }
run_file() {
  local stage="$1" file="$2"
  if student_mysql < "$file" > /tmp/"$stage".out 2>/tmp/"$stage".err; then
    echo "$stage OK"
  else
    echo "$stage FAILED"
    grep -Eo 'ERROR [0-9]+ \([0-9A-Z]{5}\)( at line [0-9]+)?' /tmp/"$stage".err | head -20 || true
    return 1
  fi
}
run_file SCHEMA /submission/schema.sql || exit 10
# Restrict catalog output to metadata; no actual row values.
root_mysql <<'SQL'
SELECT CONCAT('COLUMN ',JSON_OBJECT('table',TABLE_NAME,'name',COLUMN_NAME,'type',COLUMN_TYPE,'nullable',IS_NULLABLE,'extra',EXTRA)) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='homework' ORDER BY TABLE_NAME,ORDINAL_POSITION LIMIT 1000;
SELECT CONCAT('CONSTRAINT ',JSON_OBJECT('table',t.TABLE_NAME,'type',t.CONSTRAINT_TYPE,'name',t.CONSTRAINT_NAME,'column',k.COLUMN_NAME,'ref_table',k.REFERENCED_TABLE_NAME,'ref_column',k.REFERENCED_COLUMN_NAME)) FROM information_schema.TABLE_CONSTRAINTS t LEFT JOIN information_schema.KEY_COLUMN_USAGE k ON t.CONSTRAINT_SCHEMA=k.CONSTRAINT_SCHEMA AND t.TABLE_NAME=k.TABLE_NAME AND t.CONSTRAINT_NAME=k.CONSTRAINT_NAME WHERE t.TABLE_SCHEMA='homework' ORDER BY t.TABLE_NAME,t.CONSTRAINT_NAME,k.ORDINAL_POSITION LIMIT 1000;
SELECT CONCAT('CHECK ',JSON_OBJECT('name',CONSTRAINT_NAME,'clause',CHECK_CLAUSE)) FROM information_schema.CHECK_CONSTRAINTS WHERE CONSTRAINT_SCHEMA='homework' LIMIT 150;
SQL
# Use only strictly validated ASCII identifiers in generated count statements.
root_mysql -e "SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA='homework' AND TABLE_TYPE='BASE TABLE' ORDER BY TABLE_NAME LIMIT 150" >/tmp/tables
while IFS= read -r tbl; do
  case "$tbl" in ''|*[!a-zA-Z0-9_]*) echo 'Unsupported table identifier for counts'; continue;; esac
  student_mysql -e "SELECT CONCAT('ROWS $tbl ',COUNT(*)) FROM \`$tbl\`;" 2>/tmp/count.err || { echo 'COUNT FAILED'; exit 13; }
done </tmp/tables
if test -s /submission/query.sql; then
 run_file QUERY /submission/query.sql || exit 11
 awk -F '\t' 'BEGIN{stage=1} stage==1&&NF!=4{stage=2} stage==2&&NF==5{stage=3} stage==3&&NF!=5{stage=4} stage<=3{n[stage]++} END{for(i=1;i<=3;i++)print "Original rows q" i, n[i]+0}' /tmp/QUERY.out
fi
if test -f /submission/reference.sql; then
  run_file REFERENCE /submission/reference.sql || exit 12
  head -c 10000 /tmp/REFERENCE.out
fi

# Test data replaces all original rows, never print the original query results.
if test -f /submission/reference.sql; then
 echo "SYNTHETIC RESULTS"
 student_mysql < /submission/query.sql >/tmp/synthetic.out 2>/tmp/synthetic.err || { echo "SYNTHETIC FAILED"; exit 13; }
 head -c 10000 /tmp/synthetic.out
fi

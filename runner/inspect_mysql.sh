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
if test -s /submission/query.sql; then run_file QUERY /submission/query.sql || exit 11; fi
if test -f /submission/reference.sql; then
  run_file REFERENCE /submission/reference.sql || exit 12
  head -c 10000 /tmp/REFERENCE.out
fi

# Check result shape without exposing original records.
awk -F '\t' '{n[NF]++} END {for(k in n) print "ORIGINAL_COLUMNS",k,"ROWS",n[k]}' /tmp/QUERY.out
# Fully synthetic, disposable data. No original data are printed.
student_mysql <<'SQL' >/tmp/fixture.out 2>/tmp/fixture.err
DELETE FROM booking; DELETE FROM wedding; DELETE FROM service; DELETE FROM contractor; DELETE FROM venue; DELETE FROM client; DELETE FROM organizer;
INSERT INTO client(client_id,full_name,phone,email) VALUES (1,'Synthetic Client','100','synthetic@example.invalid');
INSERT INTO organizer(organizer_id,full_name,phone,price) VALUES (1,'Synthetic Organizer','200',10);
INSERT INTO venue(venue_id,name,address,capacity,rental_price) VALUES (1,'Beta','B',100,200),(2,'Alpha','A',120,200),(3,'Alpha','C',130,200),(4,'Small','D',99,10),(5,'Empty','E',150,100);
INSERT INTO contractor(contractor_id,name,phone) VALUES (1,'C1','301'),(2,'C2','302'),(3,'C3','303'),(4,'C4','304'),(5,'C5','305');
INSERT INTO service(service_id,contractor_id,name,unit,cost_price) VALUES (1,1,'S1','u',1),(2,2,'S2','u',1),(3,3,'S3','u',1),(4,4,'S4','u',1),(5,5,'S5','u',1);
INSERT INTO wedding(wedding_id,client_id,organizer_id,venue_id,wedding_date,budget,guest_count) VALUES (10,1,1,1,'2026-01-10',1000,90),(11,1,1,1,'2026-01-11',1000,90),(12,1,1,2,'2026-01-12',1000,80),(13,1,1,3,'2026-01-13',1000,40),(14,1,1,3,'2026-01-14',1000,100);
INSERT INTO booking(wedding_id,service_id,quantity,unit_price,booking_status) VALUES (10,1,2,25,'Выполнена'),(10,2,1,50,'Выполнена'),(10,3,3,10,'Выполнена'),(10,4,1,20,'Выполнена'),(10,5,1,999,'Подтверждена'),(11,1,1,999,'Отменена');
SQL
echo FIXTURE_OK
run_file SYNTHETIC /submission/query.sql || exit 14
awk -F '\t' '{n[NF]++} END {for(k in n) print "SYNTHETIC_COLUMNS",k,"ROWS",n[k]}' /tmp/SYNTHETIC.out
cat >/tmp/expected <<'EOF'
Empty	E	150	100.00
Alpha	A	120	200.00
Alpha	C	130	200.00
Beta	B	100	200.00
C1	50.00
C2	50.00
C3	30.00
Alpha	A	12	2026-01-12	80
Alpha	C	14	2026-01-14	100
Beta	B	10	2026-01-10	90
Empty	E	NULL	NULL	0
Small	D	NULL	NULL	0
EOF
for n in 4 2 5; do
  awk -F '\t' -v n="$n" 'NF==n' /tmp/expected >/tmp/expected_n
  awk -F '\t' -v n="$n" 'NF==n' /tmp/SYNTHETIC.out >/tmp/actual_n
  if cmp -s /tmp/expected_n /tmp/actual_n; then echo "RESULT_${n}_PASS"; else echo "RESULT_${n}_DIFFERENT"; fi
done
if cmp -s /tmp/expected /tmp/SYNTHETIC.out; then echo ALL_SYNTHETIC_PASS; fi
# Count statement categories without revealing text.
grep -Eic '^[[:space:]]*create[[:space:]]+(unique[[:space:]]+)?index' /submission/query.sql || true

# Only expose ordinal IDs for known synthetic tokens, not arbitrary fields.
awk -F '\t' '
BEGIN {split("Empty E 150 100.00 Alpha A 120 200.00 C 130 Beta B 100 C1 50.00 C2 C3 30.00 12 2026-01-12 80 14 2026-01-14 10 2026-01-10 90 NULL 0 Small D C4 C5 20.00",a," "); for(i in a)ok[a[i]]=1}
{ s=""; for(i=1;i<=NF;i++){v=$i; if(v in ok)s=s " [" v "]";else if(v ~ /^[0-9]+[.]0+$/ && (int(v) in ok))s=s " [" int(v) "]";else s=s " [OTHER]"} print "SYNTHETIC_KNOWN",s }
' /tmp/SYNTHETIC.out

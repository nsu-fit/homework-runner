import sqlite3, pathlib, json, time, sys, re
print("SQLite", sqlite3.sqlite_version, flush=True)
if not sqlite3.sqlite_version.startswith("3.46."):
    print("INFRA expected SQLite 3.46.x"); sys.exit(80)
db=sqlite3.connect(":memory:")
db.execute("PRAGMA foreign_keys=ON")
db.enable_load_extension(False)
deadline=time.monotonic()+80
db.set_progress_handler(lambda: int(time.monotonic()>deadline),1000)
def authorize(action,a,b,c,d):
    if action in (sqlite3.SQLITE_ATTACH,sqlite3.SQLITE_DETACH):
        return sqlite3.SQLITE_DENY
    if action==sqlite3.SQLITE_FUNCTION and (b or "").lower() in ("load_extension","readfile","writefile"):
        return sqlite3.SQLITE_DENY
    return sqlite3.SQLITE_OK
db.set_authorizer(authorize)
def run(stage,path):
    try:
        db.executescript(pathlib.Path(path).read_text(encoding="utf-8-sig"))
    except sqlite3.Error as ex:
        print(stage,"FAILED",getattr(ex,"sqlite_errorname","SQLITE_ERROR"),flush=True); sys.exit(10)
    print(stage,"OK",flush=True)
run("SCHEMA","/submission/schema.sql")
def quote(s): return '"' + s.replace('"','""') + '"'
tables=db.execute("select name from sqlite_master where type='table' and name not like 'sqlite_%' order by name limit 150").fetchall()
for (t,) in tables:
    if not re.fullmatch(r"[\w ]{1,100}",t):
        print("Unsupported table identifier"); continue
    q=quote(t)
    info=db.execute("pragma table_info("+q+")").fetchall()
    cols=[{"name":r[1],"type":r[2],"notnull":r[3],"pk":r[5]} for r in info]
    fks=db.execute("pragma foreign_key_list("+q+")").fetchall()
    indexes=db.execute("pragma index_list("+q+")").fetchall()
    unique=[{"name":r[1],"columns":[x[2] for x in db.execute("pragma index_info("+quote(r[1])+")")]} for r in indexes if r[2]]
    count=db.execute("select count(*) from "+q).fetchone()[0]
    print("TABLE",json.dumps({"name":t,"columns":cols,"foreign_keys":fks,"unique":unique,"rows":count},ensure_ascii=True),flush=True)
print("FK_VIOLATIONS",sum(1 for _ in db.execute("pragma foreign_key_check")),flush=True)
if pathlib.Path("/submission/query.sql").stat().st_size: run("QUERY","/submission/query.sql")
if pathlib.Path("/submission/reference.sql").exists():
    sql=pathlib.Path("/submission/reference.sql").read_text()
    for stmt in sql.split(";"):
        if stmt.strip():
            rows=db.execute(stmt).fetchmany(100)
            if all(all(isinstance(x,(int,float,type(None))) for x in row) for row in rows):
                print("REFERENCE",json.dumps(rows))
            else: print("REFERENCE nonnumeric output suppressed")

# For SELECT-only query panels, log only count and digest of ordered results.
import hashlib
def result_check(label):
    for i, stmt in enumerate(pathlib.Path("/submission/query.sql").read_text().split(";")):
        if not stmt.strip(): continue
        rows=db.execute(stmt).fetchmany(1000)
        print("RESULT",label,i+1,len(rows),hashlib.sha256(json.dumps(rows,ensure_ascii=True).encode()).hexdigest(),flush=True)
result_check("baseline")
# Synthetic fixtures test inclusive bound, equal sums and no bookings.
db.executescript("""
INSERT INTO tour VALUES (99001,'Synthetic A','X','2027-01-01','2027-01-02',100000),(99002,'Synthetic B','X','2027-01-01','2027-01-02',100001);
INSERT INTO manager (manager_id,last_name,first_name) VALUES (99001,'Synthetic','Empty'),(99002,'Synthetic','Tie');
INSERT INTO client (client_id,last_name,first_name,manager_id) VALUES (99001,'Synthetic','One',99002),(99002,'Synthetic','Two',99002);
INSERT INTO booking (booking_id,booking_date,tourists_count,total_price,status,client_id,tour_id) VALUES (99001,'2026-01-01',5,9000000,'synthetic',99001,99001),(99002,'2026-01-01',5,9000000,'synthetic',99002,99001);
""")
result_check("synthetic")

import json, os, re, subprocess, tempfile
from pathlib import Path
from fetch_db_fiddle import fetch_revision

root = Path.cwd()
req = json.loads((root / "sql-request.json").read_text())
with tempfile.TemporaryDirectory() as d:
    src = Path(d) / "src"
    src.mkdir(mode=0o755)
    if "fiddle_url" in req:
        meta, schema, query = fetch_revision(req["fiddle_url"])
    else:
        repo, sha, path = (req[k] for k in ("repository", "commit", "path"))
        if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo) or not re.fullmatch(r"(?:[a-f0-9]{40}|[a-f0-9]{64})", sha):
            raise ValueError("Invalid repository or revision")
        if not re.fullmatch(r"[A-Za-z0-9_./-]+", path) or ".." in Path(path).parts or path.startswith("/"):
            raise ValueError("Invalid SQL path")
        git = Path(d) / "git"
        subprocess.run(["git","init","--object-format="+("sha256" if len(sha)==64 else "sha1"),str(git)],check=True)
        subprocess.run(["git","-C",str(git),"fetch","--depth=1","https://github.com/"+repo+".git",sha],check=True)
        assert subprocess.check_output(["git","-C",str(git),"rev-parse","FETCH_HEAD"],text=True).strip()==sha
        schema = subprocess.check_output(["git","-C",str(git),"show",sha+":"+path]).decode("utf-8")
        query = ""
        meta = {"repository":repo,"commit":sha,"path":path,"engine":"pgsql","engine_version":str(req["engine_version"])}
    if (meta["engine"], meta["engine_version"]) not in {("pgsql","18"),("mysql","9"),("sqlite","3.46")}:
        raise ValueError("Unsupported database engine/version: "+str(meta["engine"])+" "+str(meta["engine_version"]))
    if len(schema.encode())+len(query.encode())>2_000_000:
        raise ValueError("SQL exceeds size limit")
    print(json.dumps(meta,ensure_ascii=True),flush=True)
    if not schema.strip() and re.match(r"\s*CREATE\s+TABLE", query, re.I):
        print("DDL and population were submitted in query panel; execute unchanged as one schema script", flush=True)
        schema, query = query, ""
    (src/"schema.sql").write_text(schema,encoding="utf-8")
    (src/"query.sql").write_text(query,encoding="utf-8")
    # Optional independent instructor SQL, never taken from the submission.
    ref = root/"checks"/"reference.sql"
    if ref.exists():
        (src/"reference.sql").write_bytes(ref.read_bytes())
    # The host never evaluates SQL. No network, credentials, Docker socket or writable host mounts.
    cmd = ["docker","run","--name","isolated-sql","--rm","--network=none","--cap-drop=ALL",
           "--security-opt=no-new-privileges","--memory=2g","--cpus=2","--pids-limit=256",
           "--read-only","--tmpfs","/tmp:rw,exec,size=1g,mode=1777","--tmpfs","/var/lib/postgresql:rw,size=64m",
           "--user","postgres","-e","HOME=/tmp","-v",str(src)+":/submission:ro",
           "-v",str(root/"runner"/"inspect_pg.sh")+":/inspect_pg.sh:ro",
           "--entrypoint","/bin/bash","postgres:18","/inspect_pg.sh"]
    if meta["engine"] == "mysql":
        cmd = ["docker","run","--name","isolated-sql","--rm","--network=none","--cap-drop=ALL",
               "--security-opt=no-new-privileges","--memory=2g","--cpus=2","--pids-limit=256",
               "--read-only","--tmpfs","/tmp:rw,exec,size=1g,mode=1777","--tmpfs","/var/lib/mysql:rw,size=64m,mode=1777",
               "--user","mysql","-e","HOME=/tmp","-v",str(src)+":/submission:ro",
               "-v",str(root/"runner"/"inspect_mysql.sh")+":/inspect_mysql.sh:ro",
               "--entrypoint","/bin/bash","mysql:9","/inspect_mysql.sh"]
    if meta["engine"] == "sqlite":
        cmd = ["docker","run","--name","isolated-sql","--rm","--network=none","--cap-drop=ALL",
               "--security-opt=no-new-privileges","--memory=2g","--cpus=2","--pids-limit=64",
               "--read-only","--tmpfs","/tmp:rw,size=512m,mode=1777","--user","65534:65534",
               "-e","HOME=/tmp","-v",str(src)+":/submission:ro",
               "-v",str(root/"runner"/"inspect_sqlite.py")+":/inspect_sqlite.py:ro",
               "--entrypoint","python","python:3.13-slim-trixie","-I","/inspect_sqlite.py"]
    try:
        # Keep student rows and raw error messages out of public logs.
        p = subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=240)
        print(p.stdout[:300_000].decode(errors="replace").replace("::",": :"),end="",flush=True)
        print(json.dumps({"container_exit":p.returncode}),flush=True)
        raise SystemExit(p.returncode)
    finally:
        subprocess.run(["docker","rm","-f","isolated-sql"],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)

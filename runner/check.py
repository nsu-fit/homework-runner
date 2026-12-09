import json, pathlib, re, subprocess, tempfile, os
root = pathlib.Path.cwd()
if not (root / "request.json").exists():
    print("No request yet")
    raise SystemExit(0)
req = json.loads((root / "request.json").read_text())
repo, sha, profile = (req[k] for k in ("repository", "commit", "profile"))
assert re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo)
assert re.fullmatch(r"(?:[0-9a-f]{40}|[0-9a-f]{64})", sha)
assert profile in {"clojure", "formal", "nusmv", "java", "haskell", "typescript", "go", "python"}
with tempfile.TemporaryDirectory() as tmp:
    src = pathlib.Path(tmp) / "src"
    subprocess.run(["git", "init", "--object-format="+("sha256" if len(sha)==64 else "sha1"), str(src)], check=True)
    subprocess.run(["git", "-C", str(src), "fetch", "--depth=1", "https://github.com/"+repo+".git", sha], check=True)
    subprocess.run(["git", "-C", str(src), "checkout", "--detach", "FETCH_HEAD"], check=True)
    assert subprocess.check_output(["git", "-C", str(src), "rev-parse", "HEAD"], text=True).strip() == sha
    subprocess.run(["docker", "build", "-t", "homework-check", "-f", str(root/"environments"/profile/"Dockerfile"), str(root/"environments"/profile)], check=True)
    cmd = ["docker", "run", "--name", "isolated-homework", "--rm", "--network=none", "--cap-drop=ALL", "--security-opt=no-new-privileges", "--memory=2g", "--cpus=2", "--pids-limit=256", "--read-only", "--tmpfs", "/tmp:rw,exec,size=512m", "--tmpfs", "/work:rw,exec,size=1g,mode=1777", "--user", "65534:65534", "-e", "HOME=/tmp", "-v", str(src)+":/submission:ro", "-v", str(root/"checks")+":/checks:ro", "-w", "/work", "homework-check", "sh", "-c", "cp -R /submission/. /work/ && sh /checks/run.sh"]
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    try:
        # Bound log size and time; workflow timeout is an additional backstop.
        import selectors, time
        sel = selectors.DefaultSelector()
        sel.register(p.stdout, selectors.EVENT_READ)
        deadline = time.monotonic()+300
        total = 0
        while True:
            if time.monotonic() > deadline:
                raise RuntimeError("execution timeout")
            if not sel.select(1):
                continue
            data = os.read(p.stdout.fileno(), 8192)
            if not data:
                break
            total += len(data)
            if total > 2_000_000:
                raise RuntimeError("output limit")
            print(data.decode(errors="replace").replace("::", ": :"), end="", flush=True)
        code = p.wait(timeout=5)
        print(json.dumps({"commit":sha,"exit_code":code}))
        raise SystemExit(code)
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()
        subprocess.run(["docker", "rm", "-f", "isolated-homework"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

"""Fetch one public, explicitly versioned DB Fiddle revision. Never execute SQL."""
import argparse
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import urlsplit, urlencode
from urllib.request import Request, urlopen, HTTPRedirectHandler, build_opener

MAX_BYTES = 2_000_000
API = "https://prod-api.db-fiddle.com/v1/revisions"

class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise ValueError("Unexpected API redirect")

def fetch_revision(url):
    u = urlsplit(url)
    m = re.fullmatch(r"/f/([A-Za-z0-9]{1,64})/([0-9]{1,9})/?", u.path)
    if u.scheme != "https" or u.netloc not in {"www.db-fiddle.com", "db-fiddle.com"} or not m or u.query or u.fragment:
        raise ValueError("Expected https://www.db-fiddle.com/f/<id>/<revision>")
    fiddle, rev = m.group(1), int(m.group(2))
    req = Request(API + "?" + urlencode({"fiddle": fiddle, "include": "fiddle", "revisionNum": rev}),
                  headers={"Accept": "application/json", "Origin": "https://www.db-fiddle.com", "User-Agent": "homework-runner/1.0"})
    with build_opener(NoRedirect()).open(req, timeout=20) as response:
        raw = response.read(MAX_BYTES + 1)
        if response.headers.get_content_type() != "application/json" or len(raw) > MAX_BYTES:
            raise ValueError("Unexpected API response type or size")
    items = json.loads(raw)["data"]
    if not isinstance(items, list) or len(items) != 1:
        raise ValueError("Expected exactly one revision")
    item = items[0]
    a = item["attributes"]
    if a["revisionNum"] != rev or item["relationships"]["fiddle"]["data"]["id"] != fiddle:
        raise ValueError("Revision identity mismatch")
    if a.get("private") is not False:
        raise ValueError("Not a public revision")
    c = a["content"]
    schema, query = c.get("schema", ""), c.get("query", "")
    if not all(isinstance(s, str) for s in (schema, query, a["engine"], a["engineVersion"])):
        raise ValueError("Unexpected field type")
    meta = {"source": url, "fiddle": fiddle, "revision": rev, "engine": a["engine"], "engine_version": a["engineVersion"]}
    for name, value in (("schema", schema), ("query", query)):
        meta[name + "_sha256"] = hashlib.sha256(value.encode("utf-8")).hexdigest()
        meta[name + "_characters"] = len(value)
    return meta, schema, query

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("url")
    p.add_argument("--out", type=Path, required=True)
    args = p.parse_args()
    meta, schema, query = fetch_revision(args.url)
    args.out.mkdir(parents=True, exist_ok=False)
    (args.out / "schema.sql").write_bytes(schema.encode("utf-8"))
    (args.out / "query.sql").write_bytes(query.encode("utf-8"))
    (args.out / "metadata.json").write_text(json.dumps(meta, ensure_ascii=True, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(meta, ensure_ascii=True))

if __name__ == "__main__":
    main()

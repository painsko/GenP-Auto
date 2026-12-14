import json, urllib.request, urllib.parse

def fetch(url, headers=None):
    h = {"User-Agent": "Mozilla/5.0"}
    if headers: h.update(headers)
    req = urllib.request.Request(url, headers=h)
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read().decode("utf-8", "replace")

for q in ["AccAds=68008B40148985CCFEFFFF85C0", "PimCore1_v26", "GenP v4.2.2"]:
    for base in ["https://grep.app/api/search?q=" + urllib.parse.quote(q)]:
        try:
            txt = fetch(base, {"Accept": "application/json"})
            data = json.loads(txt)
            print("QUERY", q, "total", data.get("hits", {}).get("total"))
            for hit in data.get("hits", {}).get("hits", [])[:10]:
                print("  ", hit.get("repo"), hit.get("branch"), hit.get("path"))
        except Exception as e:
            print("ERR", q, type(e).__name__, str(e)[:200])

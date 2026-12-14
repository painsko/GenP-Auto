import urllib.request, sys

tests = [
    "https://www.autoitscript.com/autoit3/files/archive/autoit/autoit-v3.3.16.1.zip",
    "https://www.autoitscript.com/autoit3/files/archive/autoit/autoit-v3.3.16.0.zip",
    "https://www.autoitscript.com/site/autoit/downloads/",
    "https://raw.githubusercontent.com/AutoItConsulting/autoit/master/README.md",
    "https://github.com/AutoItConsulting/autoit",
]
for u in tests:
    for method in ("HEAD",):
        try:
            req = urllib.request.Request(u, method=method, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=20) as r:
                print("OK", u, r.status, r.headers.get("content-length"))
        except Exception as e:
            print("ERR", u, type(e).__name__, str(e)[:300])

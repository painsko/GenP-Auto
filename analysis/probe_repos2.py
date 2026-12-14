import urllib.request, os, zipfile, io

UA = {"User-Agent": "Mozilla/5.0"}
def try_read(url):
    try:
        req = urllib.request.Request(url, headers=UA)
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.read()
    except Exception as e:
        print("ERR", url, type(e).__name__, str(e)[:100])
        return None

for repo in ["AbdulHai-sudo/GenP-By-Abdul-Hai", "qweweqwq/adobe-patch-audit", "Cur10s1tyByt3/GenP"]:
    for branch in ["main", "master"]:
        for name in ["README.md", "readme.md", "config.ini", "GenP/config.ini"]:
            u = f"https://raw.githubusercontent.com/{repo}/{branch}/{name}"
            data = try_read(u)
            if data is not None:
                print("== README/FILE", repo, branch, name, len(data))
                if name.lower().startswith("readme"):
                    print(data.decode("utf-8", "replace")[:2000])
                else:
                    print(data[:300])
                break
        # probe zip archive existence
        for kind in ["heads", "tags"]:
            pass

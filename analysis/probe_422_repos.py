import json, urllib.request

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()

for repo in ["blueespirit/GenP-4.2.2", "klonicaa/GenP-4.2.2"]:
    try:
        info = json.loads(get(f"https://api.github.com/repos/{repo}"))
        br = info.get("default_branch", "main")
        print("REPO", repo, "branch", br, "size", info.get("size"))
        tree = json.loads(get(f"https://api.github.com/repos/{repo}/git/trees/{br}?recursive=1"))
        for t in tree.get("tree", [])[:200]:
            print(" ", t["type"], t.get("size", ""), t["path"])
        rel = json.loads(get(f"https://api.github.com/repos/{repo}/releases?per_page=5"))
        print(" releases:", [(r.get("tag_name"), [(a.get("name"), a.get("size")) for a in r.get("assets", [])]) for r in rel])
    except Exception as e:
        print("ERR", repo, type(e).__name__, str(e)[:300])

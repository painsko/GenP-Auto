import json, urllib.request

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()

repo = "TheMythologist/GenP"
for ref in ["main"]:
    try:
        tree = json.loads(get(f"https://api.github.com/repos/{repo}/git/trees/{ref}?recursive=1"))
        for t in tree.get("tree", []):
            p = t["path"]
            print(t["type"], t.get("size", ""), p)
    except Exception as e:
        print("ERR tree", e)

print("---- commits ----")
try:
    commits = json.loads(get(f"https://api.github.com/repos/{repo}/commits?per_page=10"))
    for c in commits:
        print(c["sha"][:10], c["commit"]["committer"]["date"], c["commit"]["message"].splitlines()[0])
except Exception as e:
    print("ERR commits", e)

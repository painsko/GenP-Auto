import json, urllib.request

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()

for repo in ["etherized/GenP", "TheMythologist/GenP", "altersabeh/GenP"]:
    try:
        data = json.loads(get(f"https://api.github.com/repos/{repo}"))
        print("REPO", repo, data.get("default_branch"), data.get("description"))
        rel = json.loads(get(f"https://api.github.com/repos/{repo}/releases?per_page=5"))
        for r in rel[:5]:
            print("  release", r.get("tag_name"), r.get("name"), r.get("published_at"))
            for a in r.get("assets", []):
                print("    asset", a.get("name"), a.get("size"), a.get("browser_download_url"))
    except Exception as e:
        print("ERR", repo, type(e).__name__, str(e)[:300])

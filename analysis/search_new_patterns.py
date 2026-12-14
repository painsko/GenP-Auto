import json, urllib.request, urllib.parse

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read().decode("utf-8", "replace")

terms = ["AccAds", "Acc1", "PimCore", "PimWF_Jumper", "GenP 4.2.2", "GenP Revised", "GenP 2027", "ProfileExpired9_2026"]
for q in terms:
    try:
        txt = get("https://grep.app/api/search?q=" + urllib.parse.quote(q))
        data = json.loads(txt)
        hits = data.get("hits", {})
        print("==", q, "total", hits.get("total"))
        for hit in hits.get("hits", [])[:15]:
            print("  ", hit.get("repo"), hit.get("branch"), hit.get("path"))
    except Exception as e:
        print("ERR", q, type(e).__name__, str(e)[:150])

print("--- github repo search ---")
for q in ["GenP Adobe", "GenP 4.2.2", "GenP patcher"]:
    try:
        url = "https://api.github.com/search/repositories?q=" + urllib.parse.quote(q) + "&per_page=15&sort=updated"
        data = json.loads(get(url))
        print("Q", q, data.get("total_count"))
        for r in data.get("items", [])[:15]:
            print("  ", r["full_name"], "|", (r.get("description") or "")[:80], "|", r.get("updated_at"))
    except Exception as e:
        print("ERR github", q, type(e).__name__, str(e)[:150])

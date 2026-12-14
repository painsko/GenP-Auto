import json, urllib.request, urllib.parse

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()

for q in ['GenP 4.2.2', 'GenP CGP 2027', 'GenP 2027', 'AdobeGenP 4.2.2']:
    url = "https://api.github.com/search/repositories?q=" + urllib.parse.quote(q) + "&per_page=8&sort=updated"
    try:
        data = json.loads(get(url))
        print("QUERY", q, "total", data.get("total_count"))
        for r in data.get("items", [])[:8]:
            print("  ", r["full_name"], "|", (r.get("description") or "")[:100], "|", r.get("updated_at"))
    except Exception as e:
        print("ERR", q, type(e).__name__, str(e)[:200])

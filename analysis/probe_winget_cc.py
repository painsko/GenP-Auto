import json, urllib.request

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()

for path in [
    "manifests/a/Adobe/CreativeCloud",
    "manifests/a/Adobe/CreativeCloudDesktop",
    "manifests/a/Adobe/CreativeCloud/6.11.1.1",
]:
    try:
        data = json.loads(get("https://api.github.com/repos/microsoft/winget-pkgs/contents/" + path))
        if isinstance(data, list):
            print("DIR", path, [x["name"] for x in data][-30:])
        else:
            print("FILE", path, data.get("download_url"))
    except Exception as e:
        print("ERR", path, type(e).__name__, str(e)[:150])

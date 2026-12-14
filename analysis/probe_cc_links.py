import urllib.request, urllib.parse, re, json, os

UA = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36"}

def head(url, timeout=20):
    try:
        req = urllib.request.Request(url, headers=UA, method="HEAD")
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, r.headers.get("content-type"), r.headers.get("content-length"), r.geturl()
    except Exception as e:
        return type(e).__name__, str(e)[:120]

candidates = [
    "https://ccmdls.adobe.com/AdobeProducts/KCCC/1/win32/Creative_Cloud_Set-Up.exe",
    "https://ccmdls.adobe.com/AdobeProducts/KCCC/CCD/win32/Creative_Cloud_Set-Up.exe",
    "https://ccmdls.adobe.com/AdobeProducts/KCCC/1/win64/Creative_Cloud_Set-Up.exe",
    "https://ccmdls.adobe.com/AdobeProducts/KCCC/CCD/win64/Creative_Cloud_Set-Up.exe",
    "https://creativecloud.adobe.com/apps/download/creative-cloud",
    "https://creativecloud.adobe.com/cc-setup",
    "https://prod-rel-ffc-ccm.oobesaas.adobe.com/adobe-ffc-external/core/v1/wam/download?sapCode=KCCC&productName=Creative%20Cloud&os=win",
]
for u in candidates:
    print("HEAD", u, "=>", head(u))

# Fetch the helpx page through r.jina.ai (text render) to find direct links.
help_url = "https://helpx.adobe.com/download-install/apps/download-install-apps/creative-cloud-apps/download-creative-cloud-desktop-app-using-direct-links.html"
for prefix in ["https://r.jina.ai/", "https://r.jina.ai/http://"]:
    try:
        url = prefix + (help_url if prefix.endswith("/") else help_url.replace("https://", ""))
        req = urllib.request.Request(url, headers=UA)
        with urllib.request.urlopen(req, timeout=60) as r:
            txt = r.read().decode("utf-8", "replace")
        print("JINA OK", url, len(txt))
        links = sorted(set(re.findall(r'https?://[^\s\)\]"\'>]+', txt)))
        for l in links:
            if any(k in l.lower() for k in ["ccmdls", "set-up", "setup", "creative_cloud", "kccc", ".exe", ".dmg", "download"]):
                print("  LINK", l)
        open(r"F:\Projekte\Apps\AfterEffectsTry\analysis\_downloads\helpx_cc_links.md", "w", encoding="utf-8").write(txt)
        break
    except Exception as e:
        print("JINA ERR", prefix, type(e).__name__, str(e)[:200])

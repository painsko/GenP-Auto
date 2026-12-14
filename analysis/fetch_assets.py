import os, sys, urllib.request, zipfile, hashlib, time

def download(url, dest, label=None):
    label = label or os.path.basename(dest)
    print(f"Downloading {label} <- {url}")
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    t0 = time.time()
    with urllib.request.urlopen(req, timeout=120) as r, open(dest, "wb") as f:
        total = int(r.headers.get("Content-Length") or 0)
        got = 0
        while True:
            chunk = r.read(1024 * 256)
            if not chunk:
                break
            f.write(chunk)
            got += len(chunk)
            if total and got % (8 * 1024 * 1024) < 1024 * 256:
                print(f"  {got/1048576:.1f}/{total/1048576:.1f} MB")
    print(f"  done {got} bytes in {time.time()-t0:.1f}s sha256={hashlib.sha256(open(dest,'rb').read()).hexdigest()}")
    return dest

base = r"F:\Projekte\Apps\AfterEffectsTry\analysis\_downloads"
os.makedirs(base, exist_ok=True)

# 1. Upstream source at the matching tag
src_zip = os.path.join(base, "GenP-v4.2.1-hotfix.zip")
if not os.path.exists(src_zip):
    download("https://github.com/TheMythologist/GenP/archive/refs/tags/v4.2.1-hotfix.zip", src_zip)

# 2. AutoIt v3.3.16.1 portable archive
ai_zip = os.path.join(base, "autoit-v3.3.16.1.zip")
if not os.path.exists(ai_zip):
    download("https://www.autoitscript.com/autoit3/files/archive/autoit/autoit-v3.3.16.1.zip", ai_zip)

dest_src = r"F:\Projekte\Apps\AfterEffectsTry\upstream"
if not os.path.isdir(dest_src):
    with zipfile.ZipFile(src_zip) as z:
        z.extractall(base)
    roots = [n for n in os.listdir(base) if n.startswith("GenP-") and os.path.isdir(os.path.join(base, n))]
    print("extracted roots:", roots)
    os.rename(os.path.join(base, roots[0]), dest_src)
    print("source extracted to", dest_src)

dest_ai = r"F:\Projekte\Apps\AfterEffectsTry\tools\autoit"
if not os.path.isdir(dest_ai):
    os.makedirs(os.path.dirname(dest_ai), exist_ok=True)
    with zipfile.ZipFile(ai_zip) as z:
        z.extractall(dest_ai)
    print("autoit extracted to", dest_ai)

print("done")

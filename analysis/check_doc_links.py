import os, re, urllib.parse

root = os.getcwd()
files = ["README.md", "HANDOFF.md"] + [os.path.join("docs", f) for f in os.listdir("docs") if f.endswith(".md")]
missing = []
for f in files:
    text = open(f, encoding="utf-8").read()
    for m in re.finditer(r'!?\[[^\]]*\]\(([^)]+)\)', text):
        target = m.group(1).strip()
        if target.startswith("<") and target.endswith(">"):
            target = target[1:-1]
        target = target.split()[0]
        if target.startswith(("http://", "https://", "#", "mailto:")):
            continue
        target = urllib.parse.unquote(target.split("#", 1)[0])
        if not target:
            continue
        path = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(f)), target))
        if not os.path.exists(path):
            missing.append((f, target))
print("checked files:", len(files))
print("missing links:", missing)

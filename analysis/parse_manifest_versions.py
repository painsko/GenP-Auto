import xml.etree.ElementTree as ET

root = ET.parse(r"analysis/_downloads/manifest_v6.xml").getroot()
wanted = {"PHSP": "Photoshop", "AEFT": "After Effects", "PPRO": "Premiere Pro",
          "AME": "Media Encoder", "ILST": "Illustrator", "KCCC": "Creative Cloud"}
versions = {}
for prod in root.findall("channels/channel/products/product"):
    pid = prod.get("id")
    if pid in wanted:
        platforms = [(p.get("id"), (p.findtext("languageSet/urls/manifestURL") or "")) for p in prod.findall("platforms/platform")]
        versions.setdefault(pid, []).append((prod.get("version"), platforms))

def sort_key(v):
    return tuple(int(x) if x.isdigit() else x for x in v.split("."))

out = []
for pid, label in wanted.items():
    vals = sorted({v for v, _ in versions.get(pid, [])}, key=sort_key)
    out.append(f"{pid} ({label}): " + ", ".join(vals))
    for v, plats in sorted(versions.get(pid, []), key=lambda x: sort_key(x[0]), reverse=True)[:2]:
        out.append(f"  {v}: {plats}")
open(r"docs/evidence/adobe-manifest-app-versions-2026-12-14.txt", "w", encoding="utf-8").write("\n".join(out) + "\n")
print("\n".join(out))

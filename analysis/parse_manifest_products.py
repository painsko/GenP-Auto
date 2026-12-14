import xml.etree.ElementTree as ET

root = ET.parse(r"analysis/_downloads/manifest_v6.xml").getroot()
seen = {}
for prod in root.findall("channels/channel/products/product"):
    pid = prod.get("id")
    name = prod.findtext("displayName") or ""
    if pid and pid not in seen:
        seen[pid] = name
lines = [f"{pid}\t{name}" for pid, name in sorted(seen.items())]
open(r"docs/evidence/adobe-manifest-products-2026-12-14.txt", "w", encoding="utf-8").write("\n".join(lines) + "\n")
print(len(lines), "unique product ids")
for pid in ["PHSP", "AEFT", "PPRO", "AME", "ILST", "IDSN", "AUDT", "ANML", "DRWV", "LTRM", "LRCC", "KCCC"]:
    print(pid, "->", seen.get(pid))

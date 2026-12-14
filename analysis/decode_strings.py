import re
src = open(r"analysis/autoit/script.au3", encoding="utf-8-sig").read()
m = re.search(r"Func _GETCPTRANSLATION.*?EndFunc", src, re.S)
body = m.group(0)
for case, line in re.findall(r"Case (\d+)\s*\n\s*\$SOBFUSCATED = (\"(?:[^\"]|\"\")*\")", body):
    s = line[1:-1].replace('""', '"')
    out = ""
    for ch in s:
        x = ord(ch) - 10
        if x < 32:
            x = 126 - (31 - x)
        out += chr(x)
    print(case, "=>", out)

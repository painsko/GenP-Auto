"""Reproduce the AutoIt script extraction from GenP-v4.2.1.exe.

Requires: pip install autoit-ripper
Run from anywhere:  python analysis/extract_genp.py
"""
from pathlib import Path

from autoit_ripper import AutoItVersion, extract

ROOT = Path(__file__).resolve().parent.parent
EXE = ROOT / "GenP-v4.2.1.exe"
OUT = Path(__file__).resolve().parent / "autoit"

data = EXE.read_bytes()
items = extract(data=data, version=AutoItVersion.EA06)
if not items:
    raise SystemExit("AutoIt EA06 payload not found")

OUT.mkdir(exist_ok=True)
for windows_name, content in items:
    name = windows_name.replace("\\", "/").split("/")[-1]
    (OUT / name).write_bytes(content)
    print(f"{name}\t{len(content)}")

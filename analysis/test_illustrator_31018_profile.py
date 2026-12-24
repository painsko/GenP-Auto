#!/usr/bin/env python3
"""Regression checks for the Illustrator 31.0.1.8 exact profiles.

Static checks run everywhere. With the decoded files from the official
AdobeIllustrator31-Core.zip in work/issue-audit-20261224/ilst-31.0.1.8-files,
the test also reproduces the Illustrator.exe, 4.js, desktop.js and 524.js
verified outputs without modifying the fixtures.
"""
from __future__ import annotations

import argparse
import configparser
import hashlib
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "work" / "GenP-v4.2.2-UI" / "config.ini"
STAGED_CONFIG = ROOT / "GenP-Auto" / "config.ini"
MAIN = ROOT / "work" / "GenP-v4.2.2-UI" / "GenP-v4.2.2.au3"
PROFILE_SOURCE = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "patch-profiles.au3"
ENGINE_SOURCE = ROOT / "work" / "GenP-v4.2.2-UI" / "includes" / "patch-engine.au3"
FIXTURE_ROOT = (
    ROOT / "work" / "issue-audit-20261224" / "ilst-31.0.1.8-files" / "Support Files"
)
DEFAULT_BINARY = FIXTURE_ROOT / "Contents" / "Windows" / "Illustrator.exe"
DEFAULT_UXP_ROOT = FIXTURE_ROOT / "Required" / "UXP" / "extensions"

EXE_KEY = "illustrator.exe|31.0.1.8"
EXE_ORIGINAL_SHA256 = "F5041E871F8C629606E9733494408E2448E04DDFBCA267087FAE085E6A6A155B"
EXE_PATCHED_SHA256 = "F668C579D66C9135BFA73E109C7AC65CE8238961B89FEF91864F6998169E054F"
EXE_PATTERN_NAMES = [
    "CmpEax63",
    "Profile2",
    "ValidateLicense2",
    "illustrator-31.0.1.8-status-402",
    "illustrator-31.0.1.8-status-403",
    "illustrator-31.0.1.8-status-404",
]

UXP_PROFILES = {
    "4.js|31.0.1.8": (
        "EAE29CB229B221171786CD5A6653D0F4A758684F4B607DCF3C687E491979FBBE",
        "B5A7E7AE9DA37A8CE76890534A4EAB3B329222044246A3287A2650D2AFE072C3",
        "com.adobe.ccx.start/js/4.js",
    ),
    "desktop.js|31.0.1.8": (
        "E12CB33CA74086EFA94D5F5C870DD7AF2F51209FAD85E4600EE1E8A200DBE503",
        "3026F93152DBAD571300E3CE36EAAD440B65919F55178ABA88EECEAF506EEA99",
        "com.adobe.ccx.start/js/desktop.js",
    ),
    "524.js|31.0.1.8": (
        "A9202B15474E4149F5C230D43BFBF89862513C80B4D26D245956D284C1E0A303",
        "FA51A6CA2B4A84AE1A0732C9E37165307AA37CF8A3BE60AEF6F1CC812A24A756",
        "com.adobe.unifiedpanel/js/524.js",
    ),
}
PANEL_NEEDLE = 'this.appLicenseMode=t.AppLicenseMode||""'

failures = 0


def check(condition: bool, label: str, detail: str = "") -> None:
    global failures
    if condition:
        print(f"PASS: {label}")
    else:
        failures += 1
        print(f"FAIL: {label}" + (f" ({detail})" if detail else ""))


def parse_config(path: Path) -> configparser.ConfigParser:
    cp = configparser.ConfigParser(interpolation=None, strict=True)
    cp.optionxform = str
    with path.open("r", encoding="utf-8-sig") as f:
        cp.read_file(f)
    return cp


def names(value: str) -> list[str]:
    return [v.strip().strip('"') for v in value.split(",") if v.strip()]


def pattern_hits(hex_data: str, search: str) -> list[re.Match[str]]:
    regex = "".join("." if c == "?" else c for c in search.upper())
    return [m for m in re.finditer(regex, hex_data) if m.start() % 2 == 0]


def apply_configured_patterns(
    data: bytes, cp: configparser.ConfigParser, pattern_names: list[str]
) -> bytes:
    replacements: list[tuple[int, bytes, str]] = []
    original_hex = data.hex().upper()
    for name in pattern_names:
        fields = [v.strip().strip('"') for v in cp["Patches"][name].split("|")]
        check(len(fields) == 2, f"{name} has search and replacement fields")
        search, replace = [v.upper() for v in fields]
        check(len(search) == len(replace), f"{name} keeps equal search and replacement length")
        hits = pattern_hits(original_hex, search)
        check(len(hits) >= 1, f"{name} matches the original Illustrator.exe", f"hits={len(hits)}")
        for hit in hits:
            position = hit.start() // 2
            full = hit.group().upper()
            resolved = "".join(full[i] if c == "?" else c for i, c in enumerate(replace))
            replacements.append((position, bytes.fromhex(resolved), name))
    out = bytearray(data)
    for position, replacement, _name in replacements:
        out[position : position + len(replacement)] = replacement
    return bytes(out)


def apply_generic_uxp(text: str) -> str:
    def ireplace(value: str, old: str, new: str) -> str:
        # AutoIt StringReplace is case-insensitive unless casesense=1 is passed.
        return re.sub(re.escape(old), lambda _match: new, value, flags=re.IGNORECASE)

    text = text.replace(
        'e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||""',
        'e.AppLicenseMode="PAID"',
        1,
    )
    text = ireplace(text, "RelationshipProfile", "XelationshipProfile")
    text = re.sub(r"get chicletData\(\)\{(?!return null;)", "get chicletData(){return null;", text)
    text = re.sub(
        r"get teamTrialChicletData\(\)\{(?!return null;)",
        "get teamTrialChicletData(){return null;",
        text,
    )
    text = re.sub(r"invokeUpgradePlan\(\)\s*\{(?!\s*return;)", "invokeUpgradePlan(){return;", text)
    text = re.sub(
        r"https://workflow(-stage)?\.licenses\.adobe\.com",
        "https://0.0.0.0",
        text,
    )
    text = ireplace(
        text,
        'ENTITLEMENT_STATUS:{TRIAL:"TRIAL",SUBSCRIPTION:"SUBSCRIPTION"',
        'ENTITLEMENT_STATUS:{TRIAL:"SUBSCRIPTION",SUBSCRIPTION:"SUBSCRIPTION"',
    )
    text = ireplace(
        text,
        'setEntitlementStatus(t){e.entitlementStatus=t,',
        'setEntitlementStatus(t){e.entitlementStatus="SUBSCRIPTION",',
    )
    text = re.sub(
        r"(appEntitlementStatus:[^']*?)'DENIED'",
        r"\1'SUBSCRIPTION'",
        text,
    )
    text = ireplace(
        text,
        "return profile ? profile.appEntitlementStatus : ''",
        "return profile ? 'SUBSCRIPTION' : ''",
    )
    return text


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--binary",
        default=os.environ.get("ILLUSTRATOR_31018_BINARY", str(DEFAULT_BINARY)),
        help="optional decoded official Illustrator 31.0.1.8 executable",
    )
    args = ap.parse_args()

    cfg_bytes = CONFIG.read_bytes()
    staged_bytes = STAGED_CONFIG.read_bytes()
    check(cfg_bytes == staged_bytes, "work and staged config.ini are byte-identical")
    check(not cfg_bytes.startswith(b"\xef\xbb\xbf"), "config.ini has no UTF-8 BOM")
    cp = parse_config(CONFIG)

    check(EXE_KEY in cp["ExactBuilds"], "ExactBuilds has the Illustrator 31.0.1.8 executable profile")
    check(
        cp["ExactBuilds"].get(EXE_KEY, "").strip().upper()
        == f"{EXE_ORIGINAL_SHA256}|{EXE_PATCHED_SHA256}",
        "Illustrator.exe exact pair matches the official original and reviewed output",
    )
    check(
        names(cp["CustomPatterns"].get(EXE_KEY, "")) == EXE_PATTERN_NAMES,
        "Illustrator.exe selects the six reviewed patterns",
        cp["CustomPatterns"].get(EXE_KEY, ""),
    )
    for pattern_name in EXE_PATTERN_NAMES:
        check(pattern_name in cp["Patches"], f"Patches defines {pattern_name}")

    for key, (original, patched, _rel) in UXP_PROFILES.items():
        exact = cp["ExactBuilds"].get(key, "").strip().upper()
        check(
            exact == f"{original}|{patched}",
            f"ExactBuilds has the verified official {key} pair",
            exact,
        )
        check(
            cp["CustomPatterns"].get(key, "").strip().strip('"') == "@uxp",
            f"CustomPatterns registers {key} as a verified UXP exact profile",
        )

    main_text = MAIN.read_text(encoding="utf-8-sig")
    check('["CustomPatterns", 113]' in main_text, "CustomPatterns expected count is 113")
    check('["ExactBuilds", 38]' in main_text, "ExactBuilds expected count is 38")
    check('["Patches", 248]' in main_text, "Patches expected count is 248")

    profile_source = PROFILE_SOURCE.read_text(encoding="utf-8-sig")
    check(
        "Local $aAiRoot = StringRegExp($sFilePath, \"(?i)^(.*\\\\Adobe Illustrator [^\\\\]+\\\\)\", 1)"
        in profile_source
        and 'FileGetVersion($aAiRoot[0] & "Support Files\\Contents\\Windows\\Illustrator.exe")'
        in profile_source,
        "_ExactBuildVersionToken derives the Illustrator version for UXP profiles",
    )
    engine_source = ENGINE_SOURCE.read_text(encoding="utf-8-sig")
    check(
        "Func _ApplyAdobeUxpGenericFixes(ByRef $sData" in engine_source,
        "the shared generic UXP fixes are present",
    )

    support_doc = (ROOT / "docs" / "ADOBE_APP_BUILD_SUPPORT.md").read_text(encoding="utf-8")
    check(
        "| Illustrator | Current | 31.0.1.8 |" in support_doc,
        "support table still lists Illustrator 31.0.1.8",
    )
    check(
        '"Illustrator|31.0.1.8"' in (ROOT / "analysis" / "adobe_support_evidence.json").read_text(encoding="utf-8"),
        "evidence ledger has an Illustrator 31.0.1.8 entry",
    )

    binary = Path(args.binary)
    if not binary.is_file():
        print("Illustrator.exe fixture: SKIP (official decoded file is not present)")
    else:
        data = binary.read_bytes()
        digest = hashlib.sha256(data).hexdigest().upper()
        if digest == EXE_ORIGINAL_SHA256:
            check(data[:2] == b"MZ", "Illustrator.exe fixture is a PE executable")
            candidate = apply_configured_patterns(data, cp, EXE_PATTERN_NAMES)
            check(
                hashlib.sha256(candidate).hexdigest().upper() == EXE_PATCHED_SHA256,
                "configured Illustrator.exe patterns reproduce the verified patched SHA-256",
                hashlib.sha256(candidate).hexdigest().upper(),
            )
        elif digest == EXE_PATCHED_SHA256:
            print("Illustrator.exe fixture: already carries the verified patched SHA-256")
        else:
            print(f"Illustrator.exe fixture: SKIP (hash {digest} is not the verified original)")

    for key, (original, patched, rel) in UXP_PROFILES.items():
        fixture = DEFAULT_UXP_ROOT / rel
        if not fixture.is_file():
            print(f"{key} fixture: SKIP (official decoded file is not present)")
            continue
        data = fixture.read_bytes()
        check(
            hashlib.sha256(data).hexdigest().upper() == original,
            f"{key} fixture still has the verified original SHA-256",
        )
        text = data.decode("utf-8")
        if key.startswith("524.js|"):
            check(text.count(PANEL_NEEDLE) == 1, "Illustrator 524.js has one appLicenseMode reset")
            text = text.replace(PANEL_NEEDLE, 'this.appLicenseMode="PAID"', 1)
        out = apply_generic_uxp(text).encode("utf-8")
        check(
            hashlib.sha256(out).hexdigest().upper() == patched,
            f"{key} generic UXP fixes reproduce the verified patched SHA-256",
            hashlib.sha256(out).hexdigest().upper(),
        )

    print(f"FAILURES: {failures}")
    print("RESULT: PASS" if failures == 0 else "RESULT: FAIL")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())

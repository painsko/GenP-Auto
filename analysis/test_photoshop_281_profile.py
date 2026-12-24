#!/usr/bin/env python3
"""Regression checks for the Photoshop 2027 28.1.0.12 exact-build profile.

The static checks always run. When the decoded official 28.1.0.12 executable
is present (work/issue15/ps281-original or --binary), the script also proves
that every configured pattern matches exactly once, that the replacements
produce the recorded patched SHA-256, and that the unchanged 143.js fixture
still has its verified original hash. The official UXP fixtures also prove
the verified 6.js, desktop.js and 524.js outputs.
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
DEFAULT_BINARY = (
    ROOT
    / "work"
    / "issue15"
    / "ps281-original"
    / "Photoshop-28.1.0.12.original.exe"
)
DEFAULT_JS_FIXTURE = ROOT / "work" / "issue15" / "ps281-original" / "143.plain.js"
DEFAULT_HOME_FIXTURE = (
    ROOT
    / "work"
    / "issue17"
    / "ps281-files"
    / "Required"
    / "UXP"
    / "com.adobe.ccx.start"
    / "js"
    / "6.js"
)
DEFAULT_DESKTOP_FIXTURE = DEFAULT_HOME_FIXTURE.with_name("desktop.js")
DEFAULT_PANEL_FIXTURE = (
    ROOT
    / "work"
    / "issue17"
    / "ps281-files"
    / "Required"
    / "UXP"
    / "com.adobe.unifiedpanel"
    / "js"
    / "524.js"
)

PROFILE_KEY = "photoshop.exe|28.1.0.12"
ORIGINAL_SHA256 = "8EC2BABCA572114BCABC8BF80F9D86E8D7B122CD88D213313B2210FEB77F914E"
PATCHED_SHA256 = "B3F4DD1D210CC9D7FA4C885BF3F0F36A3F4F3A28D2D23F3EE4B8DA8B82940403"
JS_ORIGINAL_SHA256 = "4CD882A288E4D5FF3961879F2485450CDD8324B3ABFBF1942272FEFB87864439"
JS_PATCHED_SHA256 = "42315B649A91602FCBEA1D5A513657F24B3732552F1B45E4F4C0517E2A407399"
HOME_ORIGINAL_SHA256 = "9A2AABEBC486F9C783894D599E506CE216539A1F9A2B43958C4AB4259EF1E22E"
HOME_PATCHED_SHA256 = "59FF878E2D1027D9BD42B74B8210EE2BCC590AF5B6EA66A93FC8527BDF681831"
OLD_HOME_PATCHED_SHA256 = "D64FDEEE654F029F9050BA62E4D49FA278BFBFBCC81C640431AAC953CAD9425F"
DESKTOP_ORIGINAL_SHA256 = "2C954DA57D9876E224698B7DDBDC137C5CE543494F00F89573D89908CF5A0520"
DESKTOP_PATCHED_SHA256 = "081FEFBBF08CE67B6338ABB881EC3349C91A8787D698E5397BC821C21942CDF5"
PANEL_ORIGINAL_SHA256 = "9D6362A75D4D9902D56404C3C707617DB2181F1DDB26A12FC36637B0E4C1D93A"
PANEL_PATCHED_SHA256 = "216105062486C48EF7A4B367AEBA5E1E6E4D415AE4EF7798980F5160DEDB0921"
HOME_NEEDLE = b'e.AppLicenseMode=(null==t?void 0:t.AppLicenseMode)||""'
PANEL_NEEDLE = 'this.appLicenseMode=t.AppLicenseMode||""'

UXP_EXACT_PROFILES = [
    ("6.js|28.1.0.12", HOME_ORIGINAL_SHA256, HOME_PATCHED_SHA256),
    ("desktop.js|28.1.0.12", DESKTOP_ORIGINAL_SHA256, DESKTOP_PATCHED_SHA256),
    ("524.js|28.1.0.12", PANEL_ORIGINAL_SHA256, PANEL_PATCHED_SHA256),
]

PATTERN_PAIRS = [
    (
        "Banner2",
        "000000000000000072656C6174696F6E",
        "000000000000000078656C6174696F6E",
    ),
    (
        "CmpEax63",
        "8B????85C074??83F80674????83????007D",
        "C7????0300000083F8067400??83????00EB",
    ),
    (
        "photoshop-28.1.0.12-Profile1",
        "488D48708B19498BFD81FB6C6C756E7504488D486C",
        "488D48708B19498BFD81FB6C6C756E7500488D486C",
    ),
    (
        "ValidateLicense2",
        "83F8040F95C281C293010000",
        "83F8040F95C2BA0000000090",
    ),
    (
        "photoshop-28.1.0.12-status-402",
        "C7400801000000C7400C01000000488D0DF1174205488908C7401092010000488D4010488906488B7E0848895608E930080000660F6F05CBA44105F30F7F45CF",
        "C7400801000000C7400C01000000488D0DF1174205488908C7401000000000488D4010488906488B7E0848895608E930080000660F6F05CBA44105F30F7F45CF",
    ),
    (
        "photoshop-28.1.0.12-status-403",
        "C7400801000000C7400C01000000488D0D1A164205488908C7401093010000488D4010488906488B7E0848895608E959060000C745CF28519DC7C745D3A60CF1",
        "C7400801000000C7400C01000000488D0D1A164205488908C7401000000000488D4010488906488B7E0848895608E959060000C745CF28519DC7C745D3A60CF1",
    ),
    (
        "photoshop-28.1.0.12-status-404",
        "C7400801000000C7400C01000000488D0D57144205488908C7401094010000488D4010488906488B7E0848895608E99604000033D2488D4210488906488B7E08",
        "C7400801000000C7400C01000000488D0D57144205488908C7401000000000488D4010488906488B7E0848895608E99604000033D2488D4210488906488B7E08",
    ),
]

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


def pattern_hits(hex_data: str, search: str) -> list[re.Match[str]]:
    regex = "".join("." if c == "?" else c for c in search.upper())
    return [m for m in re.finditer(regex, hex_data) if m.start() % 2 == 0]


def apply_configured_patterns(data: bytes, pairs: list[tuple[str, str, str]]) -> bytes:
    out = bytearray(data)
    for name, search, replace in pairs:
        hits = pattern_hits(bytes(out).hex().upper(), search)
        check(len(hits) == 1, f"{name} occurs exactly once in the original binary", f"hits={len(hits)}")
        if len(hits) != 1:
            continue
        hit = hits[0]
        position = hit.start() // 2
        full = hit.group().upper()
        resolved = "".join(full[i] if c == "?" else c for i, c in enumerate(replace))
        out[position : position + len(replace) // 2] = bytes.fromhex(resolved)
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
        default=os.environ.get("PHOTOSHOP_281_BINARY", str(DEFAULT_BINARY)),
        help="optional decoded official Photoshop 28.1.0.12 executable to validate",
    )
    args = ap.parse_args()

    cfg_bytes = CONFIG.read_bytes()
    staged_bytes = STAGED_CONFIG.read_bytes()
    check(cfg_bytes == staged_bytes, "work and staged config.ini are byte-identical")
    check(not cfg_bytes.startswith(b"\xef\xbb\xbf"), "config.ini has no UTF-8 BOM")

    cp = parse_config(CONFIG)
    exact = cp.get("ExactBuilds", PROFILE_KEY, fallback="").strip()
    check(
        exact.upper() == f"{ORIGINAL_SHA256}|{PATCHED_SHA256}",
        "ExactBuilds carries the verified 28.1.0.12 original and patched SHA-256",
    )

    custom = dict(cp.items("CustomPatterns"))
    check(PROFILE_KEY in custom, "CustomPatterns has a version-gated Photoshop 28.1.0.12 key")
    names = [v.strip().strip('"') for v in custom.get(PROFILE_KEY, "").split(",") if v.strip()]
    expected_names = [name for name, _, _ in PATTERN_PAIRS]
    check(names == expected_names, "the 28.1.0.12 profile selects the seven reviewed patterns", repr(names))

    patches = dict(cp.items("Patches"))
    for name, search, replace in PATTERN_PAIRS:
        check(name in patches, f"Patches defines {name}")
        pair = [v.strip().strip('"') for v in patches.get(name, "").split("|")]
        check(len(pair) == 2, f"{name} has search and replacement fields", repr(pair))
        if len(pair) == 2:
            check(pair[0].upper() == search, f"{name} search bytes match the reviewed 28.1.0.12 pattern")
            check(pair[1].upper() == replace, f"{name} replacement matches the reviewed 28.1.0.12 patch")
        check(len(search) == len(replace), f"{name} keeps equal search and replacement length")

    main_text = MAIN.read_text(encoding="utf-8-sig")
    check('["CustomPatterns", 110]' in main_text, "CustomPatterns expected count is 110")
    check('["ExactBuilds", 35]' in main_text, "ExactBuilds expected count is 35")
    check('["Patches", 248]' in main_text, "Patches expected count is 248")

    for key, original, patched in UXP_EXACT_PROFILES:
        exact_uxp = cp.get("ExactBuilds", key, fallback="").strip()
        check(
            exact_uxp.upper() == f"{original}|{patched}",
            f"ExactBuilds has the verified {key} original and patched SHA-256",
            exact_uxp,
        )
        check(
            custom.get(key, "").strip().strip('"') == "@uxp",
            f"CustomPatterns registers {key} as a verified UXP exact profile",
        )

    source_text = PROFILE_SOURCE.read_text(encoding="utf-8-sig")
    check(
        'Case "28.0.1.8", "28.1.0.12"' in source_text,
        "_IsPhotoshop2800Neural covers the 28.1.0.12 Photoshop 2027 143.js",
    )
    check(
        'Local $aPsRoot = StringRegExp($sFilePath, "(?i)^(.*\\\\Adobe Photoshop [^\\\\]+\\\\)", 1)' in source_text
        and 'Local $sPsVersion = FileGetVersion($aPsRoot[0] & "Photoshop.exe")' in source_text,
        "_ExactBuildVersionToken derives the Photoshop version for UXP exact profiles",
    )
    check(
        "_IsPhotoshop281Home" not in source_text and "_Photoshop281HomeState" not in source_text,
        "the obsolete special-case 28.1 Home functions are removed",
    )
    engine_text = ENGINE_SOURCE.read_text(encoding="utf-8-sig")
    check(
        "Func _ApplyAdobeUxpGenericFixes(ByRef $sData" in engine_text
        and "_ApplyAdobeUxpGenericFixes($sData, $iApplied, $iAlready, $iTotal)" in engine_text,
        "_PatchAdobeUXPComponent applies the shared generic UXP fixes and verifies the exact output",
    )
    check(
        "_IsPhotoshop281Home" not in engine_text,
        "_PatchAdobeUXPComponent no longer special-cases the 28.1 Home file",
    )

    support_doc = (ROOT / "docs" / "ADOBE_APP_BUILD_SUPPORT.md").read_text(encoding="utf-8")
    check(
        "| Photoshop | Current | 28.1.0.12, 28.0.1.8, 27.2.0.15 |" in support_doc,
        "support table lists the current Photoshop exact profiles",
    )
    check(
        '"Photoshop|28.1.0.12"' in (ROOT / "analysis" / "adobe_support_evidence.json").read_text(encoding="utf-8"),
        "evidence ledger has a Photoshop 28.1.0.12 entry",
    )

    binary = Path(args.binary)
    if not binary.is_file():
        print("binary: SKIP (verified Photoshop 28.1.0.12 fixture is not present)")
    else:
        data = binary.read_bytes()
        digest = hashlib.sha256(data).hexdigest().upper()
        if digest == ORIGINAL_SHA256:
            check(data[:2] == b"MZ", "fixture is a PE executable")
            candidate = apply_configured_patterns(data, PATTERN_PAIRS)
            check(
                hashlib.sha256(candidate).hexdigest().upper() == PATCHED_SHA256,
                "applying the configured patterns reproduces the verified patched SHA-256",
                hashlib.sha256(candidate).hexdigest().upper(),
            )
        elif digest == PATCHED_SHA256:
            print("binary: already carries the verified patched SHA-256")
        else:
            print(f"binary: SKIP (hash {digest} is not the verified original or patched output)")

    js_fixture = DEFAULT_JS_FIXTURE
    if js_fixture.is_file():
        js_hash = hashlib.sha256(js_fixture.read_bytes()).hexdigest().upper()
        check(js_hash == JS_ORIGINAL_SHA256, "143.js fixture still has the verified plaintext original")
        patched_js = js_fixture.read_bytes().replace(
            b"&version=${await bl.getVMVersion()}", b""
        )
        check(
            hashlib.sha256(patched_js).hexdigest().upper() == JS_PATCHED_SHA256,
            "143.js fixture reproduces the verified patched SHA-256",
        )
    else:
        print("143.js fixture: SKIP (plaintext fixture is not present)")

    home_fixture = DEFAULT_HOME_FIXTURE
    if home_fixture.is_file():
        home_data = home_fixture.read_bytes()
        check(
            hashlib.sha256(home_data).hexdigest().upper() == HOME_ORIGINAL_SHA256,
            "6.js fixture still has the verified plaintext original",
        )
        check(home_data.count(HOME_NEEDLE) == 1, "6.js has one AppLicenseMode reset")
        old_home = home_data.replace(HOME_NEEDLE, b'e.AppLicenseMode="PAID"', 1)
        check(
            hashlib.sha256(old_home).hexdigest().upper() == OLD_HOME_PATCHED_SHA256,
            "6.js reproduces the old single-change v4.2.2.18 output hash",
        )
        home_text = apply_generic_uxp(home_data.decode("utf-8"))
        check(
            hashlib.sha256(home_text.encode("utf-8")).hexdigest().upper() == HOME_PATCHED_SHA256,
            "6.js generic UXP fixes reproduce the verified patched SHA-256",
        )
    else:
        print("6.js fixture: SKIP (plaintext fixture is not present)")

    desktop_fixture = DEFAULT_DESKTOP_FIXTURE
    if desktop_fixture.is_file():
        desktop_data = desktop_fixture.read_bytes()
        check(
            hashlib.sha256(desktop_data).hexdigest().upper() == DESKTOP_ORIGINAL_SHA256,
            "desktop.js fixture still has the verified plaintext original",
        )
        desktop_text = apply_generic_uxp(desktop_data.decode("utf-8"))
        check(
            hashlib.sha256(desktop_text.encode("utf-8")).hexdigest().upper() == DESKTOP_PATCHED_SHA256,
            "desktop.js generic UXP fixes reproduce the verified patched SHA-256",
        )
    else:
        print("desktop.js fixture: SKIP (plaintext fixture is not present)")

    panel_fixture = DEFAULT_PANEL_FIXTURE
    if panel_fixture.is_file():
        panel_data = panel_fixture.read_bytes()
        check(
            hashlib.sha256(panel_data).hexdigest().upper() == PANEL_ORIGINAL_SHA256,
            "524.js fixture still has the verified plaintext original",
        )
        panel_text = panel_data.decode("utf-8")
        check(
            panel_text.count(PANEL_NEEDLE) == 1,
            "524.js has one appLicenseMode reset",
        )
        panel_text = panel_text.replace(PANEL_NEEDLE, 'this.appLicenseMode="PAID"', 1)
        panel_text = apply_generic_uxp(panel_text)
        check(
            hashlib.sha256(panel_text.encode("utf-8")).hexdigest().upper() == PANEL_PATCHED_SHA256,
            "524.js panel and generic UXP fixes reproduce the verified patched SHA-256",
        )
    else:
        print("524.js fixture: SKIP (plaintext fixture is not present)")

    print(f"FAILURES: {failures}")
    print("RESULT: PASS" if failures == 0 else "RESULT: FAIL")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())

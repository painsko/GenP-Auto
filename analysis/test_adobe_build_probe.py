#!/usr/bin/env python3
"""Tests for analysis/adobe_build_probe.py (Phase 1 read-only reporter)."""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tempfile
import traceback
from pathlib import Path

import adobe_build_probe as probe


ROOT = Path(__file__).resolve().parents[1]
SUPPORT_DOC = ROOT / "docs" / "ADOBE_APP_BUILD_SUPPORT.md"


def test_canonical_inputs() -> None:
    config = probe.load_config(probe.DEFAULT_CONFIG)
    assert config.version == "4.2.2.21"
    assert len(config.exact_builds) == 38
    assert len(config.custom_patterns) == 113
    assert config.patch_count == 248
    assert config.default_path.lower() == r"c:\program files\adobe"
    assert config.default_patterns == ("ProfileExpired2",)
    exact_with_good1 = [
        key
        for key in config.exact_builds
        if any(pattern.lower() == "good1" for pattern in config.custom_patterns[key].patterns)
    ]
    assert not exact_with_good1, exact_with_good1

    ledger = probe.load_evidence(probe.DEFAULT_EVIDENCE)
    assert ledger.updated == "2027-01-01"
    live = [key for key, value in ledger.entries.items() if value["level"] == "live"]
    assert live == [
        "After Effects|27.0.1.10",
        "Photoshop Elements|27.0.0.0",
        "Acrobat|26.3.22210.0",
        "Acrobat|1.17.0.7",
    ]
    levels = {value["level"] for value in ledger.entries.values()}
    assert levels == {"live", "fixture", "profile-only", "generic"}


def test_acrobat_exact_profiles() -> None:
    config = probe.load_config(probe.DEFAULT_CONFIG)
    expected = {
        "acrobat.dll|26.3.22210.0": (
            "0E253BB427DDE852EA6F5E2059C588F5CC59E456C69B2A528AB1010BD639E719",
            "D383D80262F0C7BF7B18AAE7DFCEEE7D96DB8EACB2EF5912F16C5958A98260F4",
        ),
        "acrodistdll.dll|26.3.22210.0": (
            "295A89E8D47644827D1309803C912E2B48113BF42DB08D0DD3EE50EE4B780FE9",
            "0DAAF93E6FE938B3426B8FB1DBCC5F74317794E684D66D56610AD71647D499F2",
        ),
        "acrotray.exe|26.3.22210.0": (
            "FF65B6F7F0893BDC6457A297AA68DCF202B363B8995897489B733400D0B17E1A",
            "72A58CCB8DB537803B86E740DD80C64CBB330B384AE07312D884DFE993DA6209",
        ),
        "adobecollabsync.exe|26.3.22210.0": (
            "922D0DC5E34ACCFCCA36D68B5BB3BAC56DFE80959236F947B4DC30D518D36EE5",
            "4994802F426877E5FA1448BD4E30291A5997E92FEED96B3E8978B0016EDCE0C8",
        ),
        "adobe_licensing_wf_acro.exe|1.17.0.7": (
            "60AFD41BFDB8F5C09D0EF9B3A503096ED50690846EBFDDD890FD5136A2B7EA8F",
            "599295DC61BF4D3504659318B2CB0D568BF8441972AA1D51B07554D1A1290F48",
        ),
        "adobe_licensing_wf_helper_acro.exe|1.17.0.7": (
            "872035DF05EF7587B55CB09BC250ACCE3132A505C686E8DC565C9F70014F70DB",
            "7B75941D6F0D54048E9B8E41900C1C36012FFE57E1213223BA408553346601A8",
        ),
        "acrobat.dll|26.3.22075.0": (
            "00C26EB347EC88AC1A63CFBC849D21E89A70D55B5304693ECF604A718C398821",
            "EE5D7A003EC70801A1512B71E014C6A8244CD92A5F59E81C8AF707A9A4991CD7",
        ),
        "acrodistdll.dll|26.3.22075.0": (
            "05CBBF5590B3471B3E8110285A35F3C00E846C51DA08CA41A517BC3D6E6AE45C",
            "62571D81E51E6C56E2FEBAD7DBA828AF3274B2A9BA0034BBFE031153381318B5",
        ),
        "acrotray.exe|26.3.22075.0": (
            "793938CC42CCA05B2901E08E8169BAB494777A639298B3856559240036153B12",
            "FE327E8564B4C40D918641CE112881329BB34B8BF226642BB26001A7F5B2479E",
        ),
        "adobecollabsync.exe|26.3.22075.0": (
            "2BA4820902047B602C5A8E59E6679BE98C23B6589B1B78DF582664A89646EB8F",
            "CB459A6B8338EEB28A354B22B4061977B85F12294B0E91A8C7DC1D9A7C9D316E",
        ),
        "adobe_licensing_wf_acro.exe|1.17.0.4": (
            "F260AC3B6793C46E1EFDF7AD3D7149D277BD78EA68D45900A9E7992F1D52B3DE",
            "D294910112182274EBEBE93734128F13CAB6E7AFA369FFEB51D92D777E2F9624",
        ),
        "adobe_licensing_wf_helper_acro.exe|1.17.0.4": (
            "5726953D7CC625EBC2678598F77E15CFDE41E4A8D5E34EEE83A3191C673F4D33",
            "76119067DAE50121392208ADCEA45A600CB6CAB35C938AC6E70CB627960333C5",
        ),
    }
    for key, (original, patched) in expected.items():
        profile = config.exact_builds[key]
        assert (profile.original, profile.patched) == (original, patched), key
        name = key.rsplit("|", 1)[0]
        generic = config.custom_patterns[name].patterns
        expected_patterns = tuple(pattern for pattern in generic if pattern.lower() != "good1")
        assert config.custom_patterns[key].patterns == expected_patterns, key


def _support_rows() -> list[tuple[str, str, str]]:
    lines = SUPPORT_DOC.read_text(encoding="utf-8").splitlines()
    start = lines.index("| App | Patch | Version |")
    assert lines[start + 1] == "|---|---|---|"
    rows = []
    for line in lines[start + 2 :]:
        if not line.startswith("|"):
            break
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        assert len(cells) == 3
        rows.append((cells[0], cells[1], cells[2]))
    assert len(rows) == 30
    return rows


def test_support_table_and_config_drift() -> None:
    config = probe.load_config(probe.DEFAULT_CONFIG)
    ledger = probe.load_evidence(probe.DEFAULT_EVIDENCE)
    rows = _support_rows()
    statuses = {app: {"status": status, "version": version} for app, status, version in rows}
    current = {
        app: [value.strip() for value in info["version"].split(",")]
        for app, info in statuses.items()
        if info["status"] == "Current"
    }
    limited = {
        app: [value.strip() for value in info["version"].split(",")]
        for app, info in statuses.items()
        if info["status"] == "Limited"
    }
    assert len(current) == 12
    assert limited == {"Lightroom": ["10.0.1.0"]}
    exact_versions = {
        value.key.rsplit("|", 1)[1] for value in config.exact_builds.values()
    }
    current_versions = {version for versions in current.values() for version in versions}
    limited_versions = {version for versions in limited.values() for version in versions}
    assert current_versions | limited_versions == exact_versions
    for app, versions in current.items():
        for version in versions:
            entry = ledger.entries.get(f"{app}|{version}")
            assert entry is not None, f"current support row has no evidence ledger entry: {app} {version}"
            assert entry["level"] in {"live", "fixture", "profile-only"}

    for key, entry in ledger.entries.items():
        app, build = key.rsplit("|", 1)
        assert app in statuses, f"ledger app missing from support table: {app}"
        if entry["level"] == "generic":
            assert build == "*", f"generic evidence must be app-wide: {key}"
        else:
            assert statuses[app]["status"] in {"Current", "Older only", "Limited"}, key
            allowed = {value.strip() for value in statuses[app]["version"].split(",")}
            assert build in allowed, key

    assert any(
        entry["level"] == "fixture"
        for entry in ledger.entries.values()
    )
    assert ledger.entries["After Effects|27.0.1.10"]["level"] == "live"
    assert ledger.entries["After Effects|27.0.1.10"]["references"]
    assert ledger.entries["Photoshop Elements|27.0.0.0"]["level"] == "live"
    assert ledger.entries["Photoshop Elements|27.0.0.0"]["references"]
    assert ledger.entries["Photoshop Elements|*"]["level"] == "generic"
    assert ledger.entries["Acrobat|26.3.22210.0"]["level"] == "live"
    assert ledger.entries["Acrobat|26.3.22210.0"]["references"]
    assert ledger.entries["Acrobat|1.17.0.7"]["level"] == "live"
    for key in ("Acrobat|26.3.22075.0", "Acrobat|1.17.0.4"):
        assert ledger.entries[key]["level"] == "fixture"
        assert ledger.entries[key]["references"]
    assert ledger.entries["Acrobat|*"]["level"] == "generic"


def test_family_mapping() -> None:
    cases = {
        "After Effects 2027": "After Effects",
        "After Effects 2027 (Beta)": "After Effects Beta",
        "After Effects Beta 2027": "After Effects Beta",
        "Photoshop Beta 2027": "Photoshop Beta",
        "Media Encoder 2027": "Media Encoder",
        "Media Encoder 2027 (Beta)": "Media Encoder Beta",
        "Bridge 2026": "Adobe Bridge",
        "Adobe Bridge 2027": "Adobe Bridge",
        "Elements 2026 Organizer": "Photoshop Elements",
        "Creative Cloud": "Creative Cloud",
        "Desktop Common": "Desktop Common",
    }
    for raw, expected in cases.items():
        assert probe.support_family(raw) == expected, (raw, probe.support_family(raw))


def test_version_resolution_and_legacy_lookup() -> None:
    config = probe.load_config(probe.DEFAULT_CONFIG)
    ae_dir = r"C:\Program Files\Adobe\Adobe After Effects 2027\Support Files"
    script = ae_dir + r"\UXP\plugins\com.adobe.ccx.start\js\5.js"
    calls = []

    def lookup(candidate: str) -> str | None:
        calls.append(candidate)
        return "27.0.1.10"

    version, source = probe.resolve_version(script, None, lookup)
    assert (version, source) == ("27.0.1.10", "sibling")
    assert calls == [ae_dir + r"\AfterFXLib.dll"]
    assert probe.resolve_version(script, "0.0.0.0", lookup) == ("27.0.1.10", "sibling")
    assert probe.resolve_version(script, "27.0.1.10", lambda _: "1.2.3.4") == (
        "27.0.1.10",
        "file",
    )
    assert probe.resolve_version(
        r"C:\Program Files\Adobe\NewApp\NewApp.exe", "uxp-9.3.0-local", lookup
    ) == (None, "none")

    assert probe.configured_basename(
        r"C:\Program Files\Adobe\Adobe Lightroom Classic\Lightroom.exe", "Lightroom.exe"
    ) == "lightroom_classic.exe"
    assert probe.configured_basename(
        r"C:\Program Files\Adobe\Adobe Lightroom CC\lightroom.exe", "lightroom.exe"
    ) == "lightroom_cc.exe"

    assert probe.legacy_version_key(config, "photoshop.exe", "28.0.0.20") == "photoshop.exe|28.0.0.20"
    assert probe.legacy_version_key(config, "photoshop.exe", "28.0.1.8") is None
    assert probe.legacy_version_key(config, "lightroom_classic.exe", "16.0.1.1") == "lightroom_classic.exe|16.0.1.1"
    assert probe.legacy_version_key(config, "hdpim.dll", "4.9.0.515") == "hdpim.dll|4.9.0.515"
    assert probe.legacy_version_key(config, "hdpim.dll", "6.10.0.252") is None

    jpeg = r"C:\Program Files\Adobe\Adobe After Effects 2026\Support Files\jpeg_wrapper.dll"
    found = probe.lookup_pattern_set(config, jpeg, "jpeg_wrapper.dll")
    assert found is not None
    assert found[0] == r"jpeg_wrapper.dll|Adobe After Effects 2026\Support Files\jpeg_wrapper.dll"
    assert "Disable_LegacyTelemetryLoop_A" in found[1]

    afterfx = r"C:\Program Files\Adobe\Adobe After Effects 2026\Support Files\AfterFXLib.dll"
    found = probe.lookup_pattern_set(config, afterfx, "afterfxlib.dll")
    assert found is not None and found[0] == "afterfxlib.dll"
    assert "Profile2" in found[1]

    licensing = r"C:\Program Files\Common Files\Adobe\Adobe Desktop Common\NGL\adobe_licensing_wf.exe"
    found = probe.lookup_pattern_set(config, licensing, "adobe_licensing_wf.exe")
    assert found == ("DefaultPatterns", ("ProfileExpired2",))


def _probe(path: str, digest: str, raw: str | None) -> probe.FileProbeInfo:
    return probe.FileProbeInfo(exists=True, sha256=digest, raw_version=raw)


def _scan(files: list[tuple[str, str, str]]) -> dict:
    return {
        "kind": "scan",
        "done": True,
        "message": "test scan",
        "changed": 0,
        "files": [{"path": path, "app": app, "status": status} for path, app, status in files],
    }


def test_exact_outcomes_and_actions() -> None:
    config = probe.load_config(probe.DEFAULT_CONFIG)
    ledger = probe.load_evidence(probe.DEFAULT_EVIDENCE)
    root = r"C:\Program Files\Adobe\Adobe After Effects 2027\Support Files"
    af = root + r"\AfterFXLib.dll"
    jpeg = root + r"\jpeg_wrapper.dll"
    dva = root + r"\dvaappsupport.dll"
    runtime = root + r"\RuntimeInstaller.dll"
    uxp = root + r"\UXP\plugins\com.adobe.ccx.start\js\5.js"
    manifest = root + r"\UXP\plugins\com.adobe.ccx.start\manifest.json"

    af_profile = config.exact_builds["afterfxlib.dll|27.0.1.10"]
    jpeg_profile = config.exact_builds["jpeg_wrapper.dll|27.0.1.10"]
    dva_profile = config.exact_builds["dvaappsupport.dll|27.0.1.10"]
    runtime_profile = config.exact_builds["runtimeinstaller.dll|27.0.1.10"]
    uxp_profile = config.exact_builds["5.js|27.0.1.10"]
    assert runtime_profile.packed is not None

    probes = {
        af: _probe(af, af_profile.patched, "27.0.1.10"),
        jpeg: _probe(jpeg, jpeg_profile.original, None),
        dva: _probe(dva, "AB" * 32, "27.0.1.10"),
        runtime: _probe(runtime, runtime_profile.packed, "27.0.1.10"),
        uxp: _probe(uxp, uxp_profile.patched, None),
        manifest: _probe(manifest, "CD" * 32, None),
    }
    scan = _scan(
        [
            (af, "After Effects 2027", "Patched"),
            (jpeg, "After Effects 2027", "Unpatched"),
            (dva, "After Effects 2027", "Modified"),
            (runtime, "After Effects 2027", "Unpatched"),
            (uxp, "After Effects 2027", "Patched"),
            (manifest, "After Effects 2027", "Skipped"),
        ]
    )
    report = probe.build_report(
        scan,
        config,
        ledger,
        probes,
        version_lookup=lambda candidate: "27.0.1.10" if candidate.lower() == af.lower() else None,
    )
    assert report["summary"]["exit_code"] == 2
    group = report["groups"][0]
    assert (group["app"], group["build"]) == ("After Effects 2027", "27.0.1.10")
    assert group["coverage"] == {"exact": 5, "legacy": 0, "uxp": 1, "generic": 0, "none": 0}
    assert group["evidence"]["level"] == "live"
    assert "SHA-256 mismatch" in group["next"]
    by_file = {item["file"]: item for item in group["files"]}

    assert by_file["AfterFXLib.dll"]["hash_match"] == "patched"
    assert by_file["AfterFXLib.dll"]["next"] == "keep / no action"
    assert by_file["jpeg_wrapper.dll"]["hash_match"] == "original"
    assert by_file["jpeg_wrapper.dll"]["next"] == "engine patch (exact profile)"
    assert by_file["jpeg_wrapper.dll"]["version_source"] == "sibling"
    assert by_file["dvaappsupport.dll"]["hash_match"] == "other"
    assert "Tier 1 probe" in by_file["dvaappsupport.dll"]["next"]
    assert by_file["RuntimeInstaller.dll"]["hash_match"] == "original-packed"
    assert by_file["RuntimeInstaller.dll"]["next"] == "engine patch (exact profile)"
    assert by_file["5.js"]["hash_match"] == "patched"
    assert by_file["5.js"]["exact_present"] is True
    assert by_file["5.js"]["version_source"] == "sibling"
    assert by_file["manifest.json"]["coverage"] == "uxp"
    assert by_file["manifest.json"]["exact_present"] is False
    assert by_file["manifest.json"]["next"] == "leave unchanged (helper skipped)"
    assert group["profile_summary"].startswith("exact: 5/6 files")

    # A clean exact-profile result is settled and therefore returns 0.
    clean_scan = _scan([(af, "After Effects 2027", "Patched")])
    clean = probe.build_report(
        clean_scan,
        config,
        ledger,
        {af: probes[af]},
        version_lookup=lambda _: "27.0.1.10",
    )
    assert clean["summary"]["exit_code"] == 0
    assert clean["groups"][0]["next"] == "keep / no action"

    # Photoshop Elements 27.0.0.0 is the second live-verified exact build.
    pse_path = r"C:\Program Files\Adobe\Photoshop Elements 2027\PhotoshopElementsEditor.exe"
    pse_profile = config.exact_builds["photoshopelementseditor.exe|27.0.0.0"]
    pse = probe.build_report(
        _scan([(pse_path, "Photoshop Elements 2027", "Patched")]),
        config,
        ledger,
        {pse_path: _probe(pse_path, pse_profile.patched, "27.0.0.0")},
    )
    assert pse["summary"]["exit_code"] == 0
    assert pse["groups"][0]["evidence"]["level"] == "live"
    assert pse["groups"][0]["next"] == "keep / no action"

    # An exact profile which is only profile-verified needs a live smoke step.
    ame_path = r"C:\Program Files\Adobe\Adobe Media Encoder 2027\Adobe Media Encoder.exe"
    ame_profile = config.exact_builds["adobe media encoder.exe|27.0.1.6"]
    ame = probe.build_report(
        _scan([(ame_path, "Media Encoder 2027", "Patched")]),
        config,
        ledger,
        {ame_path: _probe(ame_path, ame_profile.patched, "27.0.1.6")},
    )
    assert ame["summary"]["exit_code"] == 0
    assert ame["groups"][0]["evidence"]["level"] == "profile-only"
    assert ame["groups"][0]["next"] == "live smoke"

    # A fixture-level exact build also still needs the isolated live smoke.
    ps_path = r"C:\Program Files\Adobe\Adobe Photoshop 2027\Photoshop.exe"
    ps_profile = config.exact_builds["photoshop.exe|28.0.1.8"]
    ps = probe.build_report(
        _scan([(ps_path, "Photoshop 2027", "Patched")]),
        config,
        ledger,
        {ps_path: _probe(ps_path, ps_profile.patched, "28.0.1.8")},
    )
    assert ps["groups"][0]["evidence"]["level"] == "fixture"
    assert ps["groups"][0]["next"] == "live smoke"


def test_generic_legacy_uxp_and_no_coverage() -> None:
    config = probe.load_config(probe.DEFAULT_CONFIG)
    ledger = probe.load_evidence(probe.DEFAULT_EVIDENCE)
    ae26 = r"C:\Program Files\Adobe\Adobe After Effects 2026\Support Files"
    jpeg = ae26 + r"\jpeg_wrapper.dll"
    generic = probe.analyze_file(
        {"path": jpeg, "app": "After Effects 2026", "status": "Modified"},
        config,
        _probe(jpeg, "11" * 32, None),
        lambda candidate: (
            "26.3.0.87"
            if candidate.lower() == (ae26 + r"\AfterFXLib.dll").lower()
            else None
        ),
    )
    assert generic.coverage == "generic"
    assert generic.exact_present is False
    assert generic.pattern_key == r"jpeg_wrapper.dll|Adobe After Effects 2026\Support Files\jpeg_wrapper.dll"
    assert generic.next == "Tier 1 candidate probe (generic only)"
    assert generic.version == "26.3.0.87" and generic.version_source == "sibling"

    legacy_path = ae26 + r"\AfterFXLib.dll"
    legacy = probe.analyze_file(
        {"path": legacy_path, "app": "After Effects 2026", "status": "Modified"},
        config,
        _probe(legacy_path, "22" * 32, "27.0.0.78"),
        lambda _: None,
    )
    assert legacy.coverage == "legacy"
    assert legacy.pattern_key == "afterfxlib.dll|27.0.0.78"
    assert legacy.next == "Tier 1 copy test (legacy profile)"

    ps_uxp = r"C:\Program Files\Adobe\Adobe Photoshop 2027\Required\UXP\com.adobe.nfp.gallery\js\143.js"
    uxp = probe.analyze_file(
        {"path": ps_uxp, "app": "Photoshop 2027", "status": "Patched"},
        config,
        _probe(ps_uxp, "33" * 32, None),
        lambda _: None,
    )
    assert uxp.coverage == "uxp"
    assert uxp.exact_present is False
    assert uxp.next == "keep / no action"

    # jpeg_wrapper.dll is a special CustomPatterns name, but no key matches
    # this made-up app/build. Non-special files fall back to DefaultPatterns.
    unknown_path = r"C:\Program Files\Adobe\Adobe NewApp 2027\Support Files\jpeg_wrapper.dll"
    missing_profile = probe.analyze_file(
        {"path": unknown_path, "app": "NewApp 2027", "status": "Unknown"},
        config,
        _probe(unknown_path, "44" * 32, "1.2.3.4"),
        lambda _: None,
    )
    assert missing_profile.coverage == "none"
    assert missing_profile.next == "no profile coverage: research target/profile"

    ledger_entry = probe.lookup_evidence(ledger, "Photoshop Elements", "2027.0.1.2")
    assert ledger_entry["level"] == "generic"
    assert probe.lookup_evidence(ledger, "After Effects", "26.3.0.87")["level"] == "none"


def test_human_and_json_rendering() -> None:
    config = probe.load_config(probe.DEFAULT_CONFIG)
    ledger = probe.load_evidence(probe.DEFAULT_EVIDENCE)
    path = r"C:\Program Files\Adobe\Adobe Media Encoder 2027\Adobe Media Encoder.exe"
    profile = config.exact_builds["adobe media encoder.exe|27.0.1.6"]
    report = probe.build_report(
        _scan([(path, "Media Encoder 2027", "Patched")]),
        config,
        ledger,
        {path: _probe(path, profile.patched, "27.0.1.6")},
        config_path="work/GenP-v4.2.2-UI/config.ini",
        scan_path="work/adobe-probe/scan.json",
        evidence_path="analysis/adobe_support_evidence.json",
    )
    text = probe.render_human(report)
    for expected in [
        "GenP-Auto Adobe build probe (read-only)",
        "SUMMARY",
        "Media Encoder 2027",
        "profile-only",
        "live smoke",
        "Exit 0",
    ]:
        assert expected in text, expected
    assert "FILES: Media Encoder 2027 / 27.0.1.6" in text

    ae_dir = r"C:\Program Files\Adobe\Adobe After Effects 2027\Support Files"
    af = ae_dir + r"\AfterFXLib.dll"
    af_profile = config.exact_builds["afterfxlib.dll|27.0.1.10"]
    fallback_scan = _scan([(af, "After Effects 2027", "Patched")])
    fallback = probe.build_report(
        fallback_scan,
        config,
        ledger,
        {af: _probe(af, af_profile.patched, "27.0.1.10")},
    )
    assert "AfterFXLib.dll" in probe.render_human(fallback)
    serialized = json.dumps(fallback)
    loaded = json.loads(serialized)
    assert loaded["summary"]["exit_code"] == 0
    assert loaded["groups"][0]["files"][0]["sha256_prefix"] == af_profile.patched[:12]


def test_windows_version_reader() -> None:
    if os.name != "nt":
        return
    version = probe.read_file_version(sys.executable)
    assert version and probe.NUMERIC_VERSION_RE.match(version), version
    assert probe.read_file_version(__file__) is None
    # Optional local regression for the AutoIt FileGetVersion difference:
    # the string resource says "27.0 (x001 x003)", fixed info says 27.0.0.0.
    pse = ROOT / "work" / "adobe-build-probe" / "photoshop-elements-2027" / "installed" / "Photoshop Elements 2027" / "PhotoshopElementsEditor.exe"
    if pse.is_file():
        assert probe.read_file_version(str(pse)) == "27.0.0.0"


def test_cli_errors_exit_codes_and_read_only() -> None:
    script = ROOT / "analysis" / "adobe_build_probe.py"
    env = os.environ.copy()
    with tempfile.TemporaryDirectory(prefix="adobe-probe-test-") as tmp:
        temp = Path(tmp)
        sample = temp / "sample.bin"
        sample.write_bytes(b"read-only probe fixture\n")
        original_bytes = sample.read_bytes()
        original_mtime = sample.stat().st_mtime_ns

        scan_path = temp / "scan.json"
        scan_path.write_text(
            json.dumps(_scan([(str(sample), "NewApp 2027", "Patched")])), encoding="utf-8"
        )
        result = subprocess.run(
            [sys.executable, str(script), "explain", "--scan", str(scan_path), "--json"],
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=env,
        )
        assert result.returncode == 0, result.stderr
        document = json.loads(result.stdout)
        assert document["schema"] == 1
        assert document["mode"] == "explain"
        assert document["summary"]["patched"] == 1
        assert document["summary"]["exit_code"] == 0
        assert document["groups"][0]["app"] == "NewApp 2027"

        human = subprocess.run(
            [sys.executable, str(script), "explain", "--scan", str(scan_path)],
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=env,
        )
        assert human.returncode == 0, human.stderr
        assert "GenP-Auto Adobe build probe (read-only)" in human.stdout
        assert "Exit 0: all files settled." in human.stdout

        assert sample.read_bytes() == original_bytes
        assert sample.stat().st_mtime_ns == original_mtime

        scan_path.write_text(
            json.dumps(_scan([(str(sample), "NewApp 2027", "Unknown")])), encoding="utf-8"
        )
        pending = subprocess.run(
            [sys.executable, str(script), "explain", "--scan", str(scan_path), "--json"],
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=env,
        )
        assert pending.returncode == 2, pending.stderr
        pending_doc = json.loads(pending.stdout)
        assert pending_doc["summary"]["unknown"] == 1
        assert pending_doc["summary"]["exit_code"] == 2
        assert pending_doc["groups"][0]["next"] == "Tier 1 candidate probe (1 unknown)"

        missing = subprocess.run(
            [sys.executable, str(script), "explain", "--scan", str(temp / "missing.json")],
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=env,
        )
        assert missing.returncode == 3
        assert "ERROR:" in missing.stderr

        bad_json = temp / "bad.json"
        bad_json.write_text("{", encoding="utf-8")
        invalid = subprocess.run(
            [sys.executable, str(script), "explain", "--scan", str(bad_json)],
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=env,
        )
        assert invalid.returncode == 3
        assert "invalid scan JSON" in invalid.stderr

        incomplete = temp / "incomplete.json"
        incomplete.write_text(
            json.dumps({"kind": "scan", "done": False, "files": []}), encoding="utf-8"
        )
        unfinished = subprocess.run(
            [sys.executable, str(script), "explain", "--scan", str(incomplete)],
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=env,
        )
        assert unfinished.returncode == 3

        no_command = subprocess.run(
            [sys.executable, str(script)], capture_output=True, text=True, env=env
        )
        assert no_command.returncode == 3
        help_result = subprocess.run(
            [sys.executable, str(script), "--help"], capture_output=True, text=True, env=env
        )
        assert help_result.returncode == 0
        assert "explain" in help_result.stdout


def main() -> int:
    checks = [
        ("canonical config and evidence ledger", test_canonical_inputs),
        ("Acrobat exact profiles", test_acrobat_exact_profiles),
        ("support table, config and ledger drift", test_support_table_and_config_drift),
        ("scan app family mapping", test_family_mapping),
        ("version fallback, legacy and pattern lookup", test_version_resolution_and_legacy_lookup),
        ("exact hash outcomes and file actions", test_exact_outcomes_and_actions),
        ("generic, legacy, UXP and no-coverage classification", test_generic_legacy_uxp_and_no_coverage),
        ("human and JSON rendering", test_human_and_json_rendering),
        ("Windows version resource reader", test_windows_version_reader),
        ("CLI exit codes, errors and read-only behavior", test_cli_errors_exit_codes_and_read_only),
    ]
    failures = 0
    for name, function in checks:
        try:
            function()
            print(f"PASS: {name}")
        except Exception:
            failures += 1
            print(f"FAIL: {name}")
            traceback.print_exc()
    print(f"FAILURES: {failures}")
    print("RESULT: " + ("PASS" if failures == 0 else "FAIL"))
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())

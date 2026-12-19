#!/usr/bin/env python3
"""Read-only Adobe build coverage reporter.

Phase 1 of docs/ADOBE_BUILD_VALIDATION_PLAN.md. The tool reads an existing
GenP-Auto -ui-scan JSON, the canonical config.ini and the reviewed support
evidence ledger. It does not write to any scanned file or start an app.
"""

from __future__ import annotations

import argparse
import configparser
import ctypes
import hashlib
import json
import ntpath
import os
import re
import sys
from collections import Counter
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Callable, Mapping


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_CONFIG = ROOT / "work" / "GenP-v4.2.2-UI" / "config.ini"
DEFAULT_EVIDENCE = ROOT / "analysis" / "adobe_support_evidence.json"

PENDING_STATUSES = frozenset({"Unpatched", "Modified", "Unknown", "Missing"})
EVIDENCE_LEVELS = frozenset({"live", "fixture", "profile-only", "generic"})
NUMERIC_VERSION_RE = re.compile(r"^\d+\.\d+\.\d+\.\d+$")
HEX64_RE = re.compile(r"^[0-9A-Fa-f]{64}$")
AE_SUPPORT_ROOT_RE = re.compile(
    r"^(.*\\Adobe After Effects [^\\]+\\Support Files\\)", re.IGNORECASE
)
PROGRAM_FILES_RE = re.compile(
    r"^[A-Za-z]:\\Program Files( \(x86\))?\\", re.IGNORECASE
)

# Versioned CustomPatterns keys which the AutoIt engine chooses through a
# legacy, version-specific branch instead of [ExactBuilds]. Keep this table
# aligned with patch-profiles.au3 and patch-engine.au3.
LEGACY_VERSION_GATES = {
    "afterfxlib.dll": frozenset({"27.0.0.78"}),
    "illustrator.exe": frozenset({"31.0.0.84"}),
    "adobe premiere pro.exe": frozenset({"27.0.0.88", "26.5.2.5"}),
    "adobe media encoder.exe": frozenset({"27.0.0.72"}),
    "photoshop.exe": frozenset({"28.0.0.20", "27.11.0.26"}),
    "lightroom_classic.exe": frozenset({"16.0.0.13", "16.0.1.1", "15.6.0.2"}),
    "lightroom_cc.exe": frozenset({"10.0.0.0"}),
    "public.dll": frozenset({"22.0.0.104", "21.6.0.57"}),
    "appspanelbl.dll": frozenset({"4.9.0.515"}),
    "containerbl.dll": frozenset({"4.9.0.515"}),
    "hdpim.dll": frozenset({"4.3.0.256", "4.9.0.515"}),
}


class ProbeError(Exception):
    """A usage or input error that maps to exit code 3."""


class ProbeArgumentParser(argparse.ArgumentParser):
    def error(self, message: str) -> None:
        self.print_usage(sys.stderr)
        self.exit(3, f"{self.prog}: error: {message}\n")


@dataclass(frozen=True)
class ExactProfile:
    key: str
    original: str
    patched: str
    packed: str | None = None

    def classify(self, digest: str | None) -> str:
        if not digest:
            return "unavailable"
        value = digest.upper()
        if value == self.patched:
            return "patched"
        if value == self.original:
            return "original"
        if self.packed is not None and value == self.packed:
            return "original-packed"
        return "other"


@dataclass(frozen=True)
class PatternSet:
    key: str
    patterns: tuple[str, ...]


@dataclass(frozen=True)
class PatchConfig:
    path: Path
    version: str
    default_path: str
    exact_builds: Mapping[str, ExactProfile]
    custom_patterns: Mapping[str, PatternSet]
    default_patterns: tuple[str, ...]
    patch_count: int


@dataclass(frozen=True)
class EvidenceLedger:
    path: Path
    updated: str
    entries: Mapping[str, dict]


@dataclass(frozen=True)
class FileProbeInfo:
    exists: bool = False
    sha256: str | None = None
    raw_version: str | None = None
    error: str = ""


@dataclass
class FileReport:
    path: str
    app: str
    file: str
    scan_status: str
    exists: bool
    read_error: str
    raw_version: str | None
    version: str | None
    version_source: str
    sha256: str | None
    sha256_prefix: str | None
    exact_present: bool
    exact_key: str | None
    hash_match: str | None
    coverage: str
    profile: str
    pattern_key: str | None
    patterns: list[str]
    next: str


def _unquote(value: str | None) -> str:
    if value is None:
        return ""
    return value.strip().strip('"').strip("'").strip()


def _parse_csv(value: str) -> tuple[str, ...]:
    parts = []
    for item in value.split(","):
        cleaned = _unquote(item.strip())
        if cleaned:
            parts.append(cleaned)
    return tuple(parts)


def load_config(path: Path) -> PatchConfig:
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    try:
        with path.open("r", encoding="utf-8-sig") as handle:
            cp.read_file(handle)
    except OSError as exc:
        raise ProbeError(f"cannot read config: {path}: {exc}") from exc
    except configparser.Error as exc:
        raise ProbeError(f"invalid config: {path}: {exc}") from exc

    required = ("Info", "Default", "ExactBuilds", "CustomPatterns", "Patches")
    missing = [name for name in required if not cp.has_section(name)]
    if missing:
        raise ProbeError(f"config is missing sections: {', '.join(missing)}")

    exact_builds: dict[str, ExactProfile] = {}
    for key, raw_value in cp.items("ExactBuilds"):
        if "|" not in key:
            raise ProbeError(f"invalid ExactBuilds key: {key}")
        name, version = key.rsplit("|", 1)
        if not name or not NUMERIC_VERSION_RE.match(version):
            raise ProbeError(f"invalid ExactBuilds key: {key}")
        hashes = [item.strip().upper() for item in raw_value.split("|") if item.strip()]
        if len(hashes) == 2:
            original, patched = hashes
            packed = None
        elif len(hashes) == 3:
            packed, patched, original = hashes
        else:
            raise ProbeError(f"ExactBuilds entry needs 2 or 3 hashes: {key}")
        if any(not HEX64_RE.match(item) for item in hashes):
            raise ProbeError(f"ExactBuilds entry has a non-SHA-256 value: {key}")
        if original == patched:
            raise ProbeError(f"ExactBuilds original and patched hashes are equal: {key}")
        exact_builds[key.lower()] = ExactProfile(key, original, patched, packed)

    custom_patterns: dict[str, PatternSet] = {}
    for key, raw_value in cp.items("CustomPatterns"):
        patterns = _parse_csv(raw_value)
        if patterns:
            custom_patterns[key.lower()] = PatternSet(key, patterns)

    default_patterns = _parse_csv(
        cp.get("DefaultPatterns", "Values", fallback="")
    )
    version = _unquote(cp.get("Info", "ConfigVer", fallback=""))
    if not version:
        raise ProbeError("config has no ConfigVer")
    default_path = _unquote(cp.get("Default", "Path", fallback=""))
    custom_default = _unquote(cp.get("Custom_Default", "Path", fallback=""))
    use_custom_default = _unquote(
        cp.get("Options", "UseCustomDefault", fallback="0")
    )
    if use_custom_default == "1" and custom_default:
        default_path = custom_default

    return PatchConfig(
        path=path,
        version=version,
        default_path=default_path,
        exact_builds=exact_builds,
        custom_patterns=custom_patterns,
        default_patterns=default_patterns,
        patch_count=len(cp.options("Patches")),
    )


def load_evidence(path: Path, root: Path = ROOT) -> EvidenceLedger:
    try:
        document = json.loads(path.read_text(encoding="utf-8-sig"))
    except OSError as exc:
        raise ProbeError(f"cannot read evidence ledger: {path}: {exc}") from exc
    except json.JSONDecodeError as exc:
        raise ProbeError(f"invalid evidence ledger JSON: {path}: {exc}") from exc
    if not isinstance(document, dict) or document.get("schema") != 1:
        raise ProbeError("evidence ledger must be an object with schema 1")
    raw_entries = document.get("entries")
    if not isinstance(raw_entries, dict) or not raw_entries:
        raise ProbeError("evidence ledger needs a non-empty entries object")

    entries: dict[str, dict] = {}
    for key, raw in raw_entries.items():
        app, separator, build = key.rpartition("|")
        if not separator or not app or not build:
            raise ProbeError(f"invalid evidence ledger key: {key}")
        if not isinstance(raw, dict):
            raise ProbeError(f"evidence ledger entry must be an object: {key}")
        level = raw.get("level")
        if level not in EVIDENCE_LEVELS:
            raise ProbeError(f"invalid evidence level for {key}: {level!r}")
        references = raw.get("references")
        if not isinstance(references, list) or not references:
            raise ProbeError(f"evidence entry needs at least one reference: {key}")
        for reference in references:
            if not isinstance(reference, str) or not reference.strip():
                raise ProbeError(f"invalid evidence reference for {key}")
            relative = reference.split("#", 1)[0]
            if not (root / relative).is_file():
                raise ProbeError(f"evidence reference does not exist for {key}: {reference}")
        note = raw.get("note", "")
        if not isinstance(note, str):
            raise ProbeError(f"evidence note must be text for {key}")
        entries[key] = {
            "level": level,
            "note": note,
            "references": list(references),
        }

    updated = document.get("updated", "")
    if not isinstance(updated, str):
        raise ProbeError("evidence ledger updated field must be text")
    return EvidenceLedger(path=path, updated=updated, entries=entries)


def load_scan(path: Path) -> dict:
    try:
        document = json.loads(path.read_text(encoding="utf-8-sig"))
    except OSError as exc:
        raise ProbeError(f"cannot read scan JSON: {path}: {exc}") from exc
    except json.JSONDecodeError as exc:
        raise ProbeError(f"invalid scan JSON: {path}: {exc}") from exc
    if not isinstance(document, dict):
        raise ProbeError("scan JSON must be an object")
    if document.get("kind") not in ("scan", "patch"):
        raise ProbeError("input JSON is not a GenP-Auto scan result")
    if document.get("done") is not True:
        raise ProbeError("scan JSON is not complete (done is not true)")
    files = document.get("files")
    if not isinstance(files, list):
        raise ProbeError("scan JSON has no files array")
    clean_files = []
    seen: set[str] = set()
    for index, entry in enumerate(files):
        if not isinstance(entry, dict):
            raise ProbeError(f"scan file entry {index} is not an object")
        for field in ("path", "app", "status"):
            if not isinstance(entry.get(field), str) or not entry[field].strip():
                raise ProbeError(f"scan file entry {index} has no {field}")
        path_key = entry["path"].lower()
        if path_key in seen:
            raise ProbeError(f"duplicate scan path: {entry['path']}")
        seen.add(path_key)
        clean_files.append(
            {"path": entry["path"], "app": entry["app"], "status": entry["status"]}
        )
    return {
        "kind": document["kind"],
        "done": True,
        "message": str(document.get("message", "")),
        "changed": document.get("changed", 0),
        "files": clean_files,
    }


def read_file_version(path: str) -> str | None:
    """Read the Windows FileVersion string, falling back to fixed version data."""
    if os.name != "nt":
        return None
    try:
        from ctypes import wintypes

        version = ctypes.WinDLL("version", use_last_error=True)
        version.GetFileVersionInfoSizeW.argtypes = [
            wintypes.LPCWSTR,
            ctypes.POINTER(wintypes.DWORD),
        ]
        version.GetFileVersionInfoSizeW.restype = wintypes.DWORD
        version.GetFileVersionInfoW.argtypes = [
            wintypes.LPCWSTR,
            wintypes.DWORD,
            wintypes.DWORD,
            wintypes.LPVOID,
        ]
        version.GetFileVersionInfoW.restype = wintypes.BOOL
        version.VerQueryValueW.argtypes = [
            wintypes.LPVOID,
            wintypes.LPCWSTR,
            ctypes.POINTER(ctypes.c_void_p),
            ctypes.POINTER(wintypes.UINT),
        ]
        version.VerQueryValueW.restype = wintypes.BOOL

        ignored = wintypes.DWORD(0)
        size = version.GetFileVersionInfoSizeW(path, ctypes.byref(ignored))
        if not size:
            return None
        buffer = ctypes.create_string_buffer(size)
        if not version.GetFileVersionInfoW(path, 0, size, buffer):
            return None

        pointer = ctypes.c_void_p()
        length = wintypes.UINT(0)
        if version.VerQueryValueW(
            buffer,
            "\\VarFileInfo\\Translation",
            ctypes.byref(pointer),
            ctypes.byref(length),
        ) and length.value >= 4:
            data = ctypes.string_at(pointer.value, length.value)
            language = int.from_bytes(data[:2], "little")
            code_page = int.from_bytes(data[2:4], "little")
            query = f"\\StringFileInfo\\{language:04x}{code_page:04x}\\FileVersion"
            text_pointer = ctypes.c_void_p()
            text_length = wintypes.UINT(0)
            if version.VerQueryValueW(
                buffer, query, ctypes.byref(text_pointer), ctypes.byref(text_length)
            ) and text_length.value:
                text = ctypes.wstring_at(text_pointer.value).strip("\0").strip()
                if text:
                    return text

        fixed_pointer = ctypes.c_void_p()
        fixed_length = wintypes.UINT(0)
        if version.VerQueryValueW(
            buffer, "\\", ctypes.byref(fixed_pointer), ctypes.byref(fixed_length)
        ) and fixed_length.value >= 16:
            raw = ctypes.string_at(fixed_pointer.value, 16)
            file_ms = int.from_bytes(raw[8:12], "little")
            file_ls = int.from_bytes(raw[12:16], "little")
            text = (
                f"{file_ms >> 16}.{file_ms & 0xffff}."
                f"{file_ls >> 16}.{file_ls & 0xffff}"
            )
            if text != "0.0.0.0":
                return text
    except (AttributeError, OSError, ValueError):
        return None
    return None


def sha256_file(path: str) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        while True:
            chunk = handle.read(4 * 1024 * 1024)
            if not chunk:
                break
            digest.update(chunk)
    return digest.hexdigest().upper()


def collect_probes(paths: list[str]) -> dict[str, FileProbeInfo]:
    probes: dict[str, FileProbeInfo] = {}
    for path in dict.fromkeys(paths):
        if not os.path.isfile(path):
            probes[path] = FileProbeInfo(exists=False, error="not found")
            continue
        try:
            digest = sha256_file(path)
        except OSError as exc:
            probes[path] = FileProbeInfo(
                exists=True,
                raw_version=read_file_version(path),
                error=str(exc),
            )
            continue
        probes[path] = FileProbeInfo(
            exists=True,
            sha256=digest,
            raw_version=read_file_version(path),
        )
    return probes


def resolve_version(
    path: str,
    raw_version: str | None,
    version_lookup: Callable[[str], str | None],
) -> tuple[str | None, str]:
    raw = (raw_version or "").strip()
    if NUMERIC_VERSION_RE.match(raw) and raw != "0.0.0.0":
        return raw, "file"
    match = AE_SUPPORT_ROOT_RE.match(path)
    if match:
        sibling = match.group(1) + "AfterFXLib.dll"
        sibling_version = (version_lookup(sibling) or "").strip()
        if (
            NUMERIC_VERSION_RE.match(sibling_version)
            and sibling_version != "0.0.0.0"
        ):
            return sibling_version, "sibling"
    return None, "none"


def configured_basename(path: str, actual_basename: str) -> str:
    name = actual_basename.lower()
    if name == "lightroom.exe":
        lower = path.lower()
        if "\\adobe lightroom classic\\" in lower:
            return "lightroom_classic.exe"
        if "\\adobe lightroom cc\\" in lower:
            return "lightroom_cc.exe"
    return name


def legacy_version_key(
    config: PatchConfig, mapped_name: str, raw_version: str | None
) -> str | None:
    if not raw_version:
        return None
    versions = LEGACY_VERSION_GATES.get(mapped_name)
    if versions is None or raw_version not in versions:
        return None
    pattern_set = config.custom_patterns.get(f"{mapped_name}|{raw_version}".lower())
    return pattern_set.key if pattern_set else None


def lookup_pattern_set(
    config: PatchConfig, path: str, mapped_name: str
) -> tuple[str, tuple[str, ...]] | None:
    is_special = any(
        pattern_set.key.split("|", 1)[0].lower() == mapped_name
        for pattern_set in config.custom_patterns.values()
    )
    if not is_special:
        if config.default_patterns:
            return "DefaultPatterns", config.default_patterns
        return None

    candidates: list[str] = []
    default_root = config.default_path.rstrip("\\/")
    if default_root and path.lower().startswith(default_root.lower() + "\\"):
        relative = path[len(default_root) + 1 :]
        candidates.append(f"{mapped_name}|{relative}")
    pf_relative = PROGRAM_FILES_RE.sub("", path, count=1)
    if pf_relative != path:
        candidates.append(f"{mapped_name}|{pf_relative}")
    candidates.append(mapped_name)

    for candidate in candidates:
        pattern_set = config.custom_patterns.get(candidate.lower())
        if pattern_set is not None:
            return pattern_set.key, pattern_set.patterns
    return None


def support_family(app: str) -> str:
    value = app.strip()
    if re.search(r"(?i)^Elements \d{4} Organizer$", value):
        return "Photoshop Elements"
    value = re.sub(r"(?i)\s+\d{4}\s+\(Beta\)$", " Beta", value)
    value = re.sub(r"(?i)\s+Beta\s+\d{4}$", " Beta", value)
    value = re.sub(r"(?i)\s+\d{4}$", "", value)
    if value.lower() == "bridge" or value.lower().startswith("bridge "):
        return "Adobe Bridge"
    if value.startswith("Adobe ") and value != "Adobe Bridge":
        value = value[len("Adobe ") :]
    return value


def lookup_evidence(ledger: EvidenceLedger, family: str, build: str) -> dict:
    if build != "unknown":
        entry = ledger.entries.get(f"{family}|{build}")
        if entry is not None:
            return entry
    entry = ledger.entries.get(f"{family}|*")
    if entry is not None:
        return entry
    return {"level": "none", "note": "", "references": []}


def _file_next(report: FileReport, probe: FileProbeInfo) -> str:
    if not probe.exists:
        return "missing: rescan or inspect copy"
    if probe.error:
        return "unreadable: check access or inspect copy"
    if report.coverage == "exact":
        if report.hash_match == "patched":
            if report.scan_status == "Patched":
                return "keep / no action"
            return "stale scan: hash already matches patched profile"
        if report.hash_match in ("original", "original-packed"):
            if report.scan_status in PENDING_STATUSES:
                return "engine patch (exact profile)"
            return "stale scan: exact original hash, rescan"
        if report.hash_match == "other":
            return "hash differs: preserve; Tier 1 probe"
        return "read access required to verify SHA-256"

    if report.scan_status == "Patched":
        return "keep / no action"
    if report.scan_status == "Not required":
        return "keep / no action (not required)"
    if report.scan_status == "Skipped":
        return "leave unchanged (helper skipped)"
    if report.scan_status == "Unverified":
        return "no applicable patch; Tier 1 review"
    if report.scan_status == "Unsupported":
        if report.coverage == "none":
            return "no profile coverage: add target/profile"
        return "no verified profile: Tier 1 candidate probe"
    if report.scan_status == "Missing":
        return "missing: rescan"
    if report.scan_status in PENDING_STATUSES:
        if report.coverage == "legacy":
            return "Tier 1 copy test (legacy profile)"
        if report.coverage == "uxp":
            return "Tier 1 UXP probe"
        if report.coverage == "generic":
            return "Tier 1 candidate probe (generic only)"
        return "no profile coverage: research target/profile"
    return "review scan status"


def _empty_counts() -> dict[str, int]:
    return {
        "total": 0,
        "patched": 0,
        "needed": 0,
        "unknown": 0,
        "unverified": 0,
        "skipped": 0,
        "not_required": 0,
        "unsupported": 0,
        "other": 0,
    }


def _count_statuses(files: list[FileReport]) -> dict[str, int]:
    counts = _empty_counts()
    for report in files:
        counts["total"] += 1
        status = report.scan_status
        if status == "Patched":
            counts["patched"] += 1
        elif status in ("Unpatched", "Modified"):
            counts["needed"] += 1
        elif status == "Unknown":
            counts["unknown"] += 1
        elif status == "Unverified":
            counts["unverified"] += 1
        elif status == "Skipped":
            counts["skipped"] += 1
        elif status == "Not required":
            counts["not_required"] += 1
        elif status == "Unsupported":
            counts["unsupported"] += 1
        else:
            counts["other"] += 1
    return counts


def _pending_detail(counts: dict[str, int]) -> str:
    parts = []
    if counts["needed"]:
        parts.append(f"{counts['needed']} needed")
    unknown = counts["unknown"] + counts["other"]
    if unknown:
        parts.append(f"{unknown} unknown")
    return ", ".join(parts)


def _group_next(
    files: list[FileReport],
    counts: dict[str, int],
    probe_errors: int,
    exact_count: int,
    evidence_level: str,
) -> str:
    if probe_errors:
        return "restore read access or inspect copies"
    if counts["needed"] or counts["unknown"] or counts["other"]:
        if any(
            report.coverage == "exact" and report.hash_match == "other"
            for report in files
        ):
            return "review SHA-256 mismatch; preserve files (Tier 1)"
        if any(
            report.coverage == "exact"
            and report.hash_match in ("original", "original-packed")
            and report.scan_status in PENDING_STATUSES
            for report in files
        ):
            return "engine patch (exact profile)"
        pending = [
            report for report in files if report.scan_status in PENDING_STATUSES
        ]
        if pending and any(
            report.coverage in ("legacy", "uxp", "generic") for report in pending
        ):
            return f"Tier 1 candidate probe ({_pending_detail(counts)})"
        return f"no profile coverage: research {_pending_detail(counts)}"
    if any(
        report.coverage == "exact"
        and report.hash_match in ("original", "original-packed")
        for report in files
    ):
        return "rescan: exact original hash present"
    if counts["unsupported"]:
        return "no verified profile: Tier 1 candidate probe"
    if counts["unverified"]:
        return "no applicable patch: Tier 1 review"
    if counts["patched"]:
        if exact_count:
            if evidence_level == "live":
                return "keep / no action"
            if evidence_level in ("fixture", "profile-only"):
                return "live smoke"
            if evidence_level == "generic":
                return "review evidence: generic only"
            return "add reviewed evidence entry"
        return "keep / no action"
    return "keep / no action"


def _profile_summary(coverage_counts: Counter, total: int) -> str:
    parts = []
    if coverage_counts["exact"]:
        parts.append(f"exact: {coverage_counts['exact']}/{total} files")
    for name in ("legacy", "uxp", "generic", "none"):
        if coverage_counts[name]:
            parts.append(f"{name}: {coverage_counts[name]}")
    return ", ".join(parts) if parts else "none"


def _display_path(path: Path | str) -> str:
    try:
        return Path(path).resolve().relative_to(ROOT).as_posix()
    except (OSError, ValueError):
        return str(path)


def analyze_file(
    entry: dict,
    config: PatchConfig,
    probe: FileProbeInfo,
    version_lookup: Callable[[str], str | None],
) -> FileReport:
    path = entry["path"]
    actual_basename = ntpath.basename(path)
    actual_lower = actual_basename.lower()
    mapped_name = configured_basename(path, actual_basename)
    raw_version = probe.raw_version
    version, version_source = resolve_version(path, raw_version, version_lookup)

    exact_profile = None
    if version:
        exact_profile = config.exact_builds.get(f"{actual_lower}|{version}".lower())

    hash_match = None
    pattern_key = None
    patterns: list[str] = []
    if exact_profile is not None:
        coverage = "exact"
        hash_match = exact_profile.classify(probe.sha256)
        profile = f"exact: {exact_profile.key}"
        exact_key = exact_profile.key
    else:
        exact_key = None
        legacy_key = legacy_version_key(config, mapped_name, raw_version)
        if legacy_key is not None:
            coverage = "legacy"
            pattern_key = legacy_key
            patterns = list(config.custom_patterns[legacy_key.lower()].patterns)
            profile = f"legacy: {legacy_key}"
        elif actual_lower.endswith((".js", ".json")):
            coverage = "uxp"
            profile = (
                "uxp: manifest helper"
                if actual_lower == "manifest.json"
                else "uxp: content-aware"
            )
        else:
            pattern = lookup_pattern_set(config, path, mapped_name)
            if pattern is not None:
                coverage = "generic"
                pattern_key, found_patterns = pattern
                patterns = list(found_patterns)
                profile = f"generic: {pattern_key}"
            else:
                coverage = "none"
                profile = "none"

    report = FileReport(
        path=path,
        app=entry["app"],
        file=actual_basename,
        scan_status=entry["status"],
        exists=probe.exists,
        read_error=probe.error,
        raw_version=raw_version,
        version=version,
        version_source=version_source,
        sha256=probe.sha256,
        sha256_prefix=probe.sha256[:12] if probe.sha256 else None,
        exact_present=exact_key is not None,
        exact_key=exact_key,
        hash_match=hash_match,
        coverage=coverage,
        profile=profile,
        pattern_key=pattern_key,
        patterns=patterns,
        next="",
    )
    report.next = _file_next(report, probe)
    return report


def build_report(
    scan: dict,
    config: PatchConfig,
    ledger: EvidenceLedger,
    probes: Mapping[str, FileProbeInfo],
    *,
    config_path: Path | str | None = None,
    scan_path: Path | str | None = None,
    evidence_path: Path | str | None = None,
    version_lookup: Callable[[str], str | None] | None = None,
) -> dict:
    if version_lookup is None:
        def version_lookup(candidate: str) -> str | None:
            probe = probes.get(candidate)
            if probe is not None:
                return probe.raw_version
            return read_file_version(candidate)

    reports: list[FileReport] = []
    for entry in scan["files"]:
        probe = probes.get(entry["path"], FileProbeInfo(False, error="not probed"))
        reports.append(analyze_file(entry, config, probe, version_lookup))

    grouped: dict[tuple[str, str], list[FileReport]] = {}
    for report in reports:
        grouped.setdefault((report.app, report.version or "unknown"), []).append(report)

    groups = []
    for (app, build), group_files in sorted(
        grouped.items(), key=lambda item: (item[0][0].lower(), item[0][1])
    ):
        group_files = sorted(
            group_files, key=lambda item: (item.file.lower(), item.path.lower())
        )
        counts = _count_statuses(group_files)
        coverage = Counter(report.coverage for report in group_files)
        exact_count = coverage["exact"]
        family = support_family(app)
        evidence = lookup_evidence(ledger, family, build)
        probe_errors = sum(1 for report in group_files if report.read_error)
        groups.append(
            {
                "app": app,
                "family": family,
                "build": build,
                "profile_summary": _profile_summary(coverage, len(group_files)),
                "coverage": {
                    name: coverage[name]
                    for name in ("exact", "legacy", "uxp", "generic", "none")
                },
                "evidence": evidence,
                "counts": counts,
                "next": _group_next(
                    group_files, counts, probe_errors, exact_count, evidence["level"]
                ),
                "files": [asdict(report) for report in group_files],
            }
        )

    counts = _count_statuses(reports)
    probe_errors = sum(1 for report in reports if report.read_error)
    unresolved = counts["needed"] + counts["unknown"] + counts["other"] + probe_errors
    exit_code = 2 if unresolved else 0
    return {
        "schema": 1,
        "mode": "explain",
        "config": {
            "path": _display_path(config_path or config.path),
            "version": config.version,
            "exact_builds": len(config.exact_builds),
            "custom_patterns": len(config.custom_patterns),
            "patches": config.patch_count,
        },
        "scan": {
            "path": _display_path(scan_path) if scan_path is not None else None,
            "kind": scan["kind"],
            "done": scan["done"],
            "message": scan["message"],
            "changed": scan["changed"],
            "files": len(reports),
        },
        "evidence": {
            "path": _display_path(evidence_path or ledger.path),
            "updated": ledger.updated,
        },
        "summary": {
            **counts,
            "groups": len(groups),
            "probe_errors": probe_errors,
            "exit_code": exit_code,
        },
        "groups": groups,
    }


def _format_table(headers: list[str], rows: list[list[str]]) -> list[str]:
    widths = [len(header) for header in headers]
    for row in rows:
        for index, cell in enumerate(row):
            widths[index] = max(widths[index], len(str(cell)))
    lines = []
    header_line = "  ".join(
        header.ljust(widths[index]) for index, header in enumerate(headers)
    ).rstrip()
    lines.append(header_line)
    lines.append("  ".join("-" * width for width in widths))
    for row in rows:
        lines.append(
            "  ".join(str(cell).ljust(widths[index]) for index, cell in enumerate(row)).rstrip()
        )
    return lines


def _relative_file_labels(files: list[dict]) -> dict[str, str]:
    directories = [ntpath.dirname(item["path"]) for item in files]
    try:
        common = ntpath.commonpath(directories)
    except ValueError:
        common = ""
    labels: dict[str, str] = {}
    for item in files:
        if common:
            try:
                label = ntpath.relpath(item["path"], common)
            except ValueError:
                label = item["file"]
        else:
            label = item["file"]
        labels[item["path"]] = label.replace("\\", "/")
    return labels


def render_human(report: dict) -> str:
    lines = ["GenP-Auto Adobe build probe (read-only)"]
    config = report["config"]
    scan = report["scan"]
    evidence = report["evidence"]
    summary = report["summary"]
    lines.append(f"Config: {config['path']} (ConfigVer {config['version']})")
    scan_path = scan["path"] or "(in-memory scan)"
    lines.append(
        f"Scan: {scan_path} ({scan['files']} files, {scan['kind']}, changed={scan['changed']})"
    )
    lines.append(f"Evidence ledger: {evidence['path']} (updated {evidence['updated']})")
    lines.append(
        "Status: "
        f"{summary['patched']} patched, {summary['needed']} needed, "
        f"{summary['unknown']} unknown, {summary['skipped']} skipped, "
        f"{summary['unverified']} unverified, {summary['unsupported']} unsupported, "
        f"{summary['not_required']} not required, {summary['other']} other; "
        f"probe errors: {summary['probe_errors']}"
    )
    lines.append("")
    lines.append("SUMMARY")
    overview_rows = [
        [
            group["app"],
            group["build"],
            group["profile_summary"],
            group["evidence"]["level"],
            group["next"],
        ]
        for group in report["groups"]
    ]
    lines.extend(
        _format_table(["APP", "BUILD", "PROFILE", "EVIDENCE", "NEXT"], overview_rows)
    )

    sibling_fallback_seen = False
    for group in report["groups"]:
        lines.append("")
        lines.append(f"FILES: {group['app']} / {group['build']}")
        rows = []
        labels = _relative_file_labels(group["files"])
        for item in group["files"]:
            if item["version"]:
                version = item["version"]
                if item["version_source"] == "sibling":
                    version += "*"
                    sibling_fallback_seen = True
            else:
                version = item["raw_version"] or "-"
            rows.append(
                [
                    labels[item["path"]],
                    version,
                    item["sha256_prefix"] or "-",
                    "yes" if item["exact_present"] else "no",
                    item["profile"],
                    item["hash_match"] or "-",
                    item["scan_status"],
                    item["next"],
                ]
            )
        lines.extend(
            _format_table(
                ["FILE", "VERSION", "SHA-256", "EXACT", "PROFILE", "HASH", "SCAN", "NEXT"],
                rows,
            )
        )

    if sibling_fallback_seen:
        lines.append("")
        lines.append(
            "* Version from the AfterFXLib.dll sibling fallback used for "
            "versionless After Effects files."
        )
    lines.append("")
    if summary["exit_code"] == 0:
        lines.append("Exit 0: all files settled.")
    else:
        lines.append(
            "Exit 2: pending, unknown or unreadable files remain; see NEXT above."
        )
    return "\n".join(lines)


def explain(
    scan_path: Path,
    config_path: Path,
    evidence_path: Path,
    with_json: bool,
) -> tuple[str, int]:
    scan = load_scan(scan_path)
    config = load_config(config_path)
    ledger = load_evidence(evidence_path)
    probes = collect_probes([entry["path"] for entry in scan["files"]])
    report = build_report(
        scan,
        config,
        ledger,
        probes,
        config_path=config_path,
        scan_path=scan_path,
        evidence_path=evidence_path,
    )
    if with_json:
        text = json.dumps(report, indent=2, ensure_ascii=False)
    else:
        text = render_human(report)
    return text, report["summary"]["exit_code"]


def build_parser() -> ProbeArgumentParser:
    parser = ProbeArgumentParser(
        prog="adobe_build_probe.py",
        description=(
            "Explain Adobe build coverage from a read-only GenP-Auto -ui-scan JSON "
            "and the reviewed evidence ledger."
        ),
    )
    subcommands = parser.add_subparsers(
        dest="command", required=True, parser_class=ProbeArgumentParser
    )
    explain_parser = subcommands.add_parser(
        "explain", help="group scanned files by app/build and show coverage and next steps"
    )
    explain_parser.add_argument("--scan", required=True, help="JSON written by GenP-clitest.exe -ui-scan")
    explain_parser.add_argument(
        "--config",
        default=str(DEFAULT_CONFIG),
        help="config.ini to read (default: the canonical work/GenP-v4.2.2-UI/config.ini)",
    )
    explain_parser.add_argument(
        "--evidence",
        default=str(DEFAULT_EVIDENCE),
        help="reviewed support evidence ledger (default: analysis/adobe_support_evidence.json)",
    )
    explain_parser.add_argument("--json", action="store_true", help="print machine-readable JSON")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        text, exit_code = explain(
            Path(args.scan),
            Path(args.config),
            Path(args.evidence),
            bool(args.json),
        )
    except ProbeError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 3
    print(text)
    return exit_code


if __name__ == "__main__":
    raise SystemExit(main())

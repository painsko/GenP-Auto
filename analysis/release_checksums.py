"""Create or verify SHA256SUMS.txt for a future GenP-Auto release.

The manifest covers the two public release packages and is intended to be
uploaded to GitHub Releases as SHA256SUMS.txt. This helper only reads local
release files and writes the local manifest. It never contacts GitHub or
changes a release.
"""
from __future__ import annotations

import argparse
import hashlib
import os
import re
import sys
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
SOURCE = Path("work") / "GenP-v4.2.2-UI" / "GenP-v4.2.2.au3"
MANIFEST_NAME = "SHA256SUMS.txt"
_VERSION_RE = re.compile(r"^\d+(?:\.\d+)+$")


class ReleaseChecksumError(Exception):
    """Raised when release inputs are incomplete or inconsistent."""


def source_version(root: Path = ROOT) -> str:
    source = root / SOURCE
    try:
        text = source.read_text(encoding="utf-8-sig")
    except OSError as exc:
        raise ReleaseChecksumError(f"cannot read {SOURCE}: {exc}") from exc
    match = re.search(r'Global\s+\$g_Version\s*=\s*"([^"]+)"', text)
    if not match:
        raise ReleaseChecksumError(f"could not read g_Version from {SOURCE}")
    version = match.group(1)
    if not _VERSION_RE.fullmatch(version):
        raise ReleaseChecksumError(f"unsupported version in {SOURCE}: {version!r}")
    return version


def normalise_version(raw: str) -> str:
    version = raw.strip()
    if version[:1] in ("v", "V"):
        version = version[1:]
    if not _VERSION_RE.fullmatch(version):
        raise ReleaseChecksumError(f"invalid release version: {raw!r}")
    return version


def release_asset_paths(root: Path, version: str) -> list[Path]:
    names = (
        f"GenP-Auto-Setup-v{version}.exe",
        f"GenP-Auto-v{version}.zip",
    )
    paths = [root / name for name in names]
    missing = [path.name for path in paths if not path.is_file()]
    if missing:
        raise ReleaseChecksumError("missing release package(s): " + ", ".join(missing))
    empty = [path.name for path in paths if path.stat().st_size == 0]
    if empty:
        raise ReleaseChecksumError("empty release package(s): " + ", ".join(empty))
    notes = root / "docs" / f"RELEASE_NOTES_v{version}.md"
    if not notes.is_file():
        raise ReleaseChecksumError(f"missing release notes: {notes.relative_to(root)}")
    return paths


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def manifest_text(root: Path, version: str) -> str:
    lines = [
        f"{sha256_file(path)}  {path.name}"
        for path in release_asset_paths(root, version)
    ]
    return "\n".join(sorted(lines)) + "\n"


def write_manifest(root: Path, version: str) -> tuple[Path, str]:
    text = manifest_text(root, version)
    target = root / MANIFEST_NAME
    handle, temp_name = tempfile.mkstemp(
        prefix=f".{MANIFEST_NAME}.", suffix=".tmp", dir=str(root)
    )
    try:
        with os.fdopen(handle, "w", encoding="ascii", newline="\n") as stream:
            stream.write(text)
        os.replace(temp_name, target)
    except BaseException:
        try:
            os.unlink(temp_name)
        except OSError:
            pass
        raise
    return target, text


def check_manifest(root: Path, version: str) -> Path:
    target = root / MANIFEST_NAME
    try:
        actual = target.read_text(encoding="ascii")
    except OSError as exc:
        raise ReleaseChecksumError(f"cannot read {MANIFEST_NAME}: {exc}") from exc
    expected = manifest_text(root, version)
    if actual.replace("\r\n", "\n") != expected:
        raise ReleaseChecksumError(
            f"{MANIFEST_NAME} does not match the local release packages; "
            "regenerate it before publishing"
        )
    return target


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Create or verify SHA256SUMS.txt for GenP-Auto release packages."
    )
    parser.add_argument(
        "--version",
        help="expected version (leading 'v' allowed); default: source g_Version",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="verify the existing manifest without writing it",
    )
    args = parser.parse_args(argv)
    try:
        detected = source_version(ROOT)
        requested = normalise_version(args.version) if args.version else detected
        if requested != detected:
            raise ReleaseChecksumError(
                f"version mismatch: --version {requested} != source g_Version {detected}"
            )
        if args.check:
            target = check_manifest(ROOT, requested)
            print(f"{target.name} matches GenP-Auto v{requested}.")
        else:
            target, text = write_manifest(ROOT, requested)
            print(f"Wrote {target.name} for GenP-Auto v{requested}:")
            print(text, end="")
        return 0
    except ReleaseChecksumError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())

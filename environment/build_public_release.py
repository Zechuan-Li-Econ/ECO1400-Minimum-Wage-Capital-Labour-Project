#!/usr/bin/env python3
"""Build a disclosure-safe GitHub release from a file-level allowlist."""

from __future__ import annotations

import csv
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "dist" / "ECO1400_Minimum_Wage_Independent"
ALLOWLIST_PATH = ROOT / "environment" / "public_release_allowlist.txt"
PRIVATE_SOURCE = ROOT.parent / "ECO1400_Minimum_Wage_Project_Private_Data" / "source" / "FAME_cleaned_frozen.csv"
TEXT_SUFFIXES = {".cff", ".csv", ".html", ".json", ".md", ".ps1", ".py", ".r", ".txt"}
FORBIDDEN_SUFFIXES = {
    ".7z", ".db", ".dta", ".feather", ".gz", ".key", ".parquet", ".pem",
    ".rdata", ".rds", ".sav", ".sqlite", ".tar", ".xls", ".xlsx", ".zip",
}
FORBIDDEN_NAMES = {".env", ".rhistory", "credentials", "credentials.json", "secrets.json"}
SECRET_OR_PATH_PATTERNS = {
    "Windows user path": re.compile(r"[A-Za-z]:[\\/](?:Users|Documents and Settings)[\\/]", re.I),
    "Unix user path": re.compile(r"/(?:home|Users)/[^/\s]+/"),
    "private key": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    "GitHub token": re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9_]{20,}|github_pat_[A-Za-z0-9_]{20,})\b"),
    "AWS access key": re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
}
KNOWN_LEAKED_IDS = {"".join(("0012", "8533")), "".join(("0120", "1280"))}


def read_allowlist() -> list[Path]:
    entries = []
    for line in ALLOWLIST_PATH.read_text(encoding="utf-8").splitlines():
        value = line.strip()
        if value and not value.startswith("#"):
            path = Path(value)
            if path.is_absolute() or ".." in path.parts:
                raise RuntimeError(f"Unsafe allowlist entry: {value}")
            entries.append(path)
    if len(entries) != len(set(entries)):
        raise RuntimeError("The public release allowlist contains duplicate entries.")
    return entries


def source_firm_ids() -> set[str]:
    identifiers = set(KNOWN_LEAKED_IDS)
    if PRIVATE_SOURCE.exists():
        with PRIVATE_SOURCE.open("r", encoding="utf-8-sig", newline="") as handle:
            for row in csv.DictReader(handle):
                identifier = (row.get("regno") or "").strip()
                if identifier:
                    identifiers.add(identifier)
    return identifiers


def validate_file(path: Path, identifier_pattern: re.Pattern[str]) -> None:
    rel = path.relative_to(ROOT)
    suffix = path.suffix.lower()
    if suffix in FORBIDDEN_SUFFIXES or path.name.lower() in FORBIDDEN_NAMES:
        raise RuntimeError(f"Forbidden file selected: {rel.as_posix()}")
    if suffix not in TEXT_SUFFIXES:
        return
    content = path.read_text(encoding="utf-8", errors="replace")
    for label, pattern in SECRET_OR_PATH_PATTERNS.items():
        if pattern.search(content):
            raise RuntimeError(f"{label} found in {rel.as_posix()}")
    if identifier_pattern.search(content):
        raise RuntimeError(f"FAME firm identifier found in {rel.as_posix()}")


def main() -> None:
    entries = read_allowlist()
    sources = [ROOT / rel for rel in entries]
    missing = [rel.as_posix() for rel, source in zip(entries, sources) if not source.is_file()]
    if missing:
        raise RuntimeError("Allowlisted files are missing: " + ", ".join(missing))
    identifiers = source_firm_ids()
    identifier_pattern = re.compile(
        r"(?<![A-Za-z0-9])(?:" + "|".join(map(re.escape, sorted(identifiers))) + r")(?![A-Za-z0-9])"
    )
    for source in sources:
        validate_file(source, identifier_pattern)
    if DEST.exists():
        shutil.rmtree(DEST)
    for rel, source in zip(entries, sources):
        target = DEST / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
    print(f"Public release candidate: {DEST}")
    print(f"Copied {len(sources)} explicitly allowlisted files.")
    print(f"Scanned against {len(identifiers)} source firm identifiers and common secret/path patterns.")


if __name__ == "__main__":
    main()

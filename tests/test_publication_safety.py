#!/usr/bin/env python3
"""Fail closed on privacy, credential, path, and release-scope risks."""

from __future__ import annotations

import csv
import re
import subprocess
import sys
from pathlib import Path

from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[1]
RELEASE = ROOT / "dist" / "ECO1400_Minimum_Wage_Independent"
ALLOWLIST = ROOT / "environment" / "public_release_allowlist.txt"
PRIVATE_SOURCE = ROOT.parent / "ECO1400_Minimum_Wage_Project_Private_Data" / "source" / "FAME_cleaned_frozen.csv"
FORBIDDEN_SUFFIXES = {
    ".7z", ".db", ".dta", ".feather", ".gz", ".key", ".parquet", ".pem",
    ".rdata", ".rds", ".sav", ".sqlite", ".tar", ".xls", ".xlsx", ".zip",
}
PATTERNS = {
    "windows_user_path": re.compile(r"[A-Za-z]:[\\/](?:Users|Documents and Settings)[\\/]", re.I),
    "unix_user_path": re.compile(r"/(?:home|Users)/[^/\s]+/"),
    "private_key": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    "github_token": re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9_]{20,}|github_pat_[A-Za-z0-9_]{20,})\b"),
    "aws_access_key": re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
}
checks: list[tuple[str, bool]] = []


def check(name: str, condition: bool) -> None:
    checks.append((name, bool(condition)))


def firm_ids() -> set[str]:
    identifiers = {"".join(("0012", "8533")), "".join(("0120", "1280"))}
    if PRIVATE_SOURCE.exists():
        with PRIVATE_SOURCE.open("r", encoding="utf-8-sig", newline="") as handle:
            identifiers.update((row.get("regno") or "").strip() for row in csv.DictReader(handle))
    identifiers.discard("")
    return identifiers


result = subprocess.run(
    [sys.executable, str(ROOT / "environment" / "build_public_release.py")],
    cwd=ROOT, text=True, capture_output=True, check=False,
)
check("release_builder_succeeds", result.returncode == 0)

allowlisted = {
    line.strip() for line in ALLOWLIST.read_text(encoding="utf-8").splitlines()
    if line.strip() and not line.startswith("#")
}
released = {path.relative_to(RELEASE).as_posix() for path in RELEASE.rglob("*") if path.is_file()}
check("release_exactly_matches_file_allowlist", released == allowlisted)
check("no_rhistory_or_environment_file", not any(
    Path(path).name.lower() in {".rhistory", ".env", "credentials.json", "secrets.json"}
    for path in released
))
check("no_unapproved_binary_or_archive", not any(Path(path).suffix.lower() in FORBIDDEN_SUFFIXES for path in released))
check("release_has_readme", "README.md" in released)
check("release_has_code_licence", "LICENSE-CODE" in released)
check("release_has_content_licence", "LICENSE-CONTENT.md" in released)
check("release_has_only_synthetic_data_csv", {
    path for path in released if path.startswith("data/") and Path(path).suffix.lower() == ".csv"
} == {"data/sample/synthetic_firm_panel.csv"})

texts: list[str] = []
for rel in sorted(released):
    path = RELEASE / rel
    if path.suffix.lower() == ".pdf":
        texts.append("\n".join(page.extract_text() or "" for page in PdfReader(path).pages))
    elif path.suffix.lower() not in {".png"}:
        texts.append(path.read_text(encoding="utf-8", errors="replace"))
combined = "\n".join(texts)
for label, pattern in PATTERNS.items():
    check(f"no_{label}", pattern.search(combined) is None)
identifiers = firm_ids()
identifier_pattern = re.compile(
    r"(?<![A-Za-z0-9])(?:" + "|".join(map(re.escape, sorted(identifiers))) + r")(?![A-Za-z0-9])"
)
found_ids = identifier_pattern.findall(combined)
check("no_source_firm_identifier_in_text_or_pdf", not found_ids)

failed = [name for name, passed in checks if not passed]
for name, passed in checks:
    print(f"{'PASS' if passed else 'FAIL'}: {name}")
print(f"\n{len(checks) - len(failed)}/{len(checks)} publication-safety checks passed.")
print(f"Firm identifiers checked: {len(identifiers)}")
if result.returncode:
    print(result.stdout, result.stderr)
if found_ids:
    print(f"Firm identifiers found: {len(found_ids)}")
if failed:
    raise SystemExit(1)

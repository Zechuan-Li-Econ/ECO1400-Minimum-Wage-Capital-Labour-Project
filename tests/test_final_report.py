#!/usr/bin/env python3
"""Public-safe checks for Phase 7 report artifacts."""

from __future__ import annotations

import csv
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REPORT = ROOT / "report"
TABLES = ROOT / "outputs" / "tables"


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


checks: list[tuple[str, bool]] = []


def check(name: str, condition: bool) -> None:
    checks.append((name, bool(condition)))


artifact_path = REPORT / "artifact.json"
html_path = REPORT / "paper.html"
pdf_path = REPORT / "output" / "pdf" / "minimum_wage_capital_labour_report.pdf"
markdown_path = REPORT / "paper.md"
build_manifest_path = REPORT / "report_build_manifest.json"

for path in [artifact_path, html_path, pdf_path, markdown_path, REPORT / "references.bib", build_manifest_path]:
    check(f"exists_and_nonempty:{path.relative_to(ROOT)}", path.exists() and path.stat().st_size > 0)

artifact = json.loads(artifact_path.read_text(encoding="utf-8"))
check("artifact_surface_report", artifact.get("surface") == "report")
check("artifact_snapshot_ready", artifact.get("snapshot", {}).get("status") == "ready")
check("artifact_has_complete_reading_path", len(artifact.get("manifest", {}).get("blocks", [])) >= 16)
check("artifact_has_two_charts", len(artifact.get("manifest", {}).get("charts", [])) == 2)
check("artifact_has_two_tables", len(artifact.get("manifest", {}).get("tables", [])) == 2)

primary = read_csv(TABLES / "final_primary_results.csv")
artifact_primary = artifact["snapshot"]["datasets"]["primary_results"]
check("three_primary_models", len(primary) == len(artifact_primary) == 3)
check(
    "primary_estimates_match_artifact",
    all(abs(float(csv_row["estimate"]) - float(json_row["estimate"])) < 1e-12 for csv_row, json_row in zip(primary, artifact_primary)),
)

public_text = "\n".join(
    [
        artifact_path.read_text(encoding="utf-8"),
        markdown_path.read_text(encoding="utf-8"),
        html_path.read_text(encoding="utf-8", errors="replace"),
    ]
).lower()
check("no_regno_in_reports", "regno" not in public_text)
check("no_private_data_path_in_reports", "data/private" not in public_text and "data\\private" not in public_text)
check("html_contains_title", "minimum wages and firms" in html_path.read_text(encoding="utf-8", errors="replace").lower())
check("pdf_signature", pdf_path.read_bytes()[:5] == b"%PDF-")
check("pdf_reasonable_size", pdf_path.stat().st_size > 150_000)
build_manifest = json.loads(build_manifest_path.read_text(encoding="utf-8"))
check("html_recorded_in_build_manifest", "report/paper.html" in build_manifest.get("outputs", {}))

failed = [name for name, passed in checks if not passed]
for name, passed in checks:
    print(f"{'PASS' if passed else 'FAIL'}: {name}")

print(f"\n{len(checks) - len(failed)}/{len(checks)} final-report checks passed.")
if failed:
    raise SystemExit(1)

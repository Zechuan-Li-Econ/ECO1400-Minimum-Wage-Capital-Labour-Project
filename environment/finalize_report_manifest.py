#!/usr/bin/env python3
"""Record the canonical HTML snapshot after portable packaging."""
from __future__ import annotations
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
manifest_path = ROOT / "report" / "report_build_manifest.json"
html_path = ROOT / "report" / "paper.html"
manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
manifest["outputs"]["report/paper.html"] = hashlib.sha256(html_path.read_bytes()).hexdigest()
manifest["html_builder"] = "Data Analytics canonical portable artifact builder"
manifest["html_input"] = "report/artifact.json"
manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
print("Recorded report/paper.html in report_build_manifest.json")

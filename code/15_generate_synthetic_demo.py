#!/usr/bin/env python3
"""Generate a deterministic, wholly synthetic panel for the public smoke test."""
from __future__ import annotations
import csv
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "sample" / "synthetic_firm_panel.csv"

def main() -> None:
    rng = random.Random(1400)
    rows = []
    for firm in range(1, 61):
        low_wage = firm <= 18
        firm_effect = rng.gauss(0, 0.35)
        for year in range(1994, 2003):
            post = int(year >= 2000)
            wage = (9.8 if low_wage else 15.0) + 0.35 * (year - 1994) + rng.gauss(0, 0.5)
            ln_caplab = 2.2 + firm_effect + 0.025 * (year - 1994) - 0.015 * low_wage * post + rng.gauss(0, 0.18)
            rows.append({"synthetic_firm_id": f"S{firm:03d}", "year": year,
                         "avwage": round(wage, 4), "ln_caplab": round(ln_caplab, 4),
                         "low_wage_pre": int(low_wage), "post2000": post,
                         "did_lowwage_pre": int(low_wage) * post})
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with OUT.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    print(f"Wrote {len(rows)} synthetic rows to {OUT}")

if __name__ == "__main__":
    main()

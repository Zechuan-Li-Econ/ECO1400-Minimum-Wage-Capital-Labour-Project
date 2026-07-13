# Phase 8 Publication Hardening Record

## Completed technical changes

- Moved the licensed FAME source and every firm-level derived CSV to a sibling private-data directory outside the proposed repository.
- Removed two real firm registration numbers from the public data-quality narrative.
- Added an allowlist-based release builder and automated disclosure tests.
- Added a deterministic synthetic panel and public R smoke test.
- Counted valid wage and part-time observations separately when constructing pre-policy exposure.
- Made the quantile penalty explicit (`lambda = 1`) and labeled the 200-replication models exploratory because contemporaneous controls may be post-treatment.
- Reclassified firm-clustered industry-proxy results as exploratory rather than confirmatory inference.
- Added survivorship, measurement-unit, clustering, multiple-testing-family, and licensing limitations to the final report.
- Rebuilt Markdown, canonical artifact JSON, PDF, and self-contained HTML from the updated report generator.

## Validation

- Fast R pipeline: 20/20 integrity, 17/17 historical benchmarks, 6/6 replication, 9/9 improved DID/event-study, and 7/7 robustness checks passed.
- Final report: 19/19 checks passed.
- Publication safety: 14/14 strengthened checks passed, including exact file-level allowlist equality, credential/path patterns, all 2,053 source firm identifiers, PDF text, restricted formats, and archive types.
- Synthetic public demo: passed on 540 wholly synthetic firm-year rows.
- Clean dependency installation: all five locked quantile packages downloaded, passed SHA-256 verification, compiled, and loaded from a newly created isolated library under R 4.5.1 on Windows.
- PDF: seven rendered pages inspected with no clipping or overlap.
- HTML: validation and packaging passed; browser verification remained structural-only because Chromium was unavailable.

## Publication gates resolved

On 2026-07-13, the repository owner confirmed permission to distribute the aggregate outputs and selected MIT for independently authored code and CC BY 4.0 for independently authored content. Only repository-specific GitHub metadata and a final manual review remain. See `PUBLICATION_CHECKLIST.md`.

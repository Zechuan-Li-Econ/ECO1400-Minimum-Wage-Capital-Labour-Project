# Phase 7 Final Report Completion Record

## Status

Phase 7 is complete. The project now contains reproducible final tables, an independently written English report, citations, a canonical report artifact, self-contained HTML, and a visually verified PDF.

## Generated deliverables

- `outputs/tables/final_replication_audit.csv`
- `outputs/tables/final_primary_results.csv`
- `outputs/tables/final_robustness_selected.csv`
- `outputs/tables/final_quantile_summary.csv`
- `report/paper.md`
- `report/artifact.json`
- `report/paper.html`
- `report/output/pdf/minimum_wage_capital_labour_report.pdf`
- `report/references.bib`
- `report/report_build_manifest.json`

All reported numerical results are read from aggregate CSV outputs by `code/14_generate_final_report.py`. The reporting workflow does not read the private firm-level source.

## Report conclusion

This Phase 7 record originally described all three designs using firm-clustered inference. Phase 8 supersedes that interpretation: the firm-level low-wage design does not provide robust evidence of capital deepening, while the industry-derived part-time and retail/hospitality comparisons are exploratory because firm clustering may understate uncertainty. All 27 panel-quantile confidence intervals contain zero.

## Validation record

- Fast R pipeline: 20/20 data tests, 6/6 historical replication tests, 9/9 improved DID/event-study tests, and 7/7 robustness tests passed.
- Slow quantile modules retained from Phase 6: 7/7 legacy quantile tests and 7/7 improved quantile tests passed.
- Final report layer: 17/17 checks passed.
- PDF: seven pages rendered to PNG and inspected; no clipping, overlap, missing content, or literal markup remained after correction.
- HTML: canonical artifact validation and packaging passed with 16 manifest reading-path blocks, two native charts, three metric cards, and two tables.
- Public report scan: no `regno`, company-number field, or private-data path was found.

## Known QA limitation

The portable HTML received structural verification rather than browser-interaction verification because the verified machine did not have a compatible headless Chromium executable available to the packaged report builder. Exact artifact embedding and semantic fallback structure passed. Source-dialog interaction and responsive viewport behavior were therefore not independently exercised in this phase.

## Authorship boundary

Zechuan Li is the sole author of the improved repository and final report. The report explicitly acknowledges Qikai Zong, Shuaiyu Li, and Zechuan Li as the authors of the earlier ECO1400 team project that supplied the research question and historical materials.

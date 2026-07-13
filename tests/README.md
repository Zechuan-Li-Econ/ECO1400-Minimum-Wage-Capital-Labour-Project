# Automated Tests

Planned tests will cover:

- firm-year key uniqueness;
- required-variable completeness;
- positive capital and employment;
- exact capital-labour and log transformations;
- stable treatment assignment within firms;
- correct missing-value handling;
- valid pre/post sample membership;
- expected model sample sizes; and
- agreement between model objects, exported tables, and report values.

The current project implements:

- 20 source and corrected-data integrity tests in `test_data_integrity.R`;
- 6 baseline table-replication tests in `test_replication_results.R`;
- 7 separately invoked panel-quantile tests in `test_quantile_results.R`;
- 9 improved treatment, DID, event-study, and pre-trend tests in `test_improved_did.R`;
- 7 robustness and placebo tests in `test_robustness_results.R`; and
- 7 improved panel-quantile tests in `test_improved_quantile_results.R`.

The data, baseline, improved-DID, and robustness suites run automatically through `run_all.R`. The legacy and improved quantile suites run through their separate slow entry points.

# Generated Outputs

This directory will contain outputs produced by the analytical pipeline.

- `tables/`: publication-ready and machine-readable tables.
- `figures/`: charts generated directly from model or validation objects.
- `models/`: serialized model objects and compact coefficient extracts.
- `validation/`: sample-flow, data-quality, and reproducibility checks.

Phase 4 baseline, Phase 5 DID/event-study, and Phase 6 robustness and quantile outputs are validated. The final report remains to be generated.

Key machine-readable files are:

- `models/baseline_coefficients.csv` and `baseline_model_metadata.csv`;
- `models/panel_quantile_coefficients.csv` and `panel_quantile_model_metadata.csv`;
- `tables/baseline_key_results.csv`;
- `validation/replication_benchmark_comparison.csv`;
- `validation/replication_test_results.csv` and `quantile_replication_test_results.csv`;
- `models/improved_did_coefficients.csv` and `event_study_coefficients.csv`;
- `tables/improved_did_key_results.csv`;
- `validation/event_study_pretrend_tests.csv` and `improved_did_test_results.csv`;
- `tables/robustness_matrix.csv` and `models/robustness_model_metadata.csv`;
- `models/improved_panel_quantile_coefficients.csv`;
- `validation/robustness_test_results.csv` and `improved_quantile_test_results.csv`.

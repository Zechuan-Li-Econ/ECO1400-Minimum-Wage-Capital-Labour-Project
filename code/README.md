# Analysis Code

Implemented scripts:

1. `00_config.R`
2. `01_import_and_validate.R`
3. `02_clean_and_construct_variables.R`
4. `03_generate_validation_outputs.R`
5. `04_replicate_baseline_models.R`
6. `05_generate_replication_figures.R`
7. `06_replicate_panel_quantiles.R`
8. `07_construct_prepolicy_exposures.R`
9. `08_estimate_improved_did_event_study.R`
10. `09_generate_event_study_figure.R`
11. `10_run_robustness_checks.R`
12. `11_generate_robustness_figure.R`
13. `12_run_improved_panel_quantiles.R`
14. `13_generate_improved_quantile_figure.R`
15. `14_generate_final_report.py`

The data, baseline, DID/event-study, and robustness scripts run through `run_all.R`. Legacy and improved panel-quantile scripts run through `run_quantile_replication.R` and `run_improved_quantile.R` after installing the checksum-verified legacy dependency.

`14_generate_final_report.py` reads only public aggregate outputs and generates the four final reporting tables, `report/paper.md`, `report/artifact.json`, and the final PDF. Portable HTML packaging uses the validated canonical artifact and is documented in `report/README.md`.

Each script must use relative paths, fail clearly when required inputs are missing, and save deterministic outputs to the appropriate project directory.

Run the implemented pipeline from the project root with:

```text
Rscript run_all.R
```

After the R outputs and slower quantile outputs exist, rebuild the report layer with:

```text
python -m pip install -r environment/requirements-report.txt
python code/14_generate_final_report.py
python tests/test_final_report.py
```

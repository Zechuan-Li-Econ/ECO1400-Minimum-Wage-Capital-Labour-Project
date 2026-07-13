# Reproducible Environment

The improved project uses R as its primary analytical runtime. The fast Phase 4 data and fixed-effects pipeline is written in base R and requires no mandatory third-party R packages. SHA-256 verification uses, in order, the optional `digest` package or an available system command (`sha256sum`, `shasum`, or `certutil`).

Panel-quantile replication uses the legacy `rqpd` 0.6 source from official R-Forge. `install_quantile_dependencies.R` downloads exact source versions, verifies SHA-256 for all five packages, and requires every package to be installed in the ignored `environment/R-library/` directory rather than silently using a global library. On Windows, source installation requires Rtools compatible with the installed R version. Verified versions and source URLs are recorded in `quantile_package_versions.csv`. The improved three-model bootstrap took approximately 12.6 minutes on the verified machine and therefore remains outside `run_all.R`.

Report generation uses Python plus the pinned packages in `requirements-report.txt`. The report generator reads only public aggregate outputs and creates the final PDF with ReportLab. The portable HTML is packaged from the canonical `report/artifact.json` with the Data Analytics portable report builder; the committed HTML remains self-contained.

The base-R pipeline has no package lock because it has no mandatory R package dependency. The optional quantile module is versioned separately in `quantile_package_versions.csv`; its installer verifies the archived `rqpd` source checksum. Generated package libraries are not committed.

The locally verified Phase 8 runtimes are R 4.5.1 and Python 3 with ReportLab 4.4.9 and Pillow 12.2.0. Every successful fast-pipeline execution writes `session_info.txt` to this directory.

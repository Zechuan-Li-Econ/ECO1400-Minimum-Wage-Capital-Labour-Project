# Processed Data

This public directory contains documentation only. Reproducibly generated firm-level datasets are written outside the repository to the sibling private-data directory.

Firm-level CSV, RDS, Parquet, DTA, and similar outputs are ignored by Git by default. The processing code, data dictionary, validation summaries, and permitted aggregate outputs remain version controlled.

The pipeline generates privately:

```text
fame_analysis_corrected.csv
```

The generated file preserves the historical treatment values as `treat_2_historical` and `did2_historical`, while the canonical `treat_2` and `did2` columns contain the corrected missing-value handling.

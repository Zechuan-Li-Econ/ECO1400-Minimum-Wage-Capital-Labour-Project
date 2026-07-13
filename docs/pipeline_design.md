# Reproducible Data Pipeline Design

## Entry point

```text
Rscript run_all.R
```

`run_all.R` resolves the project directory from its own file location, so the command can be called from outside the repository root. No user-specific absolute path is stored in the code.

## Execution sequence

### 1. Configuration and source contract

`code/00_config.R` defines:

- expected source SHA-256 and byte size;
- the frozen 33-column schema;
- expected row, firm, and year counts;
- policy thresholds and year boundaries;
- numerical comparison tolerances;
- relative project directories; and
- portable CSV-writing and SHA-256 utilities.

The pipeline requires the licensed local source at:

```text
../ECO1400_Minimum_Wage_Project_Private_Data/source/FAME_cleaned_frozen.csv
```

The file is excluded from Git.

### 2. Source verification and import

`code/01_import_and_validate.R`:

1. computes the source SHA-256;
2. compares the hash and byte size with the frozen manifest;
3. stops before reading data when verification fails;
4. imports `regno` and `id` as strings to preserve leading zeroes;
5. verifies the exact column names and order; and
6. verifies expected rows, firms, and years.

### 3. Corrected variable construction

`code/02_clean_and_construct_variables.R`:

- retains the stored error-prone fields as `treat_2_historical` and `did2_historical`;
- replaces canonical `treat_2` and `did2` with corrected values;
- leaves treatment missing when `pt_i` is missing;
- creates a stable source-row identifier;
- labels pre, transition, and post years;
- reconstructs average wage for reconciliation only;
- flags material wage discrepancies without overwriting the source field;
- creates an observed industry label; and
- exports the corrected data and compact audit tables.

The generated corrected data is:

```text
../ECO1400_Minimum_Wage_Project_Private_Data/processed/fame_analysis_corrected.csv
```

### 4. Validation outputs

`code/03_generate_validation_outputs.R` creates:

- variable-level data profiles;
- critical and warning-level quality checks;
- sample-flow counts;
- annual row and firm counts;
- treatment-group counts;
- wage reconciliation exceptions; and
- a generated Markdown summary.

Critical failures stop the pipeline. Documented warnings remain visible without silently removing observations.

### 5. Automated tests

`tests/test_data_integrity.R` runs 20 tests covering source dimensions, keys, identifiers, formulas, positive inputs, corrected treatment logic, sample counts, treatment stability, policy labels, wage exceptions, and deterministic ordering.

Any failed test stops the pipeline with the failed test identifiers. Results are exported to:

```text
outputs/validation/test_results.csv
```

### 6. Baseline replication

`code/04_replicate_baseline_models.R` and `code/05_generate_replication_figures.R` reproduce the historical OLS and fixed-effects tables and the two descriptive histograms. Printed PDF benchmarks are checked automatically.

### 7. Strictly pre-policy exposure

`code/07_construct_prepolicy_exposures.R` calculates 1996-1998 firm exposure, requires two valid observations, assigns three predetermined treatments, and exports firm-level exposure and sample-count audits.

### 8. Improved DID and event study

`code/08_estimate_improved_did_event_study.R` estimates six aggregate DID models and three event studies with base-R within estimators and firm-clustered inference. `code/09_generate_event_study_figure.R` creates the three-panel dot-and-interval figure. `tests/test_improved_did.R` runs nine acceptance tests.

### 9. Environment record

Every successful run writes base R `sessionInfo()` output to:

```text
environment/session_info.txt
```

## Determinism

The corrected CSV is deterministically sorted by firm, year, and frozen source-row identifier. Repeated successful runs against the same source must produce the same corrected-data SHA-256.

The corrected-data SHA-256 remains:

```text
53b6e041bcb567e6ae8427056d8a45005840e9b24c7cb5a8f9f728f1fd215a95
```

Future code changes that legitimately alter the corrected dataset must update this documented benchmark and explain the change in `methodology_changes.md`.

## Dependency policy

The fast Phase 5 pipeline uses base R. SHA-256 is supplied by the optional `digest` package or a standard system command. The legacy quantile module remains a separate, checksum-verified dependency path.

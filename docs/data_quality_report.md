# Initial Data Quality Report

## Assessment

**Overall status:** Corrected data pipeline validated; usable for baseline replication, but not yet ready for the preferred improved causal specification.

The frozen cleaned CSV has a valid firm-year grain, complete core outcome inputs, and internally consistent capital-labour transformations. The main confirmed defect is the historical handling of missing `pt_i` values when constructing `treat_2`.

The Phase 3 executable pipeline now corrects this defect, exports an auditable 43-column dataset, and passes 20/20 automated integrity tests. The generated corrected-data SHA-256 is `53b6e041bcb567e6ae8427056d8a45005840e9b24c7cb5a8f9f728f1fd215a95`.

## Dataset and grain

| Metric | Result |
|---|---:|
| Rows | 13,745 |
| Columns | 33 |
| Firms | 2,053 |
| Years | 1994-2002 |
| Exact duplicate rows | 0 |
| Duplicate firm-year keys | 0 |
| Zero employment rows | 0 |
| Non-positive capital rows | 0 |

Annual row counts rise from 942 in 1994 to 1,997 in 1999 and then decline to 1,485 in 2002. The dataset is an unbalanced panel, not a repeated balanced cohort.

## Checks performed

- Row, column, firm, and year counts.
- Exact-row and firm-year uniqueness.
- Required-variable missingness.
- Positive employment and capital checks.
- Capital-labour and log-transformation reconciliation.
- Average-wage and log-wage reconciliation.
- Industry-indicator validity and exclusivity.
- Treatment stability within firms.
- Treatment and DID formula checks.
- Panel-length and annual-volume checks.
- Distribution screening at the minimum, 1st percentile, median, 99th percentile, and maximum.

## Findings

### DQ-001 - Missing `pt_i` values classified as treated

- **Severity:** High for code correctness; low-to-medium for the published qualitative conclusion.
- **Evidence:** 56 firms / 246 firm-year rows have missing `pt_i`; all 246 rows have stored `treat_2 = 1`.
- **Cause:** In Stata, numeric missing values compare greater than ordinary numbers, so `gen treat_2 = (pt_i > 0.30)` evaluates missing values as true.
- **Risk:** Misclassifies firms with unknown exposure and makes the second treatment sample inconsistent with its stated definition.
- **Required remediation:** Set `treat_2` to missing when `pt_i` is missing, regenerate `did2`, and rerun all treatment-2 tables and figures.
- **Implementation status:** Completed in the data pipeline. The corrected firm counts are 276 treated, 1,721 control, and 56 missing.
- **Known impact:** Correcting by excluding firms without 1999 exposure changes the fully controlled DID coefficient from approximately -0.00084 to -0.0106; it remains statistically insignificant.

### DQ-002 - Material `avwage` reconciliation differences in two rows

- **Severity:** Medium.
- **Evidence:** Most observations agree with `renu / emp` within stored precision, but two firm-years materially differ:
  - one 2002 firm-year record: `renu / emp = 11.9206`, stored `avwage = 19.0833`;
  - one 2001 firm-year record: `renu / emp = 16.0000`, stored `avwage = 2.5000`.
- **Risk:** Treatment assignment or wage-based robustness results could be affected if these are source errors rather than legitimate definitional differences.
- **Required remediation:** Trace `avwage` to source documentation; do not overwrite it automatically. Add a sensitivity check using independently reconstructed remuneration per employee.

### DQ-003 - Strong right tails in wage and capital intensity

- **Severity:** Medium.
- **Evidence:** Median `avwage` is 20.91 versus a maximum of 934.5; median `caplab_ratio` is 17.10 versus a maximum of 112,046. The 99th percentile of `caplab_ratio` is 5,609.57.
- **Risk:** Means and unlogged descriptive statistics may be dominated by extreme firms; quantile estimates and small samples may also be sensitive.
- **Required remediation:** Keep the log outcome as the primary outcome, report distribution diagnostics, and run clearly labeled trimming or winsorization sensitivity checks without silently altering the main sample.

### DQ-004 - Historical sample already conditions on survival across policy periods

- **Severity:** Medium.
- **Evidence:** `pre = 1` and `post = 1` for every row because firms without both periods were removed before export.
- **Risk:** The cleaned CSV cannot recover excluded firms, so the improved project cannot measure how the selection rule affects firm exit or attrition without raw FAME data.
- **Required remediation:** Document the survivorship restriction prominently and avoid claiming population-wide effects for all firms.

### DQ-005 - Constant accounting month

- **Severity:** Low.
- **Evidence:** `month = 3` for every observation.
- **Risk:** None for the existing annual models, but the field should not be described as varying monthly information.
- **Required remediation:** Confirm whether the extract intentionally restricts observations to March accounting dates.

### DQ-006 - Partial industry coverage

- **Severity:** Low-to-medium.
- **Evidence:** 5,759 rows have all five industry indicators equal to zero; 7,986 rows belong to exactly one named industry; no row belongs to multiple named industries.
- **Risk:** The control group includes unspecified industries, which complicates interpretation of industry comparisons.
- **Required remediation:** Identify the omitted categories from the source documentation and describe the comparison group explicitly.

## Verified clean checks

- `regno` and `year` form a unique key.
- `id` equals the exported `regno` label in every row.
- `caplab_ratio = cap / emp` for all rows within numerical precision.
- `ln_caplab = ln(caplab_ratio)` for all rows within numerical precision.
- `ln_avwage = ln(avwage)` for all rows within source precision.
- All treatment variables are stable within firms as stored.
- `post2000` is 0 for 1994-1999 and 1 for 2000-2002.
- `lowwage` and `pt99` are populated only in 1999, as intended by the historical code.

## Automated tests to implement next

1. Enforce unique `regno + year` keys.
2. Require non-missing and positive `emp` and `cap`.
3. Reconcile `caplab_ratio` and `ln_caplab` exactly within tolerance.
4. Preserve identifier strings and leading zeroes.
5. Require treatment variables to be constant within firms.
6. Require `treat_2` to be missing whenever its exposure input is missing.
7. Validate `did_k = treat_k * post` wherever treatment is observed.
8. Log sample counts after every exclusion.
9. Flag material differences between stored `avwage` and reconstructed `renu / emp`.
10. Flag extreme values without automatically deleting them.

## Open questions

- Monetary units and inflation basis remain unverified.
- Raw FAME records are unavailable, so upstream cleaning and excluded-firm counts cannot yet be audited.
- Redistribution rights remain unverified.
- Exact source definitions for `renu`, `month`, and omitted industries remain unresolved.

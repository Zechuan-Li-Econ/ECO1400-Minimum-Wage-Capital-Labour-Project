# Phase 4 Baseline Replication Report

## Outcome

The independently rewritten base-R estimators reproduce all 17 selected coefficient and standard-error benchmarks printed in the original Tables 1-5 within the precision retained in the PDF. The data-integrity suite passes 20 of 20 tests, the baseline-replication suite passes 6 of 6 tests, and the separately executed panel-quantile suite passes 7 of 7 tests.

## Reproduced specifications

- Table 1: industry wage OLS with HC1 heteroskedasticity-robust standard errors.
- Table 2: firm fixed effects, year fixed effects, and standard errors clustered by firm.
- Tables 3-5: firm fixed effects; the second and third columns add year fixed effects; the displayed third columns add `unionmem` and `female`.
- Knit-code diagnostic variants: the third specifications additionally include `ptwk`, exactly as written in the Stata PDF.
- Panel quantiles: `rqpd` penalized fixed effects at quantiles 0.10-0.90 with `unionmem`, `female`, and `ptwk`, but no year fixed effects, matching the three R knit PDFs.

Every model export records its formula, sample size, firm count, fixed effects, clustering or bootstrap method, treatment version, and frozen-source SHA-256.

## Treatment-2 correction impact

The displayed historical high-part-time model treated firms with missing 1999 part-time exposure as controls. Preserving those observations as missing changes the preferred capital-labour DID estimate as follows:

| Version | Estimate | Standard error | p-value | Observations | Firms |
|---|---:|---:|---:|---:|---:|
| Historical coding error | -0.00084 | 0.05776 | 0.988 | 13,745 | 2,053 |
| Corrected missing handling | -0.01063 | 0.06114 | 0.862 | 13,499 | 1,997 |

The point estimate changes modestly, but the substantive conclusion does not: neither version provides statistically significant evidence of capital deepening for the high-part-time treatment definition. The correction does materially improve the validity and transparency of the sample classification even though it does not reverse the headline conclusion.

## Panel-quantile findings

The three models export 27 coefficient rows. With fixed seeds and 200 weighted-xy bootstrap replications per model, every pointwise 95% interval contains zero. The historical high-part-time estimate at the 0.10 quantile is the closest to conventional significance (`p = 0.061`), but it does not meet the 5% threshold. These results support the original qualitative statement that the quantile analysis did not show strong statistically significant capital deepening.

Exact numerical identity with the old quantile figures cannot be tested because the original project retained neither coefficient tables nor random-number seeds. The new outputs resolve that reproducibility gap.

## Remaining limitations before causal extension

Passing replication tests does not establish causal validity. The historical design still defines treatment using 1999 information, lacks an event-study and formal pre-trend assessment, and has a mismatch between the Stata knit code and displayed controlled tables. These issues are reserved for the improved DID, event-study, and robustness stages.

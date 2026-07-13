# Original-Project Replication Benchmarks

## Purpose

This file records the estimates and claims that the independently rewritten pipeline must reproduce before methodological improvements are introduced. These are historical benchmarks, not validated final estimates for the improved project.

## Original research question

Did British firms increase their capital-labour ratios after the introduction of the UK National Minimum Wage, particularly among firms or industries with greater policy exposure?

## Historical sample and outcome

- Frozen cleaned data: 13,745 firm-year observations, 2,053 firms, 1994-2002.
- Historical treatment-1 regressions: 13,499 observations and 1,997 firms because 56 firms lack 1999 wage information.
- Primary outcome: `ln_caplab = ln(cap / emp)`.
- Historical post indicator: 1 for 2000-2002 and 0 for 1994-1999.
- Firm fixed effects and firm-clustered standard errors.
- Year fixed effects in the second and third displayed DID specifications.

## Historical treatment definitions

1. `treat_1`: average wage below GBP 12,000 in 1999.
2. `treat_2`: 1999 industry part-time-worker proportion above 30%.
3. `treat_3`: retail or hospitality industry.

The stored `treat_2` contains the confirmed missing-value classification error documented in the data-quality report.

## Benchmark industry-wage regression

| Industry indicator | Coefficient | Robust SE | Historical significance |
|---|---:|---:|---|
| Manufacturing | -8.935 | 0.491 | 1% |
| Wholesale trade | -6.799 | 0.555 | 1% |
| Retail trade | -13.88 | 0.628 | 1% |
| Hospitality | -19.59 | 0.526 | 1% |
| Business services | 0.639 | 0.746 | Not significant |

Historical table statistics: 13,745 observations and R-squared 0.037.

## Benchmark wage-response regressions

| Treatment definition | DID coefficient | Clustered SE | Historical significance | Observations | Firms |
|---|---:|---:|---|---:|---:|
| Low wage | -2.083 | 0.699 | 1% | 13,499 | 1,997 |
| High part-time exposure | -2.840 | 0.815 | 1% | 13,745 | 2,053 |
| Retail/hospitality exposure | -3.699 | 0.577 | 1% | 13,745 | 2,053 |

These negative coefficients do not by themselves demonstrate that the treatment definitions capture a minimum-wage-induced wage increase. The improved report must describe them as relative wage changes rather than automatically treating them as a successful first-stage validation.

## Benchmark capital-labour DID estimates

The preferred historical table column includes firm fixed effects, year effects, and displayed controls for `unionmem` and `female`.

| Treatment definition | DID coefficient | Clustered SE | Historical significance | Observations | Firms |
|---|---:|---:|---|---:|---:|
| Low wage | -0.00793 | 0.0537 | Not significant | 13,499 | 1,997 |
| High part-time exposure | -0.000841 | 0.0578 | Not significant | 13,745 | 2,053 |
| Retail/hospitality exposure | -0.191 | 0.0810 | 5% | 13,745 | 2,053 |

Independent fixed-effects spot checks against the frozen CSV reproduced these displayed coefficients when the model includes `unionmem` and `female` but not `ptwk`.

The rendered Stata code includes `ptwk` in the fully controlled regression. Including it yields very similar coefficients, but the mismatch must be resolved through named specifications rather than silently choosing one version.

## Benchmark panel-quantile results

- Quantiles: 0.10 through 0.90 in increments of 0.10.
- Historical method: penalized fixed-effects panel quantile regression using `rqpd`.
- The three historical plots show confidence bands crossing zero across the displayed quantiles.
- Exact coefficient tables were not retained in the source materials; only code and figures are available in the rendered PDFs.

The improved replication must export the full coefficient, standard-error, confidence-interval, sample-size, and model-configuration table rather than relying only on plots.

## Historical narrative benchmark

The original paper concluded that:

1. low-wage firms showed no statistically significant short-run capital deepening;
2. high-part-time industries showed no statistically significant short-run capital deepening;
3. retail and hospitality firms showed a statistically significant decline in the average log capital-labour ratio; and
4. the panel-quantile figures did not provide strong statistically significant evidence of capital deepening.

The improved project must treat explanations involving reduced profits, delayed investment, financing constraints, or technology limitations as interpretations unless those mechanisms are directly tested.

## Known benchmark inconsistencies

1. The paper contains both 1994-2002 and 1996-2002 sample-period descriptions; the CSV and regression year indicators confirm 1994-2002.
2. Treatment definitions use 1999 information even though the policy began during 1999.
3. The paper describes causal credibility under parallel trends, but no event-study or formal pre-trend test was included.
4. The Stata PDF includes `ptwk` in the controlled models, while the displayed final table corresponds to a model without it.
5. The panel-quantile formulas do not clearly include year effects.
6. The stored high-part-time treatment misclassifies firms with missing 1999 exposure.
7. Exact numerical quantile-regression output is unavailable.

## Replication acceptance criteria

The replication phase will be accepted only when:

- sample counts match or differences are explained;
- baseline coefficients match the benchmark within documented numerical tolerance;
- every model records its formula, controls, fixed effects, clustering level, sample, and source hash;
- tables are generated directly from model objects;
- corrected results are displayed separately from original-bug replication results; and
- no improved-specification result is mislabeled as an exact reproduction of the original project.

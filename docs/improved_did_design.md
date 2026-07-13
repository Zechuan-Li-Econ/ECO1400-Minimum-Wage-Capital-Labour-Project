# Improved DID and Event-Study Design

## Estimand

The preferred models estimate within-firm changes in log capital-labour ratios for firms with higher predetermined minimum-wage exposure relative to comparison firms. The sample is already restricted by the frozen source to firms observed before and after 2000, so the estimand applies to those surviving panel firms rather than all British firms.

## Strictly pre-policy treatment definitions

Treatment exposure is calculated from 1996-1998, before the National Minimum Wage took effect in April 1999. A firm must have at least two valid observations in this three-year window.

1. `treat_lowwage_pre`: mean 1996-1998 firm wage below GBP 12,000.
2. `treat_parttime_pre`: mean 1996-1998 industry part-time share above 30%.
3. `treat_industry_pre`: retail or hospitality indicator, which is predetermined in the retained data.

The wage and part-time definitions retain the original thresholds for comparability while removing the use of 1999 information. The resulting eligible sample contains 1,499 firms: 187 low-wage treated firms and 180 high-part-time treated firms. The industry definition covers all 2,053 firms, including 100 retail or hospitality firms.

## Aggregate DID

The preferred aggregate specification is:

```text
ln(capital / employment)_it = firm FE + year FE + beta(treated_i x post2000_t) + error_it
```

The 1999 transition year is excluded. Pre-policy years are 1994-1998 and post-policy years are 2000-2002. Standard errors are clustered by firm with a finite-sample correction.

The primary specification does not include contemporaneous `unionmem`, `female`, or `ptwk`, because variables measured after policy implementation could themselves respond to the policy. An adjusted diagnostic adds `unionmem` and `female`; it is not treated as more causally credible than the primary model.

## Event study

The event study interacts treatment with each calendar year, includes firm and year fixed effects, and uses 1998 as the omitted reference year. The 1999 coefficient is retained and explicitly labeled as a transition-year estimate. The 1994-1997 coefficients are jointly tested with a firm-clustered Wald F test.

Failure to reject the joint pre-trend null is not proof of parallel trends. It only indicates that the retained sample and model do not provide statistically significant evidence against the restriction at conventional levels.

## Remaining identification limitations

- Treatment is not randomly assigned.
- The three-year exposure window excludes 554 firms without at least two observations, changing the target population.
- Threshold definitions may be sensitive to nominal wage growth and measurement error.
- The panel begins only in 1994, leaving four estimable lead coefficients before the 1998 reference year.
- Industry exposure can proxy for other retail and hospitality shocks unrelated to minimum-wage policy.
- The frozen source already imposes a before-and-after survivorship requirement.

These limitations motivate the threshold, alternative-window, placebo, and sample-sensitivity checks planned for the next phase.

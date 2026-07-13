# Phase 5 DID and Event-Study Results

## Answer first

Using treatment exposure measured only in 1996-1998 and excluding the 1999 transition year from the aggregate DID, the low-wage and high-part-time specifications remain statistically insignificant. Retail and hospitality firms show a statistically significant relative decline in log capital-labour ratios. The three joint pre-trend tests do not reject at conventional levels, although this does not establish that parallel trends are true.

## Aggregate DID estimates

| Treatment definition | Primary estimate | Clustered SE | p-value | 95% CI | Observations | Firms |
|---|---:|---:|---:|---:|---:|---:|
| Low-wage firms | -0.0033 | 0.0753 | 0.965 | [-0.151, 0.144] | 10,114 | 1,499 |
| High part-time exposure | -0.0241 | 0.0720 | 0.738 | [-0.165, 0.117] | 10,114 | 1,499 |
| Retail or hospitality | -0.2582 | 0.1009 | 0.011 | [-0.456, -0.060] | 11,748 | 2,053 |

Adding contemporaneous `unionmem` and `female` produces estimates of -0.0021, -0.0109, and -0.2479 respectively. This diagnostic does not materially change the pattern.

## Pre-trend assessment

| Treatment definition | Joint F statistic | Restrictions | p-value |
|---|---:|---:|---:|
| Low-wage firms | 1.124 | 4 | 0.343 |
| High part-time exposure | 1.404 | 4 | 0.230 |
| Retail or hospitality | 1.524 | 4 | 0.192 |

The tests jointly evaluate the 1994-1997 treatment-by-year coefficients relative to 1998. None rejects at 10%, but confidence intervals are wide and statistical power is limited.

## Event-study pattern

- Low-wage coefficients after 1999 are positive but imprecise; none is statistically significant at 5%.
- High part-time coefficients are negative after 1999; the 2001 estimate is -0.174 with `p = 0.065`, but the 5% interval still includes zero.
- Retail and hospitality estimates are -0.204 in 1999, -0.227 in 2000, -0.366 in 2001, and -0.177 in 2002. The 1999-2001 coefficients are individually significant at 5%; the 2002 interval includes zero.

The negative retail/hospitality pattern is consistent with the original project, but it should not yet be described as definitively caused by the minimum wage. Sector-specific shocks and sensitivity to the exposure definition remain plausible alternatives.

## Effect of the methodological correction

The stricter design does not overturn the original headline pattern. It strengthens the documentation and timing logic:

- low-wage result remains near zero and insignificant;
- high-part-time result remains negative and insignificant; and
- retail/hospitality result remains negative and statistically significant, with a larger magnitude after excluding 1999 from the aggregate comparison.

The next phase must determine whether the retail/hospitality estimate survives alternative thresholds, exposure windows, placebo policy dates, balanced-panel restrictions, and outlier handling.

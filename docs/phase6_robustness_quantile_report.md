# Phase 6 Robustness and Improved Quantile Report

## Overall assessment: share with caveats

The absence of a detectable low-wage or high-part-time capital-deepening effect is stable across the tested specifications. The negative retail/hospitality estimate is directionally persistent but not fully robust to sample restrictions, sector decomposition, or multiple-testing adjustment. The improved panel-quantile models do not identify statistically significant effects at any reported quantile.

## Robustness matrix

The fast robustness pipeline estimates 29 named specifications covering controls, balanced panels, outcome winsorization and trimming, alternative exposure windows, alternative thresholds, reconstructed wages, separate retail and hospitality definitions, and false policy dates.

### Low-wage firms

- All 11 estimates are statistically insignificant at 5%.
- Signs vary around zero and magnitudes remain small relative to their uncertainty.
- Using reconstructed `renu / emp` wages produces exactly the primary estimate, confirming that the two stored wage discrepancies do not change the policy-exposure result.
- The 1997 placebo estimate is 0.044 with `p = 0.331`.

### High part-time exposure

- All 10 estimates are statistically insignificant at 5%.
- Alternative thresholds and exposure windows do not produce stable evidence of capital deepening.
- The balanced-panel estimate changes sign but remains insignificant.
- The 1997 placebo estimate is 0.042 with `p = 0.536`.

### Retail or hospitality

- Primary: -0.258 (`p = 0.011`).
- Adjusted controls: -0.248 (`p = 0.014`).
- Winsorized outcome: -0.231 (`p = 0.007`).
- Trimmed outcome: -0.176 (`p = 0.015`).
- Balanced panel: -0.138 (`p = 0.362`).
- Retail only: -0.209 (`p = 0.105`).
- Hospitality only: -0.309 (`p = 0.049`).
- 1997 placebo: 0.024 (`p = 0.796`).

The direction is negative in every actual-policy sensitivity specification, but statistical significance is not stable. The balanced sample contains only 652 firms and 30 treated retail/hospitality firms, which materially increases uncertainty. The combined result appears stronger in hospitality than retail.

## Multiple testing

Benjamini-Hochberg adjustment is applied across all 29 robustness coefficients. No adjusted p-value is below 0.05; the smallest adjusted p-value is approximately 0.11. The retail/hospitality findings should therefore be described as suggestive rather than definitive when the complete specification search is considered.

## Improved panel quantiles

The improved `rqpd` models:

- use strictly pre-policy treatment definitions;
- exclude the 1999 transition year;
- include explicit year effects;
- retain `unionmem`, `female`, and `ptwk` for comparability with the historical quantile formulas;
- use fixed seeds and 200 weighted-xy bootstrap replications; and
- adjust the 27 quantile p-values with Benjamini-Hochberg.

All 27 pointwise 95% intervals contain zero. The smallest unadjusted p-values are near 0.055 in the upper part-time and retail/hospitality quantiles; the smallest adjusted p-value is 0.365. The estimates suggest increasingly negative upper-quantile coefficients for retail/hospitality, but the data do not support a statistically reliable heterogeneous effect.

## Decision for the final report

The defensible conclusion is:

1. there is no robust evidence of capital deepening among firms classified as low wage or high part-time exposure;
2. retail and hospitality firms show a negative average relative change, but its statistical strength depends on the sample and specification;
3. placebo tests do not show comparable pre-policy effects;
4. panel-quantile estimates do not establish statistically significant heterogeneous effects; and
5. causal language must remain qualified because treatment is observational and sector-specific shocks remain possible.

## Validation status

- Fast pipeline: 20 data tests, 6 historical replication tests, 9 improved DID/event-study tests, and 7 robustness tests pass.
- Legacy quantile module: 7 tests pass.
- Improved quantile module: 7 tests pass.
- Figures 6-8 have been inspected at original resolution.
- Public CSV outputs contain no firm identifier columns.
- The improved quantile module was completed once with fixed seeds; a second full bootstrap rerun was not performed because the three models require approximately 12.6 minutes in total on the verified machine.

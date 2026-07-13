# Minimum Wages and Firms' Capital-Labour Decisions

## Independent Replication and Methodological Extension

**Author:** Zechuan Li  
**Project type:** Independent replication and methodological extension  
**Analysis window:** 1994-2002  
**Generated:** 2026-07-13

> **Provenance.** This report is an independently written redevelopment by Zechuan Li. The research question and source data originated in an earlier ECO1400 team project by Qikai Zong, Shuaiyu Li, and Zechuan Li. The report does not present the earlier team submission as solo work.

## Technical summary

The firm-level low-wage estimate is -0.003 (p = 0.965) and does not show robust capital deepening. The industry-derived part-time estimate is -0.024 (p = 0.738) but is exploratory because firm clustering may understate uncertainty. Retail and hospitality firms have a negative estimate of -0.258, but it weakens in a balanced panel and is also exploratory. All 27 panel-quantile confidence intervals contain zero.

The firm-level low-wage design supplies the most credible inferential evidence and does not establish an average shift toward capital intensity. The part-time and retail/hospitality comparisons are exploratory because their exposure measures are industry based and the available data do not support inference clustered at the exposure-assignment level.

## Policy and research context

The National Minimum Wage Act 1998 created the statutory framework, and the UK National Minimum Wage took effect on 1 April 1999. The adult rate was GBP 3.60 per hour and the development rate for ages 18-21 was GBP 3.00 (UK Parliament 1998; Low Pay Commission 2019; ONS 2012). Prior firm-level work uses pre-policy wage exposure to study how the reform affected profitability (Draca, Machin, and Van Reenen 2011). Evidence from other countries also shows that firms may adjust prices, employment, profits, or capital intensity, so an effect on the capital-labour ratio is theoretically plausible but not mechanically required (Harasztosi and Lindner 2019).

## Data and measurement

The frozen source is an unbalanced firm-year panel with 13,745 observations and 2,053 firms from 1994 through 2002, already restricted to firms observed on both sides of the policy period. The outcome is log capital intensity, `ln(K/L)`, an accounting proxy whose upstream units cannot be fully revalidated from the cleaned extract. Low-wage exposure uses firm wage averages; high-part-time exposure averages an industry part-time-share proxy within firm; and the industry indicator identifies retail or hospitality firms. The primary DID excludes 1999 and compares 1994-1998 with 2000-2002.

Confidential firm identifiers and the source microdata are excluded from the public repository. The report and HTML artifact contain only aggregate coefficients, uncertainty measures, sample sizes, and validation summaries.

## Replication audit: correcting the code does not overturn the central result

The historical capital-intensity models are reproducible from independently rewritten code. A coding error in the historical part-time treatment treated missing values as controls. Preserving missingness changes the estimate from -0.001 (p = 0.988) to -0.011 (p = 0.862). This correction changes the sample and treatment count but not the substantive conclusion. The historical retail/hospitality estimate is negative and significant, while the low-wage estimate is near zero.

| Specification | Estimate | SE | p-value | Firms |
|---|---|---|---|---|
| Historical low-wage DID | -0.008 | 0.054 | 0.883 | 1997 |
| Historical part-time DID (bug) | -0.001 | 0.058 | 0.988 | 2053 |
| Corrected part-time DID | -0.011 | 0.061 | 0.862 | 1997 |
| Historical retail/hospitality DID | -0.191 | 0.081 | 0.018 | 2053 |

## Improved design

The improved mean models estimate firm and year fixed effects with standard errors clustered by firm. Firm clustering aligns with the firm-level low-wage exposure. For industry-derived part-time and retail/hospitality exposures, firm-clustered uncertainty is retained only as a diagnostic and may be too optimistic. Treatment status is determined from pre-policy information; 1999 is excluded from the binary DID. Joint pre-trend tests are diagnostics, not proof of parallel trends (Roth 2022).

The exploratory panel-quantile extension estimates nine conditional quantiles from 0.1 to 0.9 with penalized firm effects (lambda = 1), explicit year effects, 200 weighted bootstrap replications, and fixed seeds. Its contemporaneous controls may be post-treatment, so it is retained for historical comparability rather than preferred causal inference.

## Main DID results: only the industry comparison is negative in the primary specification

| Treatment | Estimate | SE | p-value | N | Firms |
|---|---|---|---|---|---|
| Low-wage firms | -0.003 | 0.075 | 0.965 | 10114 | 1499 |
| High part-time exposure | -0.024 | 0.072 | 0.738 | 10114 | 1499 |
| Retail or hospitality | -0.258 | 0.101 | 0.011 | 11748 | 2053 |

The low-wage confidence interval is wide and its point estimate is close to zero. The part-time coefficient is also close to zero, but its industry-derived exposure makes the firm-clustered interval exploratory. The retail/hospitality estimate is -0.258 log points; it too is exploratory because industry exposure may capture sector shocks and requires broader-level inference unavailable in this extract.

## Event study: no joint pre-trend rejection, but limited power remains

The joint 1994-1997 interaction tests have p-values of 0.343, 0.230, and 0.192 for low-wage, high-part-time, and retail/hospitality treatments. Post-policy low-wage estimates are statistically insignificant. The part-time 2001 coefficient is negative but marginal (p = 0.065). Retail/hospitality coefficients are negative in 1999-2002 and statistically significant in 1999-2001 except at conventional levels in 2002. These patterns are compatible with a sector-relative decline but do not isolate the minimum wage from other sector-specific changes.

![Event-study estimates with 95% confidence intervals](../outputs/figures/figure_06_event_study_prepolicy.png)

## Robustness: the industry estimate is directionally persistent but not stable

Across a diagnostic family containing all 29 Phase 6 robustness coefficients, all low-wage and part-time estimates are insignificant at 5%. The retail/hospitality coefficient becomes insignificant in the balanced panel and for retail alone. No coefficient has a BH-adjusted p-value below 0.05; this adjustment describes the completed specification search rather than a preregistered confirmatory family.

| Treatment | Specification | Estimate | p-value | BH p-value |
|---|---|---|---|---|
| Low-wage firms | Primary pre-policy DID | -0.003 | 0.965 | 0.985 |
| Low-wage firms | Balanced 8-year DID panel | 0.002 | 0.983 | 0.985 |
| Low-wage firms | False policy date: 1997 | 0.044 | 0.331 | 0.940 |
| High part-time exposure | Primary pre-policy DID | -0.024 | 0.738 | 0.985 |
| High part-time exposure | Balanced 8-year DID panel | 0.128 | 0.264 | 0.940 |
| High part-time exposure | False policy date: 1997 | 0.042 | 0.536 | 0.985 |
| Retail or hospitality | Primary pre-policy DID | -0.258 | 0.011 | 0.107 |
| Retail or hospitality | Balanced 8-year DID panel | -0.138 | 0.362 | 0.940 |
| Retail or hospitality | Winsorize outcome at 1st/99th pct. | -0.231 | 0.007 | 0.107 |
| Retail or hospitality | Retail firms only | -0.209 | 0.105 | 0.510 |
| Retail or hospitality | Hospitality firms only | -0.309 | 0.049 | 0.284 |
| Retail or hospitality | False policy date: 1997 | 0.024 | 0.796 | 0.985 |

![Robustness matrix](../outputs/figures/figure_07_robustness_matrix.png)

## Quantile results: heterogeneity is not statistically established

All 27 pointwise 95% confidence intervals contain zero. The smallest unadjusted p-values occur toward the upper quantiles for part-time and retail/hospitality exposure, but the minimum adjusted p-value is 0.365. The increasingly negative upper-quantile industry coefficients are therefore descriptive rather than statistically reliable evidence of heterogeneous treatment effects.

| Treatment | Quantiles | Minimum p | Minimum BH p | CIs containing zero |
|---|---|---|---|---|
| Low-wage firms | 9 | 0.169 | 0.464 | 9 |
| High part-time exposure | 9 | 0.055 | 0.365 | 9 |
| Retail or hospitality | 9 | 0.055 | 0.365 | 9 |

![Improved panel-quantile estimates](../outputs/figures/figure_08_improved_panel_quantiles.png)

## Limitations and interpretation

1. Treatment is observational. Pre-policy exposure is economically motivated but not randomly assigned. The firm-level low-wage design provides the most credible inference in this project.
2. The event-study pre-trend tests may have low power; non-rejection is not confirmation of parallel trends.
3. The capital-intensity outcome may react slowly and may also reflect accounting measurement or sector-specific investment cycles.
4. Part-time share and retail/hospitality status are industry-derived exposures. Firm-clustered standard errors may be too optimistic for these comparisons, which are therefore exploratory.
5. The source already conditions on firms observed before and after the policy period, so estimates do not represent all British firms.
6. Capital, labour, wage, and part-time fields are accounting or industry proxies whose upstream units and construction cannot be fully revalidated from the cleaned extract.
7. The quantile models use lambda = 1 and 200 bootstrap replications. Their contemporaneous controls may be post-treatment, so results are reported for historical comparability rather than preferred causal inference.
8. Benjamini-Hochberg adjustment covers the full 29-coefficient Phase 6 robustness matrix as a specification-search diagnostic, not a prospectively registered hypothesis family.

## Reproducibility and next steps

Run `Rscript run_all.R` for the validated mean-model pipeline. Run `Rscript run_quantile_replication.R` and `Rscript run_improved_quantile.R` for the slower quantile modules. Then run `python code/14_generate_final_report.py` and package `report/artifact.json` into the self-contained HTML report. The public repository should not include the private firm-level source or processed files.

The most useful extension would link the same firms to profitability, employment, output prices, and investment measures so that capital-intensity changes can be decomposed into numerator and denominator channels. A second extension would use richer industry-by-time controls or an external comparison group to reduce concern about contemporaneous retail and hospitality shocks.

## Further research questions

- Did retail/hospitality capital intensity fall because capital declined, labour expanded, or both?
- Are upper-distribution industry coefficients stable with more bootstrap replications or alternative panel-quantile estimators?
- Can sector-specific macro controls or external industry trends explain the post-1999 pattern?
- How sensitive are conclusions to alternative definitions of firm capital and employment?

## References

- Draca, Mirko, Stephen Machin, and John Van Reenen. 2011. "Minimum Wages and Firm Profitability." *American Economic Journal: Applied Economics* 3 (1): 129-151. https://doi.org/10.1257/app.3.1.129.
- Harasztosi, Peter, and Attila Lindner. 2019. "Who Pays for the Minimum Wage?" *American Economic Review* 109 (8): 2693-2727. https://doi.org/10.1257/aer.20171445.
- Koenker, Roger. 2004. "Quantile Regression for Longitudinal Data." *Journal of Multivariate Analysis* 91 (1): 74-89. https://doi.org/10.1016/j.jmva.2004.05.006.
- Low Pay Commission. 2019. *20 Years of the National Minimum Wage*. https://www.gov.uk/government/publications/20-years-of-the-national-minimum-wage.
- Office for National Statistics. 2012. *Low Pay, April 2012*. https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/earningsandworkinghours/bulletins/lowpay/2012-11-22.
- Roth, Jonathan. 2022. "Pretest with Caution: Event-Study Estimates after Testing for Parallel Trends." *American Economic Review: Insights* 4 (3): 305-322. https://doi.org/10.1257/aeri.20210236.
- UK Parliament. 1998. *National Minimum Wage Act 1998*. https://www.legislation.gov.uk/ukpga/1998/39/contents.

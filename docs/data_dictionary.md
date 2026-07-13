# Data Dictionary: Frozen Cleaned FAME Source

## Dataset summary

- **Historical source:** cleaned FAME firm-year CSV (the original non-ASCII filename is omitted from the public documentation)
- **Expected grain:** one firm-year observation
- **Rows:** 13,745
- **Columns:** 33
- **Distinct firms:** 2,053
- **Years:** 1994-2002
- **Firm-year duplicates:** 0
- **Panel type:** unbalanced; firms have 2-9 observed years

Units marked **inferred** are based on variable names, the paper, code, and observed magnitudes. They must be confirmed against the original FAME documentation before the final report.

## Source and identifier variables

| Variable | Stored type | Missing | Definition | Validation and caveats |
|---|---|---:|---|---|
| `regno` | string | 0 | Firm registration number / source firm identifier | 2,053 distinct values; preserve leading zeroes. Candidate entity key. |
| `id` | string | 0 | Exported panel identifier | Equals `regno` in all 13,745 rows because Stata value labels were exported. Do not treat as a separate identifier in new code. |
| `year` | integer | 0 | Observation year | Valid range 1994-2002; part of the firm-year key. |
| `month` | integer | 0 | Accounting/reference month | Constant at 3 in all rows. Exact business meaning requires confirmation; it provides no variation for modeling. |

## Firm financial and employment variables

| Variable | Stored type | Missing | Definition | Observed range / caveats |
|---|---|---:|---|---|
| `turn` | integer | 0 | Firm turnover, monetary unit **inferred** to be GBP thousands | 1 to 22,845,000. Confirm unit and nominal/real status. |
| `emp` | integer | 0 | Employment / employee count | 1 to 156,000; no zero or negative observations. |
| `renu` | integer | 0 | Employee remuneration or payroll, monetary unit **inferred** to be GBP thousands | 1 to 4,724,000. Exact FAME label requires confirmation. |
| `netprofit` | integer | 0 | Net profit, monetary unit **inferred** to be GBP thousands | -12,694,000 to 4,746,000; losses are allowed. |
| `cap` | integer | 0 | Tangible fixed assets / capital stock, monetary unit **inferred** to be GBP thousands | 1 to 21,625,000; no zero or negative values after historical cleaning. |
| `avwage` | numeric | 0 | Average annual wage, interpreted as GBP thousands per employee | 0.1481 to 934.5. Approximately equals `renu / emp`, but two rows have material inconsistencies that require investigation. |
| `ln_avwage` | numeric | 0 | Natural logarithm of `avwage` | -1.9101 to 6.8400; matches `ln(avwage)` within source precision. |

## Labour-composition variables

| Variable | Stored type | Missing | Definition | Observed range / caveats |
|---|---|---:|---|---|
| `unionmem` | numeric | 0 | Industry proportion of union members | 0 to 1. Confirm source year and aggregation level. |
| `female` | numeric | 0 | Industry proportion of female workers | 0 to 0.9189. |
| `ptwk` | numeric | 0 | Industry proportion of part-time workers | 0 to 0.7126. Used both as a control and to construct treatment exposure in historical code. |

## Industry indicators

| Variable | Stored type | Missing | Definition | Validation and caveats |
|---|---|---:|---|---|
| `manuf` | integer 0/1 | 0 | Manufacturing indicator | Binary. |
| `whsle` | integer 0/1 | 0 | Wholesale-trade indicator | Binary. |
| `retail` | integer 0/1 | 0 | Retail-trade indicator | Binary. |
| `hospitality` | integer 0/1 | 0 | Hospitality indicator | Binary. |
| `bizservices` | integer 0/1 | 0 | Business-services indicator | Binary. |

The five industry indicators are mutually exclusive in the frozen data: 7,986 rows have exactly one of the indicators equal to 1, and 5,759 rows have all five equal to 0. The omitted industries require source documentation before they are described in the final report.

## Historical sample-selection variables

| Variable | Stored type | Missing | Definition | Validation and caveats |
|---|---|---:|---|---|
| `pre` | integer | 0 | Firm has at least one observation before 2000 | Constant at 1 because the historical cleaning step already filtered the sample. |
| `post` | integer | 0 | Firm has at least one observation in or after 2000 | Constant at 1 because the historical cleaning step already filtered the sample. |

These fields document the historical survivorship rule but cannot reconstruct firms removed before the CSV was exported.

## Outcome variables

| Variable | Stored type | Missing | Definition | Validation and caveats |
|---|---|---:|---|---|
| `caplab_ratio` | numeric | 0 | Capital-labour ratio: `cap / emp` | 0.00735 to 112,046; formula verified for all rows. Strong right tail requires sensitivity analysis. |
| `ln_caplab` | numeric | 0 | Natural logarithm of `caplab_ratio` | -4.9127 to 11.6267; formula verified for all rows. Primary historical regression outcome. |

## Policy-period and treatment variables

| Variable | Stored type | Missing | Definition | Validation and caveats |
|---|---|---:|---|---|
| `post2000` | integer 0/1 | 0 | 1 for 2000-2002; 0 for 1994-1999 | Correctly matches the historical code. The improved design will treat 1999 explicitly as a transition year. |
| `lowwage` | numeric 0/1 | 11,748 | 1 when `avwage < 12` in 1999 | Intentionally populated only in 1999. |
| `treat_1` | numeric 0/1 | 246 | Firm-level low-wage treatment derived from `lowwage` | 242 treated firms, 1,755 controls, 56 firms missing because they have no 1999 observation. Stable within firms. |
| `pt99` | numeric | 11,748 | `ptwk` in 1999 | Intentionally populated only in 1999; 132 distinct non-missing values. |
| `pt_i` | numeric | 246 | Firm-level 1999 part-time exposure, propagated across years | Missing for 56 firms / 246 rows with no 1999 observation. |
| `treat_2` | integer 0/1 | 0 | Historical high-part-time treatment: `pt_i > 0.30` | Contains a confirmed coding error: all 56 firms with missing `pt_i` were classified as treated because of Stata missing-value ordering. Historical counts are 332 treated and 1,721 controls. |
| `treat_3` | integer 0/1 | 0 | Retail or hospitality exposure | 100 treated firms and 1,953 controls; stable within firms in the frozen data. |
| `did1` | numeric 0/1 | 246 | `treat_1 * post2000` | Formula verified wherever `treat_1` is observed. |
| `did2` | integer 0/1 | 0 | `treat_2 * post2000` | Formula matches the stored but incorrectly classified `treat_2`. Must be regenerated after correction. |
| `did3` | integer 0/1 | 0 | `treat_3 * post2000` | Formula verified. |

## Variable-level open questions

1. Confirm monetary units, price basis, and accounting definitions for `turn`, `renu`, `netprofit`, and `cap` using FAME documentation.
2. Confirm whether `avwage` was supplied by the source or constructed upstream. Two observations materially disagree with `renu / emp`.
3. Confirm the meaning of constant `month = 3` and whether the source was intentionally restricted to March accounts.
4. Identify the industries represented by the all-zero industry-dummy category.
5. Determine whether firm-level capital values are nominal and whether an inflation-adjusted sensitivity measure is appropriate.

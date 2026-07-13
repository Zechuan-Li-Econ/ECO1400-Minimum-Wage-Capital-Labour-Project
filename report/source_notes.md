# Final Report Source Notes

## Reporting job

- **Question:** Does the introduction of the UK National Minimum Wage coincide with capital deepening among more-exposed firms?
- **Audience:** Technical readers reviewing an econometrics portfolio project.
- **Scope:** UK firm panel, 1994-2002, with 1999 treated as a transition year in the preferred DID specifications.
- **Comparison basis:** Within-firm changes for treated versus control firms, with year effects and firm-clustered inference.
- **Success criterion:** A conclusion supported consistently by the preferred mean DID, event study, robustness matrix, and panel-quantile extension.

## Required-section mapping

| Technical-report role | Final report section |
|---|---|
| Title | Report title and authorship note |
| Technical summary | Technical summary |
| Key findings with visual evidence | Main DID and event-study sections |
| Scope, data, and metric definitions | Data and measurement |
| Methodology | Replication audit and improved design |
| Limitations, uncertainty, and robustness | Robustness, quantile results, and limitations |
| Recommended next steps | Reproducibility and next steps |
| Further questions | Further research |

The institutional context and references are added because this is a portfolio research report. A separate visible sources appendix is included because the user requested citations.

## Chart map

| Report segment | Analytical question | Visual | Fields | Supported claim |
|---|---|---|---|---|
| Event study | Did treated firms diverge before or after the policy? | Multi-series line chart plus Figure 6 with confidence intervals | year, estimate, treatment, confidence bounds, p-value | Pre-trend joint tests do not reject, while retail/hospitality post-policy estimates are negative in several years. |
| Robustness | Which estimates survive alternative definitions and samples? | Figure 7 coefficient matrix | treatment family, specification, estimate, confidence bounds, adjusted p-value | Low-wage and part-time effects remain near zero; industry evidence is specification-sensitive. |
| Quantiles | Are effects concentrated in parts of the conditional outcome distribution? | Multi-series line chart plus Figure 8 with confidence intervals | quantile, estimate, treatment, confidence bounds, p-value | All 27 pointwise intervals include zero. |
| Data context | How are exposure measures distributed? | Figures 1 and 2 | pre-policy wage and part-time exposure distributions | Treatment indicators are threshold-based summaries of heterogeneous firms. |

## Omitted or bounded evidence

- Firm-level data are confidential and excluded from public report artifacts. Only aggregate outputs are embedded.
- The HTML artifact uses reviewed aggregate datasets and omits firm identifiers.
- The PDF uses static PNG figures produced by the R pipeline; the HTML uses native charts backed by the same aggregate CSV outputs.
- The improved quantile module was executed once with fixed seeds and 200 bootstrap replications per model. A second full bootstrap rerun was not performed because of its approximately 12.6-minute runtime on the verified machine.
- The report does not claim that non-rejection of event-study pre-trends proves parallel trends; Roth (2022) explains why such tests can have low power.

## Source identities

Model values are read from files under `outputs/models`, `outputs/tables`, and `outputs/validation`. Institutional and literature claims use the URLs recorded in `references.bib`. The original team submission remains in the parent project and is acknowledged through `docs/project_provenance.md`.

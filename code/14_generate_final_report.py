#!/usr/bin/env python3
"""Build the final aggregate tables, report sources, artifact JSON, and PDF.

This script deliberately reads only public aggregate outputs. It never imports or
exports firm identifiers and can therefore be run after the R analysis pipeline.
"""

from __future__ import annotations

import csv
import hashlib
import json
import math
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

try:
    from PIL import Image as PILImage
    from reportlab.lib import colors
    from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY, TA_LEFT
    from reportlab.lib.pagesizes import letter
    from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
    from reportlab.lib.units import inch
    from reportlab.platypus import (
        Image,
        KeepTogether,
        PageBreak,
        Paragraph,
        SimpleDocTemplate,
        Spacer,
        Table,
        TableStyle,
    )
except ImportError as exc:  # pragma: no cover - clear setup message
    raise SystemExit(
        "Missing report dependency. Run: pip install -r environment/requirements-report.txt"
    ) from exc


ROOT = Path(__file__).resolve().parents[1]
OUT_MODELS = ROOT / "outputs" / "models"
OUT_TABLES = ROOT / "outputs" / "tables"
OUT_VALIDATION = ROOT / "outputs" / "validation"
FIGURES = ROOT / "outputs" / "figures"
REPORT = ROOT / "report"
PDF_DIR = REPORT / "output" / "pdf"
SOURCE_DATE_EPOCH = os.getenv("SOURCE_DATE_EPOCH")
GENERATED_AT = (
    datetime.fromtimestamp(int(SOURCE_DATE_EPOCH), timezone.utc)
    if SOURCE_DATE_EPOCH
    else datetime.now(timezone.utc)
).replace(microsecond=0).isoformat().replace("+00:00", "Z")
TITLE = "Minimum Wages and Firms' Capital-Labour Decisions"
SUBTITLE = "Independent Replication and Methodological Extension"
AUTHOR = "Zechuan Li"


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


def num(value: str | float | int | None) -> float:
    if value is None or value == "":
        return math.nan
    return float(value)


def integer(value: str | float | int) -> int:
    return int(float(value))


def fmt_est(value: float) -> str:
    return f"{value:.3f}"


def fmt_se(value: float) -> str:
    return f"({value:.3f})"


def fmt_p(value: float) -> str:
    return "<0.001" if value < 0.001 else f"{value:.3f}"


def fmt_ci(low: float, high: float) -> str:
    return f"[{low:.3f}, {high:.3f}]"


def select_one(rows: list[dict[str, str]], **criteria: str) -> dict[str, str]:
    found = [row for row in rows if all(row.get(key) == value for key, value in criteria.items())]
    if len(found) != 1:
        raise ValueError(f"Expected one row for {criteria}; found {len(found)}")
    return found[0]


def write_csv(path: Path, rows: list[dict[str, object]], fields: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


baseline = read_csv(OUT_TABLES / "baseline_key_results.csv")
did = read_csv(OUT_TABLES / "improved_did_key_results.csv")
event = read_csv(OUT_MODELS / "event_study_coefficients.csv")
robust = read_csv(OUT_MODELS / "robustness_coefficients.csv")
quantile = read_csv(OUT_MODELS / "improved_panel_quantile_coefficients.csv")
pretrends = read_csv(OUT_VALIDATION / "event_study_pretrend_tests.csv")
exposure = read_csv(OUT_VALIDATION / "prepolicy_exposure_counts.csv")


PRIMARY_MODELS = [
    ("Low-wage firms", "improved_did_lowwage_primary"),
    ("High part-time exposure", "improved_did_parttime_primary"),
    ("Retail or hospitality", "improved_did_industry_primary"),
]

primary_rows: list[dict[str, object]] = []
for label, model_id in PRIMARY_MODELS:
    row = select_one(did, model_id=model_id)
    primary_rows.append(
        {
            "treatment": label,
            "estimate": num(row["estimate"]),
            "std_error": num(row["std_error"]),
            "conf_low_95": num(row["conf_low_95"]),
            "conf_high_95": num(row["conf_high_95"]),
            "p_value": num(row["p_value"]),
            "observations": integer(row["observations"]),
            "firms": integer(row["firms"]),
            "interpretation": (
                "No detectable average effect"
                if label != "Retail or hospitality"
                else "Negative estimate; sensitivity required"
            ),
        }
    )

write_csv(
    OUT_TABLES / "final_primary_results.csv",
    primary_rows,
    [
        "treatment",
        "estimate",
        "std_error",
        "conf_low_95",
        "conf_high_95",
        "p_value",
        "observations",
        "firms",
        "interpretation",
    ],
)


replication_ids = [
    ("Historical low-wage DID", "table3_capital_did1_c3"),
    ("Historical part-time DID (bug)", "table4_capital_did2_historical_c3"),
    ("Corrected part-time DID", "corrected_capital_did2_c3"),
    ("Historical retail/hospitality DID", "table5_capital_did3_c3"),
]
replication_rows: list[dict[str, object]] = []
for label, model_id in replication_ids:
    row = select_one(baseline, model_id=model_id)
    replication_rows.append(
        {
            "specification": label,
            "estimate": num(row["estimate"]),
            "std_error": num(row["std_error"]),
            "p_value": num(row["p_value"]),
            "observations": integer(row["observations"]),
            "firms": integer(row["firms"]),
            "treatment_version": row["treatment_version"],
        }
    )
write_csv(
    OUT_TABLES / "final_replication_audit.csv",
    replication_rows,
    ["specification", "estimate", "std_error", "p_value", "observations", "firms", "treatment_version"],
)


selected_specs = {
    "Low-wage firms": ["primary", "balanced_panel", "placebo_1997"],
    "High part-time exposure": ["primary", "balanced_panel", "placebo_1997"],
    "Retail or hospitality": [
        "primary",
        "balanced_panel",
        "winsor_1_99",
        "retail_only",
        "hospitality_only",
        "placebo_1997",
    ],
}
robust_selected: list[dict[str, object]] = []
for family, specs in selected_specs.items():
    for spec in specs:
        row = select_one(robust, treatment_family=family, specification_id=spec)
        robust_selected.append(
            {
                "treatment": family,
                "specification": row["specification_label"],
                "estimate": num(row["estimate"]),
                "std_error": num(row["std_error"]),
                "p_value": num(row["p_value"]),
                "p_value_bh": num(row["p_value_bh"]),
                "same_sign_as_primary": row["same_sign_as_primary"].lower() == "true",
            }
        )
write_csv(
    OUT_TABLES / "final_robustness_selected.csv",
    robust_selected,
    ["treatment", "specification", "estimate", "std_error", "p_value", "p_value_bh", "same_sign_as_primary"],
)


quantile_summary: list[dict[str, object]] = []
for treatment in ["Low-wage firms", "High part-time exposure", "Retail or hospitality"]:
    rows = [row for row in quantile if row["treatment"] == treatment]
    min_p = min(num(row["p_value"]) for row in rows)
    min_bh = min(num(row["p_value_bh"]) for row in rows)
    quantile_summary.append(
        {
            "treatment": treatment,
            "quantiles": len(rows),
            "min_p_value": min_p,
            "min_bh_p_value": min_bh,
            "intervals_containing_zero": sum(row["interval_contains_zero"].lower() == "true" for row in rows),
            "bootstrap_replications": integer(rows[0]["bootstrap_replications"]),
            "firms": integer(rows[0]["firms"]),
        }
    )
write_csv(
    OUT_TABLES / "final_quantile_summary.csv",
    quantile_summary,
    [
        "treatment",
        "quantiles",
        "min_p_value",
        "min_bh_p_value",
        "intervals_containing_zero",
        "bootstrap_replications",
        "firms",
    ],
)


def markdown_table(rows: list[dict[str, object]], columns: list[tuple[str, str]]) -> str:
    header = "| " + " | ".join(label for _, label in columns) + " |"
    rule = "|" + "|".join("---" for _ in columns) + "|"
    body = []
    for row in rows:
        cells = []
        for key, _ in columns:
            value = row[key]
            if key in {"estimate", "std_error"}:
                cells.append(f"{float(value):.3f}")
            elif "p_value" in key:
                cells.append(fmt_p(float(value)))
            else:
                cells.append(str(value))
        body.append("| " + " | ".join(cells) + " |")
    return "\n".join([header, rule, *body])


industry_primary = next(row for row in primary_rows if row["treatment"] == "Retail or hospitality")
min_bh = min(num(row["p_value_bh"]) for row in robust)
all_quantile_zero = sum(row["interval_contains_zero"].lower() == "true" for row in quantile)

paper_md = f"""# {TITLE}

## {SUBTITLE}

**Author:** {AUTHOR}  
**Project type:** Independent replication and methodological extension  
**Analysis window:** 1994-2002  
**Generated:** {GENERATED_AT[:10]}

> **Provenance.** This report is an independently written redevelopment by Zechuan Li. The research question and source data originated in an earlier ECO1400 team project by Qikai Zong, Shuaiyu Li, and Zechuan Li. The report does not present the earlier team submission as solo work.

## Technical summary

The firm-level low-wage estimate is {fmt_est(primary_rows[0]['estimate'])} (p = {fmt_p(primary_rows[0]['p_value'])}) and does not show robust capital deepening. The industry-derived part-time estimate is {fmt_est(primary_rows[1]['estimate'])} (p = {fmt_p(primary_rows[1]['p_value'])}) but is exploratory because firm clustering may understate uncertainty. Retail and hospitality firms have a negative estimate of {fmt_est(industry_primary['estimate'])}, but it weakens in a balanced panel and is also exploratory. All {len(quantile)} panel-quantile confidence intervals contain zero.

The firm-level low-wage design supplies the most credible inferential evidence and does not establish an average shift toward capital intensity. The part-time and retail/hospitality comparisons are exploratory because their exposure measures are industry based and the available data do not support inference clustered at the exposure-assignment level.

## Policy and research context

The National Minimum Wage Act 1998 created the statutory framework, and the UK National Minimum Wage took effect on 1 April 1999. The adult rate was GBP 3.60 per hour and the development rate for ages 18-21 was GBP 3.00 (UK Parliament 1998; Low Pay Commission 2019; ONS 2012). Prior firm-level work uses pre-policy wage exposure to study how the reform affected profitability (Draca, Machin, and Van Reenen 2011). Evidence from other countries also shows that firms may adjust prices, employment, profits, or capital intensity, so an effect on the capital-labour ratio is theoretically plausible but not mechanically required (Harasztosi and Lindner 2019).

## Data and measurement

The frozen source is an unbalanced firm-year panel with 13,745 observations and 2,053 firms from 1994 through 2002, already restricted to firms observed on both sides of the policy period. The outcome is log capital intensity, `ln(K/L)`, an accounting proxy whose upstream units cannot be fully revalidated from the cleaned extract. Low-wage exposure uses firm wage averages; high-part-time exposure averages an industry part-time-share proxy within firm; and the industry indicator identifies retail or hospitality firms. The primary DID excludes 1999 and compares 1994-1998 with 2000-2002.

Confidential firm identifiers and the source microdata are excluded from the public repository. The report and HTML artifact contain only aggregate coefficients, uncertainty measures, sample sizes, and validation summaries.

## Replication audit: correcting the code does not overturn the central result

The historical capital-intensity models are reproducible from independently rewritten code. A coding error in the historical part-time treatment treated missing values as controls. Preserving missingness changes the estimate from -0.001 (p = 0.988) to -0.011 (p = 0.862). This correction changes the sample and treatment count but not the substantive conclusion. The historical retail/hospitality estimate is negative and significant, while the low-wage estimate is near zero.

{markdown_table(replication_rows, [('specification','Specification'),('estimate','Estimate'),('std_error','SE'),('p_value','p-value'),('firms','Firms')])}

## Improved design

The improved mean models estimate firm and year fixed effects with standard errors clustered by firm. Firm clustering aligns with the firm-level low-wage exposure. For industry-derived part-time and retail/hospitality exposures, firm-clustered uncertainty is retained only as a diagnostic and may be too optimistic. Treatment status is determined from pre-policy information; 1999 is excluded from the binary DID. Joint pre-trend tests are diagnostics, not proof of parallel trends (Roth 2022).

The exploratory panel-quantile extension estimates nine conditional quantiles from 0.1 to 0.9 with penalized firm effects (lambda = 1), explicit year effects, 200 weighted bootstrap replications, and fixed seeds. Its contemporaneous controls may be post-treatment, so it is retained for historical comparability rather than preferred causal inference.

## Main DID results: only the industry comparison is negative in the primary specification

{markdown_table(primary_rows, [('treatment','Treatment'),('estimate','Estimate'),('std_error','SE'),('p_value','p-value'),('observations','N'),('firms','Firms')])}

The low-wage confidence interval is wide and its point estimate is close to zero. The part-time coefficient is also close to zero, but its industry-derived exposure makes the firm-clustered interval exploratory. The retail/hospitality estimate is -0.258 log points; it too is exploratory because industry exposure may capture sector shocks and requires broader-level inference unavailable in this extract.

## Event study: no joint pre-trend rejection, but limited power remains

The joint 1994-1997 interaction tests have p-values of {fmt_p(num(pretrends[0]['p_value']))}, {fmt_p(num(pretrends[1]['p_value']))}, and {fmt_p(num(pretrends[2]['p_value']))} for low-wage, high-part-time, and retail/hospitality treatments. Post-policy low-wage estimates are statistically insignificant. The part-time 2001 coefficient is negative but marginal (p = 0.065). Retail/hospitality coefficients are negative in 1999-2002 and statistically significant in 1999-2001 except at conventional levels in 2002. These patterns are compatible with a sector-relative decline but do not isolate the minimum wage from other sector-specific changes.

![Event-study estimates with 95% confidence intervals](../outputs/figures/figure_06_event_study_prepolicy.png)

## Robustness: the industry estimate is directionally persistent but not stable

Across a diagnostic family containing all 29 Phase 6 robustness coefficients, all low-wage and part-time estimates are insignificant at 5%. The retail/hospitality coefficient becomes insignificant in the balanced panel and for retail alone. No coefficient has a BH-adjusted p-value below 0.05; this adjustment describes the completed specification search rather than a preregistered confirmatory family.

{markdown_table(robust_selected, [('treatment','Treatment'),('specification','Specification'),('estimate','Estimate'),('p_value','p-value'),('p_value_bh','BH p-value')])}

![Robustness matrix](../outputs/figures/figure_07_robustness_matrix.png)

## Quantile results: heterogeneity is not statistically established

All {all_quantile_zero} pointwise 95% confidence intervals contain zero. The smallest unadjusted p-values occur toward the upper quantiles for part-time and retail/hospitality exposure, but the minimum adjusted p-value is {min(row['min_bh_p_value'] for row in quantile_summary):.3f}. The increasingly negative upper-quantile industry coefficients are therefore descriptive rather than statistically reliable evidence of heterogeneous treatment effects.

{markdown_table(quantile_summary, [('treatment','Treatment'),('quantiles','Quantiles'),('min_p_value','Minimum p'),('min_bh_p_value','Minimum BH p'),('intervals_containing_zero','CIs containing zero')])}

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
"""
(REPORT / "paper.md").write_text(paper_md, encoding="utf-8")


def source(source_id: str, label: str, path: str | None = None, href: str | None = None, description: str | None = None) -> dict[str, object]:
    item: dict[str, object] = {"id": source_id, "label": label}
    if path:
        item["path"] = path
    if href:
        item["href"] = href
    if description:
        item["query"] = {
            "engine": "DuckDB",
            "language": "SQL",
            "sql": f"SELECT * FROM read_csv_auto('{path}')" if path and path.endswith(".csv") else "SELECT 'See aggregate validation directory' AS evidence_scope",
            "description": description,
            "tables_used": [path] if path else [],
            "filters": ["Aggregate model output only; no firm identifiers"],
            "executed_at": GENERATED_AT,
        }
    return item


sources = [
    source("src_primary", "Preferred DID results", "outputs/tables/final_primary_results.csv", description="Generated by the fixed-effects DID pipeline and selected by code/14_generate_final_report.py."),
    source("src_replication", "Historical replication audit", "outputs/tables/final_replication_audit.csv", description="Historical and corrected mean-model coefficients generated by the independent replication pipeline."),
    source("src_event", "Event-study coefficients", "outputs/models/event_study_coefficients.csv", description="Firm and year fixed-effects event-study coefficients with 1998 as the reference year."),
    source("src_robust", "Robustness coefficients", "outputs/models/robustness_coefficients.csv", description="Twenty-nine pre-specified and sensitivity estimates with Benjamini-Hochberg adjusted p-values."),
    source("src_quantile", "Improved panel-quantile coefficients", "outputs/models/improved_panel_quantile_coefficients.csv", description="Penalized panel-quantile estimates with year effects and 200 weighted bootstrap replications."),
    source("src_validation", "Validation results", "outputs/validation", description="Aggregate sample, treatment, pre-trend, and automated test summaries."),
    source("ref_lpc", "Low Pay Commission: 20 years of the NMW", href="https://www.gov.uk/government/publications/20-years-of-the-national-minimum-wage"),
    source("ref_ons", "ONS: Low Pay, April 2012", href="https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/earningsandworkinghours/bulletins/lowpay/2012-11-22"),
    source("ref_draca", "Draca, Machin, and Van Reenen (2011)", href="https://www.aeaweb.org/articles?id=10.1257/app.3.1.129"),
    source("ref_roth", "Roth (2022)", href="https://pubs.aeaweb.org/doi/10.1257/aeri.20210236"),
]


event_dataset = []
for row in event:
    if row["reference_year"].lower() == "true":
        continue
    event_dataset.append(
        {
            "year": integer(row["year"]),
            "estimate": num(row["estimate"]),
            "conf_low_95": num(row["conf_low_95"]),
            "conf_high_95": num(row["conf_high_95"]),
            "p_value": num(row["p_value"]),
            "treatment": row["treatment"],
            "reference_year": 1998,
            "outcome": "log capital intensity",
        }
    )

quantile_dataset = [
    {
        "quantile": num(row["quantile"]),
        "estimate": num(row["estimate"]),
        "conf_low_95": num(row["conf_low_95"]),
        "conf_high_95": num(row["conf_high_95"]),
        "p_value": num(row["p_value"]),
        "p_value_bh": num(row["p_value_bh"]),
        "treatment": row["treatment"],
        "bootstrap_replications": integer(row["bootstrap_replications"]),
        "outcome": "log capital intensity",
    }
    for row in quantile
]

cards = []
for idx, row in enumerate(primary_rows, start=1):
    cards.append(
        {
            "id": f"card_primary_{idx}",
            "description": f"Preferred pre-policy DID coefficient for {row['treatment']}; 1999 excluded.",
            "dataset": "primary_results",
            "sourceId": "src_primary",
            "filter": {"treatment": row["treatment"]},
            "metrics": [
                {"label": str(row["treatment"]), "field": "estimate", "format": "number", "signed": True},
                {"label": "p-value", "field": "p_value", "format": "number"},
            ],
        }
    )

manifest = {
    "version": 1,
    "surface": "report",
    "title": TITLE,
    "description": SUBTITLE,
    "generatedAt": GENERATED_AT,
    "sources": sources,
    "cards": cards,
    "charts": [
        {
            "id": "chart_event",
            "title": "Event-study coefficients",
            "subtitle": "1994-2002; 1998 reference year; coefficients are changes in log capital intensity",
            "type": "line",
            "intent": "trend",
            "question": "How did treated-control differences evolve around the 1999 policy introduction?",
            "rationale": "A multi-series line chart makes timing and treatment-family differences visible; the PDF figure adds confidence intervals.",
            "dataset": "event_study",
            "sourceId": "src_event",
            "encodings": {
                "x": {"field": "year", "type": "temporal", "label": "Year"},
                "y": {"field": "estimate", "type": "quantitative", "label": "Coefficient", "format": "number"},
                "color": {"field": "treatment", "type": "nominal", "label": "Treatment"},
                "tooltip": [
                    {"field": "conf_low_95", "type": "quantitative", "label": "95% CI lower"},
                    {"field": "conf_high_95", "type": "quantitative", "label": "95% CI upper"},
                    {"field": "p_value", "type": "quantitative", "label": "p-value"},
                ],
            },
            "layout": "full",
            "referenceLines": [{"axis": "y", "value": 0, "label": "No effect"}],
        },
        {
            "id": "chart_quantile",
            "title": "Improved panel-quantile coefficients",
            "subtitle": "Quantiles 0.1-0.9; 200 bootstrap replications per model",
            "type": "line",
            "intent": "trend",
            "question": "Do treatment coefficients differ across the conditional outcome distribution?",
            "rationale": "A multi-series line chart shows whether estimates change systematically across quantiles; the PDF figure adds confidence intervals.",
            "dataset": "quantile_results",
            "sourceId": "src_quantile",
            "encodings": {
                "x": {"field": "quantile", "type": "quantitative", "label": "Quantile"},
                "y": {"field": "estimate", "type": "quantitative", "label": "Coefficient", "format": "number"},
                "color": {"field": "treatment", "type": "nominal", "label": "Treatment"},
                "tooltip": [
                    {"field": "conf_low_95", "type": "quantitative", "label": "95% CI lower"},
                    {"field": "conf_high_95", "type": "quantitative", "label": "95% CI upper"},
                    {"field": "p_value_bh", "type": "quantitative", "label": "BH p-value"},
                ],
            },
            "layout": "full",
            "referenceLines": [{"axis": "y", "value": 0, "label": "No effect"}],
        },
    ],
    "tables": [
        {
            "id": "table_primary",
            "title": "Preferred difference-in-differences estimates",
            "subtitle": "Pre-policy exposure; 1999 transition year excluded; firm-clustered standard errors",
            "dataset": "primary_results",
            "sourceId": "src_primary",
            "density": "spacious",
            "layout": "full",
            "defaultSort": {"field": "treatment", "direction": "asc"},
            "columns": [
                {"field": "treatment", "label": "Treatment", "type": "text"},
                {"field": "estimate", "label": "Estimate", "format": "number", "movement": True},
                {"field": "std_error", "label": "SE", "format": "number"},
                {"field": "p_value", "label": "p-value", "format": "number"},
                {"field": "observations", "label": "N", "format": "number"},
                {"field": "firms", "label": "Firms", "format": "number"},
            ],
        },
        {
            "id": "table_robust",
            "title": "Selected robustness estimates",
            "subtitle": "Primary, balanced-panel, placebo, and sector-decomposition specifications",
            "dataset": "robustness_selected",
            "sourceId": "src_robust",
            "density": "dense",
            "layout": "full",
            "defaultSort": {"field": "treatment", "direction": "asc"},
            "columns": [
                {"field": "treatment", "label": "Treatment", "type": "text"},
                {"field": "specification", "label": "Specification", "type": "text"},
                {"field": "estimate", "label": "Estimate", "format": "number", "movement": True},
                {"field": "p_value", "label": "p-value", "format": "number"},
                {"field": "p_value_bh", "label": "BH p-value", "format": "number"},
            ],
        },
    ],
    "blocks": [
        {"id": "title", "type": "markdown", "body": f"# {TITLE}"},
        {"id": "summary", "type": "markdown", "body": f"## The firm-level low-wage design does not show robust capital deepening\n\nThe low-wage estimate is close to zero. Part-time and retail/hospitality comparisons are exploratory because exposure is industry derived and firm clustering may understate their uncertainty. All 27 panel-quantile intervals include zero."},
        {"id": "metrics", "type": "metric-strip", "cardIds": [card["id"] for card in cards]},
        {"id": "definitions", "type": "markdown", "body": "## Treatment is fixed before the policy\n\nLow-wage exposure is firm based; part-time share and retail/hospitality status are industry-derived proxies. Models include firm and year effects. Firm-clustered inference is primary only for the low-wage design and diagnostic for the industry-derived comparisons."},
        {"id": "primary_text", "type": "markdown", "body": "## Only the industry comparison is negative in the primary DID\n\nThe low-wage and part-time confidence intervals span zero, while retail/hospitality has a negative coefficient. The industry result is not labeled causal because contemporaneous sector shocks remain plausible."},
        {"id": "primary_table_block", "type": "table", "tableId": "table_primary"},
        {"id": "event_text", "type": "markdown", "body": "## Event-study timing supports caution, not proof of parallel trends\n\nJoint pre-policy tests do not reject for any treatment family, but such tests can have low power. Post-policy retail/hospitality coefficients are negative in several years; low-wage estimates are insignificant."},
        {"id": "event_chart_block", "type": "chart", "chartId": "chart_event"},
        {"id": "robust_text", "type": "markdown", "body": "## The industry pattern is directionally persistent but sample-sensitive\n\nLow-wage and part-time findings remain insignificant across tested variations. The retail/hospitality estimate becomes insignificant in the balanced panel and for retail alone. No result survives Benjamini-Hochberg adjustment across the full 29-specification matrix."},
        {"id": "robust_table_block", "type": "table", "tableId": "table_robust"},
        {"id": "quantile_text", "type": "markdown", "body": "## Quantile models do not establish heterogeneous effects\n\nAll 27 pointwise confidence intervals contain zero. Upper-quantile patterns are descriptive because adjusted p-values remain above conventional thresholds."},
        {"id": "quantile_chart_block", "type": "chart", "chartId": "chart_quantile"},
        {"id": "limits", "type": "markdown", "body": "## Uncertainty limits causal interpretation\n\nTreatment is observational; the source conditions on surviving firms; industry-derived exposure complicates clustering; measurement units cannot be fully revalidated; and exploratory quantile intervals use 200 bootstrap replications with potentially post-treatment controls."},
        {"id": "next", "type": "markdown", "body": "## Next steps should separate capital and labour adjustment channels\n\nLinking investment, employment, profitability, and price outcomes would show whether capital intensity changed through the numerator or denominator. Richer industry-by-time controls or an external comparison group would also strengthen identification."},
        {"id": "questions", "type": "markdown", "body": "## Further questions\n\n- Did retail/hospitality capital intensity fall because capital declined, labour expanded, or both?\n- Are upper-quantile patterns stable with more bootstrap replications?\n- Can external sector trends explain the post-1999 industry pattern?"},
        {"id": "provenance", "type": "markdown", "body": "## Authorship and provenance\n\nZechuan Li is the sole author of this independently rewritten extension. The original ECO1400 team project by Qikai Zong, Shuaiyu Li, and Zechuan Li is acknowledged as the source of the research question and historical materials. Private firm-level data are excluded from this artifact."},
    ],
}

artifact = {
    "surface": "report",
    "manifest": manifest,
    "snapshot": {
        "version": 1,
        "generatedAt": GENERATED_AT,
        "status": "ready",
        "datasets": {
            "primary_results": primary_rows,
            "replication_audit": replication_rows,
            "event_study": event_dataset,
            "robustness_selected": robust_selected,
            "quantile_results": quantile_dataset,
            "quantile_summary": quantile_summary,
        },
    },
    "sources": sources,
}
(REPORT / "artifact.json").write_text(json.dumps(artifact, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name="ReportTitle", parent=styles["Title"], fontName="Helvetica-Bold", fontSize=25, leading=30, textColor=colors.HexColor("#17324D"), alignment=TA_LEFT, spaceAfter=16))
styles.add(ParagraphStyle(name="ReportSubtitle", parent=styles["Normal"], fontName="Helvetica", fontSize=14, leading=19, textColor=colors.HexColor("#44657E"), spaceAfter=24))
styles.add(ParagraphStyle(name="ReportH1", parent=styles["Heading1"], fontName="Helvetica-Bold", fontSize=16, leading=20, textColor=colors.HexColor("#17324D"), spaceBefore=15, spaceAfter=8, keepWithNext=True))
styles.add(ParagraphStyle(name="ReportH2", parent=styles["Heading2"], fontName="Helvetica-Bold", fontSize=12, leading=15, textColor=colors.HexColor("#255D7A"), spaceBefore=10, spaceAfter=6, keepWithNext=True))
styles.add(ParagraphStyle(name="BodyJ", parent=styles["BodyText"], fontName="Helvetica", fontSize=9.3, leading=13.4, alignment=TA_JUSTIFY, spaceAfter=7))
styles.add(ParagraphStyle(name="Small", parent=styles["BodyText"], fontName="Helvetica", fontSize=7.8, leading=10.5, textColor=colors.HexColor("#536575"), spaceAfter=5))
styles.add(ParagraphStyle(name="Callout", parent=styles["BodyText"], fontName="Helvetica", fontSize=10, leading=14, textColor=colors.HexColor("#17324D"), backColor=colors.HexColor("#EAF2F7"), borderColor=colors.HexColor("#A9C4D4"), borderWidth=0.5, borderPadding=9, spaceBefore=5, spaceAfter=10))
styles.add(ParagraphStyle(name="Ref", parent=styles["BodyText"], fontName="Helvetica", fontSize=7.6, leading=10.2, leftIndent=12, firstLineIndent=-12, spaceAfter=4))
styles.add(ParagraphStyle(name="Footer", parent=styles["Normal"], fontName="Helvetica", fontSize=7.5, textColor=colors.HexColor("#6B7785"), alignment=TA_CENTER))


def p(text: str, style: str = "BodyJ") -> Paragraph:
    text = text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    text = text.replace("GBP", "£")
    return Paragraph(text, styles[style])


def pdf_table(data: list[list[str]], widths: list[float], font_size: float = 7.3) -> Table:
    formatted = [[Paragraph(str(cell), styles["Small"]) for cell in row] for row in data]
    table = Table(formatted, colWidths=widths, repeatRows=1, hAlign="LEFT")
    table.setStyle(
        TableStyle(
            [
                ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#17324D")),
                ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
                ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                ("FONTSIZE", (0, 0), (-1, -1), font_size),
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("GRID", (0, 0), (-1, -1), 0.35, colors.HexColor("#C7D2DA")),
                ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#F4F7F9")]),
                ("LEFTPADDING", (0, 0), (-1, -1), 5),
                ("RIGHTPADDING", (0, 0), (-1, -1), 5),
                ("TOPPADDING", (0, 0), (-1, -1), 4),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
            ]
        )
    )
    return table


def scaled_image(path: Path, max_width: float = 6.9 * inch, max_height: float = 4.9 * inch) -> Image:
    with PILImage.open(path) as image:
        width, height = image.size
    scale = min(max_width / width, max_height / height)
    return Image(str(path), width=width * scale, height=height * scale)


class NumberedCanvasMixin:
    pass


def footer(canvas, doc):
    canvas.saveState()
    canvas.setStrokeColor(colors.HexColor("#D3DCE3"))
    canvas.line(doc.leftMargin, 0.52 * inch, letter[0] - doc.rightMargin, 0.52 * inch)
    canvas.setFont("Helvetica", 7.5)
    canvas.setFillColor(colors.HexColor("#6B7785"))
    canvas.drawString(doc.leftMargin, 0.35 * inch, "Zechuan Li | Independent replication and extension")
    canvas.drawRightString(letter[0] - doc.rightMargin, 0.35 * inch, f"Page {doc.page}")
    canvas.restoreState()


story = []
story.extend(
    [
        Spacer(1, 0.65 * inch),
        Paragraph(TITLE, styles["ReportTitle"]),
        Paragraph(SUBTITLE, styles["ReportSubtitle"]),
        Paragraph(f"<b>{AUTHOR}</b>", styles["Heading2"]),
        p("Independent econometrics portfolio project", "Small"),
        p("UK firm panel, 1994-2002 | Final report generated from validated aggregate outputs", "Small"),
        Spacer(1, 0.45 * inch),
        p("Main conclusion", "ReportH2"),
        Paragraph(
            "The firm-level low-wage design does not show robust capital deepening. Industry-derived part-time and retail/hospitality comparisons are exploratory because firm clustering may understate uncertainty; the retail/hospitality result is also sample-sensitive.",
            styles["Callout"],
        ),
        Spacer(1, 1.15 * inch),
        p("Authorship and provenance", "ReportH2"),
        p("This report is an independently written redevelopment by Zechuan Li. The research question and source data originated in an earlier ECO1400 team project by Qikai Zong, Shuaiyu Li, and Zechuan Li. The historical submission is acknowledged and is not presented as solo work.", "Small"),
        PageBreak(),
    ]
)

story.append(p("Technical summary", "ReportH1"))
story.append(p(f"The firm-level low-wage DID coefficient is {fmt_est(primary_rows[0]['estimate'])} (p = {fmt_p(primary_rows[0]['p_value'])}) and does not show robust capital deepening. The industry-derived part-time coefficient is {fmt_est(primary_rows[1]['estimate'])}; the retail/hospitality coefficient is {fmt_est(industry_primary['estimate'])}. Both industry-derived comparisons are exploratory, and all {len(quantile)} panel-quantile intervals contain zero."))
story.append(Paragraph("<b>Interpretation:</b> the low-wage design supplies the primary inference. Part-time and retail/hospitality estimates are sector-relative associations because firm clustering may understate uncertainty at their broader exposure level.", styles["Callout"]))

story.append(p("Policy and research context", "ReportH1"))
story.append(p("The National Minimum Wage Act 1998 created the statutory framework, and the minimum wage took effect on 1 April 1999. The initial adult rate was £3.60 per hour and the development rate for ages 18-21 was £3.00 (UK Parliament 1998; Low Pay Commission 2019; ONS 2012). Draca, Machin, and Van Reenen (2011) use pre-policy wage exposure to examine profitability, while Harasztosi and Lindner (2019) show that firm responses can operate through prices, profits, employment, and capital substitution."))

story.append(p("Data, sample, and definitions", "ReportH1"))
story.append(p("The frozen source is an unbalanced panel with 13,745 firm-year observations and 2,053 firms, already restricted to firms observed on both sides of the policy. The outcome is an accounting proxy for log capital intensity. Low-wage exposure is firm based; part-time share and retail/hospitality status are industry-derived proxies."))
story.append(p("Confidential firm identifiers and the source microdata are excluded from all public outputs. The report contains only aggregate estimates, uncertainty measures, sample counts, and validation results.", "Small"))
story.append(PageBreak())

story.append(p("Replication audit: the corrected code changes measurement, not the central conclusion", "ReportH1"))
story.append(p("The historical part-time definition converted missing values into controls. Preserving missingness changes the capital-intensity coefficient from -0.001 to -0.011 and reduces the sample from 2,053 to 1,997 firms. Both estimates remain statistically indistinguishable from zero. The historical low-wage result is also near zero; the historical retail/hospitality result is negative and statistically significant."))
rep_table = [["Specification", "Estimate", "SE", "p-value", "N", "Firms"]]
for row in replication_rows:
    rep_table.append([str(row["specification"]), fmt_est(row["estimate"]), f"{row['std_error']:.3f}", fmt_p(row["p_value"]), f"{row['observations']:,}", f"{row['firms']:,}"])
story.append(pdf_table(rep_table, [2.45*inch, .68*inch, .62*inch, .66*inch, .72*inch, .62*inch]))
story.append(p("Note: historical estimates reproduce the earlier definitions; the corrected part-time estimate preserves missingness. Standard errors are clustered by firm.", "Small"))

story.append(p("Improved empirical design", "ReportH1"))
story.append(p("Mean models include firm and year fixed effects. Firm clustering aligns with the firm-level low-wage exposure. For industry-derived part-time and retail/hospitality exposures, firm-clustered uncertainty may be too optimistic and is reported only as exploratory evidence. Joint pre-trend tests remain diagnostics rather than proof of parallel trends (Roth 2022)."))
story.append(p("The exploratory panel-quantile extension uses penalized firm effects with lambda = 1, year effects, and 200 bootstrap replications. Because contemporaneous controls may be post-treatment, these models are retained for historical comparability rather than preferred causal inference."))

story.append(p("Primary DID results", "ReportH1"))
prim_table = [["Treatment", "Estimate", "SE", "95% CI", "p-value", "N", "Firms"]]
for row in primary_rows:
    prim_table.append([str(row["treatment"]), fmt_est(row["estimate"]), f"{row['std_error']:.3f}", fmt_ci(row["conf_low_95"], row["conf_high_95"]), fmt_p(row["p_value"]), f"{row['observations']:,}", f"{row['firms']:,}"])
story.append(pdf_table(prim_table, [1.65*inch, .57*inch, .52*inch, 1.15*inch, .58*inch, .72*inch, .62*inch]))
story.append(p("The low-wage and part-time point estimates are close to zero. The retail/hospitality estimate is -0.258 log points relative to other industries, but sector-specific confounding remains plausible.", "Small"))
story.append(PageBreak())

story.append(p("Event study: no joint pre-trend rejection, but limited power remains", "ReportH1"))
story.append(p(f"Joint tests for the 1994-1997 treatment interactions yield p-values of {fmt_p(num(pretrends[0]['p_value']))}, {fmt_p(num(pretrends[1]['p_value']))}, and {fmt_p(num(pretrends[2]['p_value']))} for low-wage, high-part-time, and retail/hospitality exposure. Low-wage post-policy estimates are insignificant. The retail/hospitality series is negative in 1999-2002 and significant in 1999-2001, but timing alone does not isolate the policy from industry shocks."))
story.append(scaled_image(FIGURES / "figure_06_event_study_prepolicy.png"))
story.append(p("Figure 1. Event-study coefficients with 95% pointwise confidence intervals. Reference year: 1998. Source: outputs/models/event_study_coefficients.csv.", "Small"))

story.append(
    KeepTogether(
        [
            p("Robustness: the industry estimate is directionally persistent but not stable", "ReportH1"),
            p("All low-wage and part-time sensitivity estimates are statistically insignificant at 5%. The retail/hospitality coefficient remains negative under actual-policy variations, including outcome winsorization and trimming, but is insignificant in the balanced panel and for retail alone. No coefficient has a BH-adjusted p-value below 0.05."),
            scaled_image(FIGURES / "figure_07_robustness_matrix.png"),
            p("Figure 2. Robustness coefficient matrix. Points are estimates and bars are 95% confidence intervals. Source: outputs/models/robustness_coefficients.csv.", "Small"),
        ]
    )
)
story.append(PageBreak())

story.append(p("Selected robustness estimates", "ReportH1"))
rob_table = [["Treatment", "Specification", "Estimate", "p-value", "BH p"]]
for row in robust_selected:
    rob_table.append([str(row["treatment"]), str(row["specification"]), fmt_est(row["estimate"]), fmt_p(row["p_value"]), fmt_p(row["p_value_bh"])])
story.append(pdf_table(rob_table, [1.35*inch, 2.85*inch, .72*inch, .7*inch, .7*inch], font_size=6.7))
story.append(p("BH p-values cover the complete 29-coefficient Phase 6 robustness matrix. They diagnose the completed specification search and are not a preregistered confirmatory family.", "Small"))

story.append(p("Quantile results: heterogeneity is not statistically established", "ReportH1"))
story.append(p(f"All {all_quantile_zero} pointwise 95% confidence intervals include zero. The minimum adjusted p-value is {min(row['min_bh_p_value'] for row in quantile_summary):.3f}. Upper-quantile part-time and industry patterns are descriptive rather than statistically reliable evidence of heterogeneous effects."))
q_table = [["Treatment", "Quantiles", "Minimum p", "Minimum BH p", "CIs incl. 0", "Firms"]]
for row in quantile_summary:
    q_table.append([str(row["treatment"]), str(row["quantiles"]), fmt_p(row["min_p_value"]), fmt_p(row["min_bh_p_value"]), f"{row['intervals_containing_zero']}/{row['quantiles']}", f"{row['firms']:,}"])
story.append(pdf_table(q_table, [1.75*inch, .65*inch, .8*inch, .9*inch, .82*inch, .7*inch]))
story.append(scaled_image(FIGURES / "figure_08_improved_panel_quantiles.png"))
story.append(p("Figure 3. Improved penalized panel-quantile estimates and 95% bootstrap confidence intervals. Source: outputs/models/improved_panel_quantile_coefficients.csv.", "Small"))
story.append(PageBreak())

story.append(p("Limitations and uncertainty", "ReportH1"))
limitations = [
    "Treatment is observational; the firm-level low-wage design provides the most credible inference in this project.",
    "Pre-trend tests may have low power, so non-rejection does not validate parallel trends.",
    "Capital intensity can change through capital, labour, or accounting measurement, which the current outcome does not decompose.",
    "Part-time share and retail/hospitality status are industry-derived exposures; firm-clustered uncertainty may therefore be too optimistic and is treated as exploratory.",
    "The source conditions on firms surviving across the policy period, so estimates do not represent all British firms.",
    "Accounting and industry proxy units cannot be fully revalidated from the cleaned extract.",
    "Quantile models use lambda = 1 and 200 bootstrap replications; contemporaneous controls may be post-treatment.",
    "BH adjustment covers the full 29-coefficient Phase 6 robustness matrix as a specification-search diagnostic, not a preregistered family.",
]
for idx, item in enumerate(limitations, start=1):
    story.append(p(f"{idx}. {item}"))

story.append(p("Conclusion and next steps", "ReportH1"))
story.append(Paragraph("<b>Conclusion.</b> Correcting the historical code does not overturn the project. The firm-level low-wage design provides no robust support for capital deepening. Industry-derived part-time and retail/hospitality comparisons remain exploratory; the negative retail/hospitality estimate is sample-sensitive.", styles["Callout"]))
story.append(p("The next empirical step is to link investment, employment, profitability, and price outcomes so that changes in capital intensity can be decomposed into numerator and denominator channels. Richer industry-by-time controls or an external comparison group would also reduce concern about contemporaneous sector shocks."))

story.append(p("Reproducibility", "ReportH1"))
story.append(p("Run Rscript run_all.R for the mean-model pipeline and python code/14_generate_final_report.py for Markdown, artifact JSON, and PDF. In an installed Data Analytics plugin environment, environment/build_html_report.ps1 rebuilds HTML from the same artifact. The public synthetic smoke test is run_public_demo.R. Private firm-level files remain outside the repository."))

story.append(p("References", "ReportH1"))
references = [
    "Draca, M., S. Machin, and J. Van Reenen. 2011. Minimum Wages and Firm Profitability. American Economic Journal: Applied Economics 3(1): 129-151. doi:10.1257/app.3.1.129.",
    "Harasztosi, P., and A. Lindner. 2019. Who Pays for the Minimum Wage? American Economic Review 109(8): 2693-2727. doi:10.1257/aer.20171445.",
    "Koenker, R. 2004. Quantile Regression for Longitudinal Data. Journal of Multivariate Analysis 91(1): 74-89. doi:10.1016/j.jmva.2004.05.006.",
    "Low Pay Commission. 2019. 20 Years of the National Minimum Wage. UK Government.",
    "Office for National Statistics. 2012. Low Pay, April 2012.",
    "Roth, J. 2022. Pretest with Caution: Event-Study Estimates after Testing for Parallel Trends. American Economic Review: Insights 4(3): 305-322. doi:10.1257/aeri.20210236.",
    "UK Parliament. 1998. National Minimum Wage Act 1998, c. 39.",
]
for ref in references:
    story.append(Paragraph(ref, styles["Ref"]))

PDF_DIR.mkdir(parents=True, exist_ok=True)
pdf_path = PDF_DIR / "minimum_wage_capital_labour_report.pdf"
doc = SimpleDocTemplate(
    str(pdf_path),
    pagesize=letter,
    rightMargin=0.62 * inch,
    leftMargin=0.62 * inch,
    topMargin=0.62 * inch,
    bottomMargin=0.72 * inch,
    title=f"{TITLE}: {SUBTITLE}",
    author=AUTHOR,
    subject="Independent replication and methodological extension",
)
doc.build(story, onFirstPage=footer, onLaterPages=footer)


generated_files = [
    OUT_TABLES / "final_primary_results.csv",
    OUT_TABLES / "final_replication_audit.csv",
    OUT_TABLES / "final_robustness_selected.csv",
    OUT_TABLES / "final_quantile_summary.csv",
    REPORT / "paper.md",
    REPORT / "artifact.json",
    pdf_path,
]
manifest_out = {
    "generated_at": GENERATED_AT,
    "generator": "code/14_generate_final_report.py",
    "author": AUTHOR,
    "inputs": {
        str(path.relative_to(ROOT)).replace("\\", "/"): sha256(path)
        for path in [
            OUT_TABLES / "baseline_key_results.csv",
            OUT_TABLES / "improved_did_key_results.csv",
            OUT_MODELS / "event_study_coefficients.csv",
            OUT_MODELS / "robustness_coefficients.csv",
            OUT_MODELS / "improved_panel_quantile_coefficients.csv",
            OUT_VALIDATION / "event_study_pretrend_tests.csv",
        ]
    },
    "outputs": {
        str(path.relative_to(ROOT)).replace("\\", "/"): sha256(path)
        for path in generated_files
    },
}
(REPORT / "report_build_manifest.json").write_text(json.dumps(manifest_out, indent=2) + "\n", encoding="utf-8")

print(f"Wrote {len(generated_files)} report artifacts.")
print(f"PDF: {pdf_path.relative_to(ROOT)}")
print(f"Artifact JSON: {(REPORT / 'artifact.json').relative_to(ROOT)}")

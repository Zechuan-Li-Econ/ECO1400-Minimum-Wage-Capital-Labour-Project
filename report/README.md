# Research Report

The final report distinguishes historical benchmarks, corrected replications, preferred specifications, robustness results, interpretation, and limitations.

## Files

- `paper.md`: complete English report source generated from aggregate outputs.
- `artifact.json`: canonical validated source for the portable report.
- `paper.html`: self-contained portable HTML report.
- `output/pdf/minimum_wage_capital_labour_report.pdf`: seven-page print report.
- `references.bib`: institutional and methodological references.
- `source_notes.md`: audience mapping, chart map, evidence boundaries, and QA notes.
- `report_build_manifest.json`: SHA-256 hashes of report inputs and generated outputs.

## Rebuild

From the project root:

```text
python -m pip install -r environment/requirements-report.txt
python code/14_generate_final_report.py
python tests/test_final_report.py
```

The Python generator creates the final tables, Markdown, canonical artifact, PDF, and build manifest. This is the ordinary public report-rebuild path.

`paper.html` is a committed, prebuilt portable snapshot of the same `artifact.json`. It can be opened offline by any user, but rebuilding its wrapper requires the optional Data Analytics plugin:

```powershell
$env:DATA_ANALYTICS_PLUGIN_ROOT = 'path/to/installed/data-analytics-plugin'
powershell -ExecutionPolicy Bypass -File environment/build_html_report.ps1
```

The HTML dependency does not affect the R analysis, aggregate results, Markdown, artifact JSON, or PDF. The current HTML passed artifact and structural verification; browser-interaction verification was unavailable because no compatible headless Chromium executable was installed.

## Public-data boundary

Only aggregate outputs are embedded in the reports. The report artifacts do not contain firm identifiers or the licensed firm-level source.

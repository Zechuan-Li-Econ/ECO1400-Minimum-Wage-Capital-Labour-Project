$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$pluginRoot = $env:DATA_ANALYTICS_PLUGIN_ROOT
if (-not $pluginRoot) {
    throw 'Set DATA_ANALYTICS_PLUGIN_ROOT to the installed Data Analytics plugin directory.'
}
$builder = Join-Path $pluginRoot 'skills/build-report/scripts/deliver_portable_artifact.mjs'
if (-not (Test-Path -LiteralPath $builder)) {
    throw "Portable report builder not found: $builder"
}
& node $builder --input (Join-Path $projectRoot 'report/artifact.json') --output (Join-Path $projectRoot 'report/paper.html')
if ($LASTEXITCODE -ne 0) { throw 'Portable HTML packaging failed.' }
& python (Join-Path $PSScriptRoot 'finalize_report_manifest.py')
if ($LASTEXITCODE -ne 0) { throw 'HTML manifest finalization failed.' }

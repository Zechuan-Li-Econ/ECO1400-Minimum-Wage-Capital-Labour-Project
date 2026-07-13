# Source Freeze Record

## Freeze status

- **Freeze date:** 2026-07-13
- **Source location:** parent `ECO1400_Minimum_Wage_Project` directory
- **Frozen core files:** 8
- **Integrity algorithm:** SHA-256
- **Primary analytical source:** cleaned FAME firm-year CSV (historical filename omitted from the public release)
- **Primary analytical-source SHA-256:** `bdb743e0f0a16caeb58d26eaceda5f30a96d0499e26d0a05b7d213642a1bbf72`

The parent-directory files are treated as read-only historical sources. They have not been copied into the improved project's public-facing data directories and must not be overwritten by the new pipeline.

For local execution, a byte-identical copy is stored outside the repository in the sibling private-data directory, or supplied through `ECO1400_PRIVATE_DATA_FILE`. The private copy must match the frozen source hash before the pipeline proceeds.

The complete machine-readable manifest is stored in [`source_manifest.csv`](source_manifest.csv).

## Versioning rule

Before any replication run, the source hash must be compared with the frozen manifest.

- If the hash matches, the source is the frozen baseline.
- If the hash differs, the file must be registered as a new source version.
- A changed source must never silently replace the benchmark used for an earlier result.
- Generated outputs must record the source hash that produced them.

## Materials excluded from the core freeze

The zero-byte `.Rhistory` file in the parent directory is excluded because it contains no analytical content and is an environment artifact rather than a project source.

## Source limitations

1. The available CSV is already cleaned; the raw licensed FAME extract is not present. The improved project can audit and rebuild the analytical variables from this cleaned source, but it cannot verify every upstream raw-data transformation without the original extract.
2. Original Stata and R code is available only as rendered PDF, not as executable `.do` or `.R` files.
3. The original paper and regression PDF are treated as result benchmarks, not as proof that every displayed model exactly matches the rendered code.
4. FAME redistribution rights have not been verified. The CSV remains outside the improved public repository.

## Reproduction boundary

The next analytical stages will independently rewrite executable code. Original PDF code may be consulted to understand the historical specification, but new scripts must use relative paths, explicit missing-value rules, and programmatically generated outputs.

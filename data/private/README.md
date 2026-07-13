# Private Data

Do not place licensed source data in this public repository directory.

Everything in this directory is ignored by Git except this README. Do not commit FAME extracts, firm identifiers, or other restricted records without explicit redistribution permission.

## Required local filename

By default, the reproducible pipeline expects this sibling path outside the repository:

```text
../ECO1400_Minimum_Wage_Project_Private_Data/source/FAME_cleaned_frozen.csv
```

The filename is intentionally ASCII-only so that R can resolve it consistently across operating systems and locale settings. The required SHA-256 is:

```text
bdb743e0f0a16caeb58d26eaceda5f30a96d0499e26d0a05b7d213642a1bbf72
```

Alternatively, set `ECO1400_PRIVATE_DATA_FILE` to an absolute local path. The file must be a byte-identical copy of the frozen historical CSV. `run_all.R` verifies both its hash and size before reading any rows.

# Publication Checklist

The analysis package is technically prepared, but publication is blocked until every unchecked item below is resolved by the repository owner.

- [x] Real FAME source and firm-level derived files are physically outside the repository.
- [x] Known firm registration numbers are removed from public documentation.
- [x] A release candidate is built from an explicit allowlist and tested for disclosure risks.
- [x] Original team provenance and sole authorship of the independent redevelopment are stated separately.
- [x] Repository owner confirmed that public distribution of aggregate outputs derived from FAME is permitted under the applicable institutional licence (2026-07-13).
- [x] Code licensed under MIT and independently authored report/documentation content licensed under CC BY 4.0.
- [x] Final GitHub URL and stable release date added to `CITATION.cff`.
- [x] Final release candidate reviewed before upload; file-level scope, rendered PDF, licences, paths, credentials, source identifiers, and restricted formats checked (2026-07-13).

Build with `python environment/build_public_release.py`. Upload only `dist/ECO1400_Minimum_Wage_Independent`, never the working directory or sibling private-data directory.

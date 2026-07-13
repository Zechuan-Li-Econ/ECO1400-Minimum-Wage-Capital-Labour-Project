# Generate machine-readable profiling, interpreted quality checks, and a Markdown summary.

profile_dataset <- function(data) {
  rows <- lapply(names(data), function(variable) {
    values <- data[[variable]]
    observed <- values[!is.na(values)]
    numeric_values <- is.numeric(values) || is.integer(values)
    data.frame(
      variable = variable,
      stored_class = class(values)[[1L]],
      missing_count = sum(is.na(values)),
      missing_rate = mean(is.na(values)),
      distinct_nonmissing = length(unique(observed)),
      minimum = if (numeric_values && length(observed)) min(observed) else NA_real_,
      p01 = if (numeric_values && length(observed)) unname(quantile(observed, 0.01)) else NA_real_,
      median = if (numeric_values && length(observed)) median(observed) else NA_real_,
      p99 = if (numeric_values && length(observed)) unname(quantile(observed, 0.99)) else NA_real_,
      maximum = if (numeric_values && length(observed)) max(observed) else NA_real_,
      stringsAsFactors = FALSE
    )
  })
  result <- do.call(rbind, rows)
  rownames(result) <- NULL
  result
}

make_quality_check <- function(test_id, description, status, severity, affected_rows, details) {
  data.frame(
    test_id = test_id,
    description = description,
    status = status,
    severity = severity,
    affected_rows = as.integer(affected_rows),
    details = details,
    stringsAsFactors = FALSE
  )
}

generate_validation_outputs <- function(data, config, cleaning_result) {
  profile <- profile_dataset(data)
  write_csv_reproducible(
    profile,
    file.path(config$paths$validation_dir, "data_profile.csv")
  )

  key_duplicates <- duplicated(data[c("regno", "year")])
  exact_duplicates <- duplicated(data[config$expected_columns])
  caplab_expected <- data$cap / data$emp
  ln_caplab_expected <- log(data$caplab_ratio)
  missing_pt_rows <- is.na(data$pt_i)
  corrected_treat2_consistent <- all(
    is.na(data$treat_2[missing_pt_rows])
  ) && all(
    data$treat_2[!missing_pt_rows] == as.integer(
      data$pt_i[!missing_pt_rows] > config$part_time_threshold
    )
  )
  corrected_did2_expected <- ifelse(
    is.na(data$treat_2),
    NA_integer_,
    as.integer(data$treat_2 * data$post2000)
  )

  checks <- rbind(
    make_quality_check(
      "DQ-T001", "Frozen source row count", ifelse(nrow(data) == config$expected_rows, "PASS", "FAIL"),
      "critical", abs(nrow(data) - config$expected_rows), paste("Observed", nrow(data), "rows.")
    ),
    make_quality_check(
      "DQ-T002", "Exact duplicate rows", ifelse(sum(exact_duplicates) == 0L, "PASS", "FAIL"),
      "critical", sum(exact_duplicates), "Exact duplicates evaluated on the 33 frozen source columns."
    ),
    make_quality_check(
      "DQ-T003", "Unique firm-year key", ifelse(sum(key_duplicates) == 0L, "PASS", "FAIL"),
      "critical", sum(key_duplicates), "Candidate key is regno + year."
    ),
    make_quality_check(
      "DQ-T004", "Positive employment", ifelse(sum(is.na(data$emp) | data$emp <= 0) == 0L, "PASS", "FAIL"),
      "critical", sum(is.na(data$emp) | data$emp <= 0), "Employment must be observed and positive."
    ),
    make_quality_check(
      "DQ-T005", "Positive capital", ifelse(sum(is.na(data$cap) | data$cap <= 0) == 0L, "PASS", "FAIL"),
      "critical", sum(is.na(data$cap) | data$cap <= 0), "Capital must be observed and positive."
    ),
    make_quality_check(
      "DQ-T006", "Capital-labour formula", ifelse(all(numeric_equal(data$caplab_ratio, caplab_expected, config$numeric_tolerance)), "PASS", "FAIL"),
      "critical", sum(!numeric_equal(data$caplab_ratio, caplab_expected, config$numeric_tolerance)),
      "Checked caplab_ratio = cap / emp."
    ),
    make_quality_check(
      "DQ-T007", "Log capital-labour formula", ifelse(all(numeric_equal(data$ln_caplab, ln_caplab_expected, config$numeric_tolerance)), "PASS", "FAIL"),
      "critical", sum(!numeric_equal(data$ln_caplab, ln_caplab_expected, config$numeric_tolerance)),
      "Checked ln_caplab = ln(caplab_ratio)."
    ),
    make_quality_check(
      "DQ-T008", "Corrected treatment-2 missingness", ifelse(corrected_treat2_consistent, "PASS", "FAIL"),
      "critical", sum(missing_pt_rows),
      "Missing pt_i values remain missing in corrected treat_2; observed pt_i values use the 30% threshold."
    ),
    make_quality_check(
      "DQ-T009", "Corrected DID-2 formula", ifelse(all(numeric_equal(data$did2, corrected_did2_expected, 0)), "PASS", "FAIL"),
      "critical", sum(!numeric_equal(data$did2, corrected_did2_expected, 0)),
      "Checked did2 = treat_2 * post2000 wherever treatment is observed."
    ),
    make_quality_check(
      "DQ-T010", "Historical treatment-2 misclassification", "WARN", "high",
      sum(missing_pt_rows & data$treat_2_historical == 1, na.rm = TRUE),
      "Historical values are retained in treat_2_historical for exact replication only."
    ),
    make_quality_check(
      "DQ-T011", "Material average-wage reconciliation differences",
      ifelse(sum(data$avwage_material_mismatch) == 0L, "PASS", "WARN"), "medium",
      sum(data$avwage_material_mismatch),
      "Compared stored avwage with reconstructed renu / emp using a 1e-6 relative tolerance."
    ),
    make_quality_check(
      "DQ-T012", "Pre/post survivorship conditioning", "WARN", "medium",
      sum(data$pre == 1 & data$post == 1),
      "Every retained row belongs to a firm observed before and after 2000; excluded firms are unavailable."
    ),
    make_quality_check(
      "DQ-T013", "Extreme capital-labour observations", "WARN", "medium",
      sum(data$caplab_ratio > unname(quantile(data$caplab_ratio, 0.99))),
      paste("Maximum caplab_ratio is", format(max(data$caplab_ratio), scientific = FALSE),
            "and the 99th percentile is", round(unname(quantile(data$caplab_ratio, 0.99)), 4), ".")
    )
  )
  rownames(checks) <- NULL
  write_csv_reproducible(
    checks,
    file.path(config$paths$validation_dir, "data_quality_checks.csv")
  )

  failed_critical <- checks$status == "FAIL" & checks$severity == "critical"
  assert_pipeline(!any(failed_critical), paste(
    "Critical data-quality checks failed:",
    paste(checks$test_id[failed_critical], collapse = ", ")
  ))

  summary_path <- file.path(config$paths$validation_dir, "data_quality_summary.md")
  lines <- c(
    "# Generated Data Quality Summary",
    "",
    "## Dataset",
    "",
    paste0("- Rows: ", format(nrow(data), big.mark = ",")),
    paste0("- Columns after auditable derived fields: ", ncol(data)),
    paste0("- Firms: ", format(length(unique(data$regno)), big.mark = ",")),
    paste0("- Years: ", min(data$year), "-", max(data$year)),
    "",
    "## Check status",
    "",
    paste0("- PASS: ", sum(checks$status == "PASS")),
    paste0("- WARN: ", sum(checks$status == "WARN")),
    paste0("- FAIL: ", sum(checks$status == "FAIL")),
    "",
    "## Corrected treatment-2 impact on data availability",
    "",
    paste0("- Firms without 1999 part-time exposure: ", sum(is.na(first_firm_value(data$pt_i, data$regno)))),
    paste0("- Rows with corrected treat_2 missing: ", sum(is.na(data$treat_2))),
    paste0("- Corrected treatment-2 complete-case rows: ", sum(!is.na(data$treat_2))),
    "",
    "## Generated audit files",
    "",
    "- `source_verification.csv`",
    "- `sample_flow.csv`",
    "- `year_counts.csv`",
    "- `treatment_counts.csv`",
    "- `avwage_reconciliation_summary.csv` (firm-level details remain outside version control)",
    "- `data_profile.csv`",
    "- `data_quality_checks.csv`",
    "- `test_results.csv`"
  )
  writeLines(lines, summary_path, useBytes = TRUE)

  list(profile = profile, checks = checks, summary_path = summary_path)
}

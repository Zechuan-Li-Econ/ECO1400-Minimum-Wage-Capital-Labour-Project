# Automated integrity tests for the corrected analytical dataset.

make_test_result <- function(test_id, description, passed, details = "") {
  data.frame(
    test_id = test_id,
    description = description,
    status = ifelse(isTRUE(passed), "PASS", "FAIL"),
    details = details,
    stringsAsFactors = FALSE
  )
}

firm_stable <- function(values, firms) {
  all(vapply(split(values, firms), function(x) {
    length(unique(x[!is.na(x)])) <= 1L
  }, logical(1L)))
}

run_integrity_tests <- function(data, config) {
  expected_treat2 <- ifelse(
    is.na(data$pt_i),
    NA_integer_,
    as.integer(data$pt_i > config$part_time_threshold)
  )
  expected_did2 <- ifelse(
    is.na(expected_treat2),
    NA_integer_,
    as.integer(expected_treat2 * data$post2000)
  )

  results <- rbind(
    make_test_result("TEST-001", "Expected row count", nrow(data) == 13745L, paste("Observed", nrow(data))),
    make_test_result("TEST-002", "Expected firm count", length(unique(data$regno)) == 2053L),
    make_test_result("TEST-003", "Unique source row id", !anyDuplicated(data$source_row_id)),
    make_test_result("TEST-004", "Unique firm-year key", !anyDuplicated(data[c("regno", "year")])),
    make_test_result("TEST-005", "Identifier labels preserved", identical(data$regno, data$id)),
    make_test_result("TEST-006", "Positive employment", all(!is.na(data$emp) & data$emp > 0)),
    make_test_result("TEST-007", "Positive capital", all(!is.na(data$cap) & data$cap > 0)),
    make_test_result(
      "TEST-008", "Capital-labour formula",
      all(numeric_equal(data$caplab_ratio, data$cap / data$emp, config$numeric_tolerance))
    ),
    make_test_result(
      "TEST-009", "Log capital-labour formula",
      all(numeric_equal(data$ln_caplab, log(data$caplab_ratio), config$numeric_tolerance))
    ),
    make_test_result(
      "TEST-010", "Corrected treat_2 values",
      all(numeric_equal(data$treat_2, expected_treat2, 0))
    ),
    make_test_result(
      "TEST-011", "Corrected did2 values",
      all(numeric_equal(data$did2, expected_did2, 0))
    ),
    make_test_result("TEST-012", "Expected corrected treat_2 missing rows", sum(is.na(data$treat_2)) == 246L),
    make_test_result(
      "TEST-013", "Expected firms without 1999 exposure",
      sum(is.na(first_firm_value(data$pt_i, data$regno))) == 56L
    ),
    make_test_result(
      "TEST-014", "Historical bug retained only for replication",
      sum(is.na(data$pt_i) & data$treat_2_historical == 1, na.rm = TRUE) == 246L
    ),
    make_test_result("TEST-015", "Treatment 1 stable within firms", firm_stable(data$treat_1, data$regno)),
    make_test_result("TEST-016", "Corrected treatment 2 stable within firms", firm_stable(data$treat_2, data$regno)),
    make_test_result("TEST-017", "Treatment 3 stable within firms", firm_stable(data$treat_3, data$regno)),
    make_test_result("TEST-018", "Policy period labels", all(data$policy_period %in% c("pre", "transition", "post"))),
    make_test_result("TEST-019", "Expected material wage exceptions", sum(data$avwage_material_mismatch) == 2L),
    make_test_result(
      "TEST-020", "Sorted firm-year output",
      identical(order(data$regno, data$year, data$source_row_id), seq_len(nrow(data)))
    )
  )
  rownames(results) <- NULL

  write_csv_reproducible(
    results,
    file.path(config$paths$validation_dir, "test_results.csv")
  )

  failures <- results$status == "FAIL"
  assert_pipeline(!any(failures), paste(
    "Automated integrity tests failed:",
    paste(results$test_id[failures], collapse = ", ")
  ))
  results
}

# Automated acceptance tests for the historical baseline replication.

run_replication_tests <- function(replication_result, config) {
  comparison <- replication_result$comparison
  metadata <- replication_result$metadata
  coefficients <- replication_result$coefficients
  tests <- data.frame(
    test = c(
      "all printed benchmark coefficients and standard errors reproduced",
      "historical low-wage sample count reproduced",
      "historical full-sample count reproduced",
      "all fixed-effects models use firm clustering",
      "corrected treatment-2 model is separately labeled",
      "every coefficient records the frozen source hash"
    ),
    status = c(
      ifelse(all(comparison$status == "PASS"), "PASS", "FAIL"),
      ifelse(metadata$observations[metadata$model_id == "table3_capital_did1_c3"] == 13499L &&
               metadata$firms[metadata$model_id == "table3_capital_did1_c3"] == 1997L, "PASS", "FAIL"),
      ifelse(metadata$observations[metadata$model_id == "table5_capital_did3_c3"] == 13745L &&
               metadata$firms[metadata$model_id == "table5_capital_did3_c3"] == 2053L, "PASS", "FAIL"),
      ifelse(all(metadata$cluster[metadata$firm_fixed_effects] == "regno"), "PASS", "FAIL"),
      ifelse(metadata$treatment_version[metadata$model_id == "corrected_capital_did2_c3"] ==
               "corrected_missing_preserved", "PASS", "FAIL"),
      ifelse(all(coefficients$source_sha256 == config$expected_source_sha256), "PASS", "FAIL")
    ),
    stringsAsFactors = FALSE
  )
  path <- file.path(config$paths$validation_dir, "replication_test_results.csv")
  write_csv_reproducible(tests, path)
  failures <- tests$test[tests$status != "PASS"]
  assert_pipeline(length(failures) == 0L, paste("Replication tests failed:", paste(failures, collapse = "; ")))
  tests
}

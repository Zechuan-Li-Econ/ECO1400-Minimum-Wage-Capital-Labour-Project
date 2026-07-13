# Acceptance tests for the slow improved panel-quantile module.

run_improved_quantile_tests <- function(result, config) {
  coefficients <- result$coefficients
  metadata <- result$metadata
  counts <- table(coefficients$model_id)
  tests <- data.frame(
    test = c(
      "three improved models each export nine quantiles",
      "all models include explicit year fixed effects",
      "all models exclude the 1999 transition year",
      "all estimates and uncertainty fields are complete",
      "confidence intervals and adjusted p-values are valid",
      "model formulas contain factor year",
      "all rows record rqpd 0.6 and the frozen source hash"
    ),
    status = c(
      ifelse(length(counts) == 3L && all(counts == 9L), "PASS", "FAIL"),
      ifelse(all(coefficients$year_fixed_effects) && all(metadata$year_fixed_effects), "PASS", "FAIL"),
      ifelse(all(coefficients$transition_year_excluded) && all(metadata$sample_filter == "1999 transition year excluded"), "PASS", "FAIL"),
      ifelse(all(complete.cases(coefficients[c("estimate", "std_error", "p_value")])), "PASS", "FAIL"),
      ifelse(all(coefficients$conf_low_95 <= coefficients$estimate & coefficients$estimate <= coefficients$conf_high_95) &&
               all(coefficients$p_value_bh >= 0 & coefficients$p_value_bh <= 1), "PASS", "FAIL"),
      ifelse(all(grepl("factor\\(year\\)", metadata$formula)), "PASS", "FAIL"),
      ifelse(all(coefficients$rqpd_version == "0.6") &&
               all(coefficients$source_sha256 == config$expected_source_sha256), "PASS", "FAIL")
    ),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(tests, file.path(config$paths$validation_dir, "improved_quantile_test_results.csv"))
  failures <- tests$test[tests$status != "PASS"]
  assert_pipeline(length(failures) == 0L, paste("Improved quantile tests failed:", paste(failures, collapse = "; ")))
  tests
}

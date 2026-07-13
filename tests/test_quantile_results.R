# Acceptance tests for the separately invoked legacy panel-quantile module.

run_quantile_tests <- function(quantile_result, config) {
  results <- quantile_result$results
  model_counts <- table(results$model_id)
  interval_contains_zero <- results$conf_low_95 <= 0 & results$conf_high_95 >= 0
  tests <- data.frame(
    test = c(
      "three models each export nine quantiles",
      "quantile coefficient table has no missing estimates",
      "confidence interval endpoints are ordered",
      "model p-values are valid probabilities",
      "historical model samples match expected counts",
      "all legacy 95 percent intervals contain zero",
      "every quantile row records the frozen source hash"
    ),
    status = c(
      ifelse(length(model_counts) == 3L && all(model_counts == 9L), "PASS", "FAIL"),
      ifelse(all(complete.cases(results[c("estimate", "std_error", "p_value")])), "PASS", "FAIL"),
      ifelse(all(results$conf_low_95 <= results$estimate & results$estimate <= results$conf_high_95), "PASS", "FAIL"),
      ifelse(all(results$p_value >= 0 & results$p_value <= 1), "PASS", "FAIL"),
      ifelse(all(results$observations[results$model_id == "panel_quantile_did1"] == 13499L) &&
               all(results$observations[results$model_id != "panel_quantile_did1"] == 13745L), "PASS", "FAIL"),
      ifelse(all(interval_contains_zero), "PASS", "FAIL"),
      ifelse(all(results$source_sha256 == config$expected_source_sha256), "PASS", "FAIL")
    ),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(
    tests,
    file.path(config$paths$validation_dir, "quantile_replication_test_results.csv")
  )
  failures <- tests$test[tests$status != "PASS"]
  assert_pipeline(length(failures) == 0L, paste("Quantile tests failed:", paste(failures, collapse = "; ")))
  tests
}

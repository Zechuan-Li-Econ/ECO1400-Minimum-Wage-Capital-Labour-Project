# Acceptance tests for strictly pre-policy treatment and event-study outputs.

run_improved_did_tests <- function(exposure_result, improved_result, config) {
  exposure <- exposure_result$exposure
  did_metadata <- improved_result$did_metadata
  events <- improved_result$event_coefficients
  pretrends <- improved_result$pretrend_tests
  stable_variables <- c("treat_lowwage_pre", "treat_parttime_pre", "treat_industry_pre")
  stable <- all(vapply(stable_variables, function(variable) {
    all(vapply(split(exposure_result$data[[variable]], exposure_result$data$regno),
               function(x) length(unique(x[!is.na(x)])) <= 1L, logical(1L)))
  }, logical(1L)))
  counts <- exposure_result$counts
  tests <- data.frame(
    test = c(
      "pre-policy window eligibility count matches benchmark",
      "pre-policy treated-firm counts match benchmark",
      "treatments are stable within firms",
      "aggregate DID excludes the 1999 transition year",
      "six aggregate DID specifications are exported",
      "three event studies export eight estimates plus the reference year",
      "event-study reference year is 1998 and normalized to zero",
      "pre-trend tests are finite valid probabilities",
      "all improved model outputs record the frozen source hash"
    ),
    status = c(
      ifelse(sum(exposure$prepolicy_window_eligible) == 1499L, "PASS", "FAIL"),
      ifelse(counts$treated_firms[counts$treatment == "treat_lowwage_pre"] == 187L &&
               counts$treated_firms[counts$treatment == "treat_parttime_pre"] == 180L, "PASS", "FAIL"),
      ifelse(stable, "PASS", "FAIL"),
      ifelse(all(did_metadata$sample_filter == "1999 transition year excluded"), "PASS", "FAIL"),
      ifelse(nrow(did_metadata) == 6L, "PASS", "FAIL"),
      ifelse(all(table(events$model_id) == 9L), "PASS", "FAIL"),
      ifelse(all(events$estimate[events$reference_year] == 0) && all(events$year[events$reference_year] == 1998L), "PASS", "FAIL"),
      ifelse(all(is.finite(pretrends$f_statistic)) && all(pretrends$p_value >= 0 & pretrends$p_value <= 1), "PASS", "FAIL"),
      ifelse(all(improved_result$did_coefficients$source_sha256 == config$expected_source_sha256) &&
               all(events$source_sha256 == config$expected_source_sha256), "PASS", "FAIL")
    ),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(tests, file.path(config$paths$validation_dir, "improved_did_test_results.csv"))
  failures <- tests$test[tests$status != "PASS"]
  assert_pipeline(length(failures) == 0L, paste("Improved DID tests failed:", paste(failures, collapse = "; ")))
  tests
}

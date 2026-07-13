# Acceptance tests for the Phase 6 fast robustness matrix.

run_robustness_tests <- function(robustness_result, improved_result, config) {
  coefficients <- robustness_result$coefficients
  metadata <- robustness_result$metadata
  improved_primary <- improved_result$did_coefficients[
    improved_result$did_coefficients$model_id %in% c(
      "improved_did_lowwage_primary", "improved_did_parttime_primary", "improved_did_industry_primary"
    ) & grepl("^did_", improved_result$did_coefficients$term),
    c("model_id", "estimate")
  ]
  expected_primary <- setNames(
    improved_primary$estimate,
    c("Low-wage firms", "High part-time exposure", "Retail or hospitality")
  )
  observed_primary <- setNames(
    coefficients$estimate[coefficients$specification_id == "primary"],
    coefficients$treatment_family[coefficients$specification_id == "primary"]
  )
  tests <- data.frame(
    test = c(
      "robustness matrix exports 29 named specifications",
      "primary estimates exactly match Phase 5 models",
      "all confidence intervals and p-values are valid",
      "all three placebo models end in 1998",
      "balanced-panel models use fewer firms than primary models",
      "BH-adjusted p-values are valid",
      "all model metadata records the source hash"
    ),
    status = c(
      ifelse(nrow(coefficients) == 29L && !anyDuplicated(coefficients$model_id), "PASS", "FAIL"),
      ifelse(all(abs(observed_primary[names(expected_primary)] - expected_primary) < 1e-12), "PASS", "FAIL"),
      ifelse(all(coefficients$conf_low_95 <= coefficients$estimate & coefficients$estimate <= coefficients$conf_high_95) &&
               all(coefficients$p_value >= 0 & coefficients$p_value <= 1), "PASS", "FAIL"),
      ifelse(all(metadata$analysis_year_end[metadata$specification_id == "placebo_1997"] == 1998L), "PASS", "FAIL"),
      ifelse(all(metadata$firms[metadata$specification_id == "balanced_panel"] <
                   metadata$firms[metadata$specification_id == "primary"]), "PASS", "FAIL"),
      ifelse(all(coefficients$p_value_bh >= 0 & coefficients$p_value_bh <= 1), "PASS", "FAIL"),
      ifelse(all(metadata$source_sha256 == config$expected_source_sha256), "PASS", "FAIL")
    ),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(tests, file.path(config$paths$validation_dir, "robustness_test_results.csv"))
  failures <- tests$test[tests$status != "PASS"]
  assert_pipeline(length(failures) == 0L, paste("Robustness tests failed:", paste(failures, collapse = "; ")))
  tests
}

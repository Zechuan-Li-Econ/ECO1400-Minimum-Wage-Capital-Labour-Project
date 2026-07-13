# Estimate improved rqpd models with pre-policy treatments, transition exclusion, and year effects.

run_improved_panel_quantiles <- function(data, config, bootstrap_replications = 200L,
                                         base_seed = 2400L) {
  assert_pipeline(requireNamespace("rqpd", quietly = TRUE),
                  "Package rqpd is required. Run environment/install_quantile_dependencies.R first.")
  assert_pipeline(identical(as.character(packageVersion("rqpd")), "0.6"),
                  "Improved panel quantiles require rqpd version 0.6.")
  specifications <- list(
    list(term = "did_lowwage_pre", label = "Low-wage firms", id = "lowwage"),
    list(term = "did_parttime_pre", label = "High part-time exposure", id = "parttime"),
    list(term = "did_industry_pre", label = "Retail or hospitality", id = "industry")
  )
  taus <- seq(0.1, 0.9, 0.1)
  model_data_source <- data[data$year != config$transition_year, , drop = FALSE]
  results <- list()
  metadata <- list()
  summary_rqpd <- getFromNamespace("summary.rqpd", "rqpd")
  penalty_lambda <- 1

  for (index in seq_along(specifications)) {
    specification <- specifications[[index]]
    variables <- c("ln_caplab", specification$term, "unionmem", "female", "ptwk", "year", "id")
    model_data <- model_data_source[complete.cases(model_data_source[variables]), variables, drop = FALSE]
    formula <- as.formula(paste(
      "ln_caplab ~", specification$term,
      "+ unionmem + female + ptwk + factor(year) | id"
    ))
    set.seed(base_seed + index - 1L)
    start_time <- proc.time()[[3L]]
    model <- rqpd::rqpd(
      formula = formula,
      panel = rqpd::panel(taus = taus, tauw = rep(1 / length(taus), length(taus)),
                          lambda = penalty_lambda, method = "pfe"),
      data = model_data
    )
    summary_model <- summary_rqpd(model, R = bootstrap_replications)
    elapsed_seconds <- proc.time()[[3L]] - start_time
    coefficient_table <- summary_model$coefficients
    target_rows <- grep(paste0("^", specification$term, "\\["), rownames(coefficient_table))
    assert_pipeline(length(target_rows) == length(taus), paste("Missing improved quantile coefficients for", specification$term))
    target <- coefficient_table[target_rows, , drop = FALSE]
    result <- data.frame(
      model_id = paste0("improved_panel_quantile_", specification$id),
      treatment = specification$label,
      term = specification$term,
      quantile = taus,
      estimate = target[, "Value"],
      std_error = target[, "Std. Error"],
      statistic = target[, "t value"],
      p_value = target[, "Pr(>|t|)"],
      conf_low_95 = target[, "Value"] - 1.96 * target[, "Std. Error"],
      conf_high_95 = target[, "Value"] + 1.96 * target[, "Std. Error"],
      observations = nrow(model_data),
      firms = length(unique(model_data$id)),
      bootstrap_replications = bootstrap_replications,
      penalty_lambda = penalty_lambda,
      seed = base_seed + index - 1L,
      year_fixed_effects = TRUE,
      transition_year_excluded = TRUE,
      rqpd_version = as.character(packageVersion("rqpd")),
      source_sha256 = config$expected_source_sha256,
      stringsAsFactors = FALSE
    )
    results[[index]] <- result
    metadata[[index]] <- data.frame(
      model_id = unique(result$model_id),
      treatment = specification$label,
      formula = paste(deparse(formula), collapse = ""),
      estimator = "rqpd penalized fixed effects (pfe)",
      exposure = "strictly pre-policy 1996-1998 mean; minimum 2 observations where applicable",
      sample_filter = "1999 transition year excluded",
      year_fixed_effects = TRUE,
      bootstrap_method = "rqpd default weighted xy bootstrap",
      bootstrap_replications = bootstrap_replications,
      penalty_lambda = penalty_lambda,
      inference_scope = "exploratory; contemporaneous controls may be post-treatment",
      seed = base_seed + index - 1L,
      elapsed_seconds = elapsed_seconds,
      source_sha256 = config$expected_source_sha256,
      stringsAsFactors = FALSE
    )
  }
  coefficients <- do.call(rbind, results)
  model_metadata <- do.call(rbind, metadata)
  coefficients$p_value_bh <- p.adjust(coefficients$p_value, method = "BH")
  coefficients$interval_contains_zero <- coefficients$conf_low_95 <= 0 & coefficients$conf_high_95 >= 0
  coefficient_path <- file.path(config$paths$model_dir, "improved_panel_quantile_coefficients.csv")
  metadata_path <- file.path(config$paths$model_dir, "improved_panel_quantile_model_metadata.csv")
  write_csv_reproducible(coefficients, coefficient_path)
  write_csv_reproducible(model_metadata, metadata_path)
  list(coefficients = coefficients, metadata = model_metadata,
       coefficient_path = coefficient_path, metadata_path = metadata_path)
}

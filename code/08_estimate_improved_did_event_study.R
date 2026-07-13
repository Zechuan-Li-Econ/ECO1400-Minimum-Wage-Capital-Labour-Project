# Estimate preferred aggregate DID and event-study specifications.

joint_wald_test <- function(model, terms) {
  indices <- match(terms, model$coefficient_terms)
  assert_pipeline(!anyNA(indices), paste(
    "Wald-test terms were not found in the model:",
    paste(terms[is.na(indices)], collapse = ", "),
    "Available terms:", paste(model$coefficient_terms, collapse = ", ")
  ))
  estimates <- model$coefficients$estimate[match(terms, model$coefficients$term)]
  covariance <- model$covariance[indices, indices, drop = FALSE]
  q <- length(terms)
  statistic <- drop(t(estimates) %*% solve(covariance, estimates)) / q
  denominator_df <- model$metadata$firms - 1L
  data.frame(
    terms_tested = paste(terms, collapse = ";"),
    restrictions = q,
    f_statistic = statistic,
    numerator_df = q,
    denominator_df = denominator_df,
    p_value = pf(statistic, q, denominator_df, lower.tail = FALSE),
    stringsAsFactors = FALSE
  )
}

estimate_improved_did_event_study <- function(data, config) {
  specifications <- list(
    list(label = "Low-wage firms", treatment = "treat_lowwage_pre", did = "did_lowwage_pre", id = "lowwage"),
    list(label = "High part-time exposure", treatment = "treat_parttime_pre", did = "did_parttime_pre", id = "parttime"),
    list(label = "Retail or hospitality", treatment = "treat_industry_pre", did = "did_industry_pre", id = "industry")
  )
  did_data <- data[data$year != config$transition_year, , drop = FALSE]
  did_models <- list()
  event_models <- list()
  event_results <- list()
  pretrend_results <- list()

  for (index in seq_along(specifications)) {
    specification <- specifications[[index]]
    for (variant in c("primary", "adjusted")) {
      regressors <- specification$did
      if (variant == "adjusted") regressors <- c(regressors, "unionmem", "female")
      model <- fit_fe_cluster(
        did_data, "ln_caplab", regressors, TRUE,
        paste0("improved_did_", specification$id, "_", variant),
        "Improved DID", variant, "strict_prepolicy_1996_1998"
      )
      model$metadata$sample_filter <- "1999 transition year excluded"
      model$metadata$exposure_window <- "1996-1998 mean; at least 2 observations"
      model$metadata$controls <- if (variant == "primary") "none" else "unionmem;female"
      model$metadata$potentially_post_treatment_controls <- variant == "adjusted"
      model$metadata$source_sha256 <- config$expected_source_sha256
      model$coefficients$source_sha256 <- config$expected_source_sha256
      did_models[[length(did_models) + 1L]] <- model
    }

    event_data <- data
    event_years <- setdiff(config$expected_years, 1998L)
    event_terms <- paste0("event_", event_years)
    for (year_index in seq_along(event_years)) {
      year <- event_years[[year_index]]
      event_data[[event_terms[[year_index]]]] <- ifelse(
        is.na(event_data[[specification$treatment]]), NA_real_,
        as.numeric(event_data[[specification$treatment]] == 1 & event_data$year == year)
      )
    }
    event_model <- fit_fe_cluster(
      event_data, "ln_caplab", event_terms, TRUE,
      paste0("event_study_", specification$id), "Improved event study", "primary",
      "strict_prepolicy_1996_1998"
    )
    event_model$metadata$sample_filter <- "all years; 1999 retained as transition coefficient"
    event_model$metadata$exposure_window <- "1996-1998 mean; at least 2 observations"
    event_model$metadata$controls <- "none"
    event_model$metadata$event_reference_year <- 1998L
    event_model$metadata$source_sha256 <- config$expected_source_sha256
    event_model$coefficients$source_sha256 <- config$expected_source_sha256
    event_models[[index]] <- event_model

    coefficients <- event_model$coefficients[event_model$coefficients$term %in% event_terms, , drop = FALSE]
    coefficients$year <- as.integer(sub("event_", "", coefficients$term))
    coefficients$treatment <- specification$label
    coefficients$reference_year <- FALSE
    reference <- coefficients[1L, , drop = FALSE]
    reference[,] <- NA
    reference$model_id <- paste0("event_study_", specification$id)
    reference$table_id <- "Improved event study"
    reference$column_id <- "primary"
    reference$term <- "event_1998_reference"
    reference$estimate <- 0
    reference$year <- 1998L
    reference$treatment <- specification$label
    reference$reference_year <- TRUE
    reference$source_sha256 <- config$expected_source_sha256
    coefficients <- rbind(coefficients, reference)
    coefficients <- coefficients[order(coefficients$year), , drop = FALSE]
    event_results[[index]] <- coefficients

    pretrend <- joint_wald_test(event_model, paste0("event_", 1994:1997))
    pretrend$model_id <- paste0("event_study_", specification$id)
    pretrend$treatment <- specification$label
    pretrend$null_hypothesis <- "1994-1997 treatment interactions jointly equal zero; 1998 reference"
    pretrend$source_sha256 <- config$expected_source_sha256
    pretrend_results[[index]] <- pretrend
  }

  did_coefficients <- do.call(rbind, lapply(did_models, `[[`, "coefficients"))
  did_metadata <- do.call(rbind, lapply(did_models, `[[`, "metadata"))
  event_coefficients <- do.call(rbind, event_results)
  event_metadata <- do.call(rbind, lapply(event_models, `[[`, "metadata"))
  pretrend_tests <- do.call(rbind, pretrend_results)

  write_csv_reproducible(did_coefficients, file.path(config$paths$model_dir, "improved_did_coefficients.csv"))
  write_csv_reproducible(did_metadata, file.path(config$paths$model_dir, "improved_did_model_metadata.csv"))
  write_csv_reproducible(event_coefficients, file.path(config$paths$model_dir, "event_study_coefficients.csv"))
  write_csv_reproducible(event_metadata, file.path(config$paths$model_dir, "event_study_model_metadata.csv"))
  write_csv_reproducible(pretrend_tests, file.path(config$paths$validation_dir, "event_study_pretrend_tests.csv"))

  did_terms <- vapply(specifications, `[[`, character(1L), "did")
  key_results <- did_coefficients[
    did_coefficients$term %in% did_terms,
    c("model_id", "term", "estimate", "std_error", "p_value", "stars", "conf_low_95", "conf_high_95")
  ]
  key_results <- merge(
    key_results,
    did_metadata[c("model_id", "column_id", "observations", "firms", "r_squared", "sample_filter")],
    by = "model_id", all.x = TRUE, sort = FALSE
  )
  write_csv_reproducible(key_results, file.path(config$paths$tables_dir, "improved_did_key_results.csv"))

  list(
    did_coefficients = did_coefficients, did_metadata = did_metadata,
    event_coefficients = event_coefficients, event_metadata = event_metadata,
    pretrend_tests = pretrend_tests
  )
}

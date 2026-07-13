# Run alternative-window, threshold, sample, outcome, and placebo specifications.

derive_window_treatment <- function(data, variable, years, minimum_observations,
                                    threshold, direction = c("below", "above")) {
  direction <- match.arg(direction)
  baseline <- data[data$year %in% years, c("regno", "year", variable), drop = FALSE]
  names(baseline)[[3L]] <- "exposure_value"
  means <- aggregate(exposure_value ~ regno, baseline, mean)
  counts <- aggregate(year ~ regno, baseline, length)
  names(counts)[[2L]] <- "observations"
  summary <- merge(means, counts, by = "regno", all = TRUE)
  summary$treatment <- NA_integer_
  eligible <- summary$observations >= minimum_observations
  if (direction == "below") {
    summary$treatment[eligible] <- as.integer(summary$exposure_value[eligible] < threshold)
  } else {
    summary$treatment[eligible] <- as.integer(summary$exposure_value[eligible] > threshold)
  }
  summary$treatment[match(data$regno, summary$regno)]
}

fit_robustness_specification <- function(data, treatment, outcome, analysis_mask,
                                         post_indicator, treatment_family, specification_id,
                                         specification_label, category, exposure_definition,
                                         controls = character(), source_sha256) {
  work <- data
  work$robustness_outcome <- outcome
  work$robustness_treatment <- treatment
  work$robustness_did <- ifelse(
    is.na(treatment), NA_real_, as.numeric(treatment * post_indicator)
  )
  work <- work[analysis_mask, , drop = FALSE]
  regressors <- c("robustness_did", controls)
  model <- fit_fe_cluster(
    work, "robustness_outcome", regressors, TRUE,
    paste0("robustness_", treatment_family, "_", specification_id),
    "Robustness matrix", specification_id, "strict_prepolicy_sensitivity"
  )
  coefficient <- model$coefficients[model$coefficients$term == "robustness_did", , drop = FALSE]
  coefficient$treatment_family <- treatment_family
  coefficient$specification_id <- specification_id
  coefficient$specification_label <- specification_label
  coefficient$category <- category
  coefficient$exposure_definition <- exposure_definition
  coefficient$source_sha256 <- source_sha256
  model$metadata$treatment_family <- treatment_family
  model$metadata$specification_id <- specification_id
  model$metadata$specification_label <- specification_label
  model$metadata$category <- category
  model$metadata$exposure_definition <- exposure_definition
  model$metadata$controls <- if (length(controls) == 0L) "none" else paste(controls, collapse = ";")
  model$metadata$analysis_year_start <- min(work$year)
  model$metadata$analysis_year_end <- max(work$year)
  model$metadata$treated_firms <- sum(first_firm_value(work$robustness_treatment, work$regno) == 1, na.rm = TRUE)
  model$metadata$source_sha256 <- source_sha256
  list(coefficient = coefficient, metadata = model$metadata)
}

run_robustness_checks <- function(data, improved_result, config) {
  did_mask <- data$year != config$transition_year
  allowed_did_years <- c(1994:1998, 2000:2002)
  year_counts <- tapply(data$year %in% allowed_did_years, data$regno, sum)
  balanced_firms <- names(year_counts)[year_counts == length(allowed_did_years)]
  balanced_mask <- did_mask & data$regno %in% balanced_firms
  lower_outcome <- as.numeric(quantile(data$ln_caplab[did_mask], 0.01, na.rm = TRUE, type = 7))
  upper_outcome <- as.numeric(quantile(data$ln_caplab[did_mask], 0.99, na.rm = TRUE, type = 7))
  winsorized_outcome <- pmin(pmax(data$ln_caplab, lower_outcome), upper_outcome)
  trimmed_mask <- did_mask & data$ln_caplab >= lower_outcome & data$ln_caplab <= upper_outcome

  families <- list(
    lowwage = list(
      label = "Low-wage firms", primary = data$treat_lowwage_pre,
      variable = "avwage", threshold = config$low_wage_threshold, direction = "below",
      lower_threshold = 10, higher_threshold = 14
    ),
    parttime = list(
      label = "High part-time exposure", primary = data$treat_parttime_pre,
      variable = "ptwk", threshold = config$part_time_threshold, direction = "above",
      lower_threshold = 0.25, higher_threshold = 0.35
    ),
    industry = list(
      label = "Retail or hospitality", primary = data$treat_industry_pre,
      variable = NA_character_, threshold = NA_real_, direction = NA_character_
    )
  )
  results <- list()
  add_spec <- function(...) results[[length(results) + 1L]] <<- fit_robustness_specification(...)

  for (family_id in names(families)) {
    family <- families[[family_id]]
    common <- list(
      data = data, post_indicator = data$post2000,
      treatment_family = family$label, source_sha256 = config$expected_source_sha256
    )
    do.call(add_spec, c(common, list(
      treatment = family$primary, outcome = data$ln_caplab, analysis_mask = did_mask,
      specification_id = "primary", specification_label = "Primary pre-policy DID",
      category = "primary", exposure_definition = "1996-1998 mean; minimum 2 observations"
    )))
    do.call(add_spec, c(common, list(
      treatment = family$primary, outcome = data$ln_caplab, analysis_mask = did_mask,
      specification_id = "adjusted", specification_label = "Add union and female controls",
      category = "controls", exposure_definition = "1996-1998 mean; minimum 2 observations",
      controls = c("unionmem", "female")
    )))
    do.call(add_spec, c(common, list(
      treatment = family$primary, outcome = data$ln_caplab, analysis_mask = balanced_mask,
      specification_id = "balanced_panel", specification_label = "Balanced 8-year DID panel",
      category = "sample", exposure_definition = "Primary exposure; all 8 DID years required"
    )))
    do.call(add_spec, c(common, list(
      treatment = family$primary, outcome = winsorized_outcome, analysis_mask = did_mask,
      specification_id = "winsor_1_99", specification_label = "Winsorize outcome at 1st/99th pct.",
      category = "outcome", exposure_definition = "Primary exposure"
    )))
    do.call(add_spec, c(common, list(
      treatment = family$primary, outcome = data$ln_caplab, analysis_mask = trimmed_mask,
      specification_id = "trim_1_99", specification_label = "Drop outcome below/above 1st/99th pct.",
      category = "outcome", exposure_definition = "Primary exposure"
    )))

    if (family_id %in% c("lowwage", "parttime")) {
      window_two <- derive_window_treatment(
        data, family$variable, 1997:1998, 2L, family$threshold, family$direction
      )
      year_1998 <- derive_window_treatment(
        data, family$variable, 1998L, 1L, family$threshold, family$direction
      )
      lower_threshold <- derive_window_treatment(
        data, family$variable, 1996:1998, 2L, family$lower_threshold, family$direction
      )
      higher_threshold <- derive_window_treatment(
        data, family$variable, 1996:1998, 2L, family$higher_threshold, family$direction
      )
      alternatives <- list(
        list("window_1997_1998", "Use 1997-1998 exposure", "window", window_two,
             "1997-1998 mean; both observations required"),
        list("window_1998", "Use 1998 exposure only", "window", year_1998,
             "1998 observation only"),
        list("threshold_lower", paste0("Lower threshold: ", family$lower_threshold), "threshold", lower_threshold,
             paste0("1996-1998 mean; threshold ", family$lower_threshold)),
        list("threshold_higher", paste0("Higher threshold: ", family$higher_threshold), "threshold", higher_threshold,
             paste0("1996-1998 mean; threshold ", family$higher_threshold))
      )
      for (alternative in alternatives) {
        do.call(add_spec, c(common, list(
          treatment = alternative[[4L]], outcome = data$ln_caplab, analysis_mask = did_mask,
          specification_id = alternative[[1L]], specification_label = alternative[[2L]],
          category = alternative[[3L]], exposure_definition = alternative[[5L]]
        )))
      }
      if (family_id == "lowwage") {
        reconstructed_wage <- derive_window_treatment(
          data, "avwage_reconstructed", 1996:1998, 2L,
          config$low_wage_threshold, "below"
        )
        do.call(add_spec, c(common, list(
          treatment = reconstructed_wage, outcome = data$ln_caplab, analysis_mask = did_mask,
          specification_id = "reconstructed_wage",
          specification_label = "Use reconstructed wage exposure",
          category = "measurement",
          exposure_definition = "1996-1998 mean of renu/emp; minimum 2 observations"
        )))
      }
      placebo_treatment <- derive_window_treatment(
        data, family$variable, 1994:1996, 2L, family$threshold, family$direction
      )
    } else {
      retail_only <- as.integer(data$retail == 1)
      hospitality_only <- as.integer(data$hospitality == 1)
      for (alternative in list(
        list("retail_only", "Retail firms only", retail_only),
        list("hospitality_only", "Hospitality firms only", hospitality_only)
      )) {
        do.call(add_spec, c(common, list(
          treatment = alternative[[3L]], outcome = data$ln_caplab, analysis_mask = did_mask,
          specification_id = alternative[[1L]], specification_label = alternative[[2L]],
          category = "treatment_definition", exposure_definition = alternative[[2L]]
        )))
      }
      placebo_treatment <- family$primary
    }
    placebo_mask <- data$year <= 1998L
    placebo_post <- as.integer(data$year >= 1997L)
    placebo_common <- common
    placebo_common$post_indicator <- placebo_post
    do.call(add_spec, c(placebo_common, list(
      treatment = placebo_treatment, outcome = data$ln_caplab, analysis_mask = placebo_mask,
      specification_id = "placebo_1997", specification_label = "False policy date: 1997",
      category = "placebo", exposure_definition = if (family_id == "industry") {
        "Predetermined industry exposure"
      } else {
        "1994-1996 mean; minimum 2 observations"
      }
    )))
  }

  coefficients <- do.call(rbind, lapply(results, `[[`, "coefficient"))
  metadata <- do.call(rbind, lapply(results, `[[`, "metadata"))
  coefficients$p_value_bh <- p.adjust(coefficients$p_value, method = "BH")
  coefficients$conclusion_5pct <- ifelse(
    coefficients$p_value < 0.05 & coefficients$estimate < 0, "negative_significant",
    ifelse(coefficients$p_value < 0.05 & coefficients$estimate > 0, "positive_significant", "inconclusive")
  )
  primary_sign <- setNames(
    sign(coefficients$estimate[coefficients$specification_id == "primary"]),
    coefficients$treatment_family[coefficients$specification_id == "primary"]
  )
  coefficients$same_sign_as_primary <- sign(coefficients$estimate) == primary_sign[coefficients$treatment_family]

  coefficient_path <- file.path(config$paths$model_dir, "robustness_coefficients.csv")
  metadata_path <- file.path(config$paths$model_dir, "robustness_model_metadata.csv")
  table_path <- file.path(config$paths$tables_dir, "robustness_matrix.csv")
  write_csv_reproducible(coefficients, coefficient_path)
  write_csv_reproducible(metadata, metadata_path)
  write_csv_reproducible(
    coefficients[c(
      "treatment_family", "specification_id", "specification_label", "category",
      "estimate", "std_error", "p_value", "p_value_bh", "conf_low_95", "conf_high_95",
      "conclusion_5pct", "same_sign_as_primary"
    )],
    table_path
  )
  list(coefficients = coefficients, metadata = metadata,
       coefficient_path = coefficient_path, metadata_path = metadata_path, table_path = table_path)
}

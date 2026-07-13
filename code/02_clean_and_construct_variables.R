# Correct historical treatment coding and construct auditable analysis fields.

clean_and_construct_variables <- function(source_data, config) {
  data <- source_data
  data$source_row_id <- seq_len(nrow(data))

  data <- data[order(data$regno, data$year, data$source_row_id), , drop = FALSE]
  rownames(data) <- NULL

  data$treat_2_historical <- data$treat_2
  data$did2_historical <- data$did2

  data$treat_2 <- ifelse(
    is.na(data$pt_i),
    NA_integer_,
    as.integer(data$pt_i > config$part_time_threshold)
  )
  data$did2 <- ifelse(
    is.na(data$treat_2),
    NA_integer_,
    as.integer(data$treat_2 * data$post2000)
  )

  data$has_1999_observation <- ave(
    data$year == config$transition_year,
    data$regno,
    FUN = function(x) as.integer(any(x))
  )
  data$policy_period <- ifelse(
    data$year < config$transition_year,
    "pre",
    ifelse(data$year == config$transition_year, "transition", "post")
  )

  data$avwage_reconstructed <- data$renu / data$emp
  data$avwage_abs_diff <- abs(data$avwage - data$avwage_reconstructed)
  data$avwage_rel_diff <- data$avwage_abs_diff / pmax(1, abs(data$avwage_reconstructed))
  data$avwage_material_mismatch <- as.integer(
    data$avwage_rel_diff > config$material_relative_tolerance
  )

  industry_sum <- rowSums(data[c("manuf", "whsle", "retail", "hospitality", "bizservices")])
  assert_pipeline(all(industry_sum %in% c(0, 1)), "Named industry indicators are not mutually exclusive.")
  data$industry_group_observed <- ifelse(
    data$manuf == 1, "manufacturing",
    ifelse(
      data$whsle == 1, "wholesale",
      ifelse(
        data$retail == 1, "retail",
        ifelse(
          data$hospitality == 1, "hospitality",
          ifelse(data$bizservices == 1, "business_services", "other_or_unclassified")
        )
      )
    )
  )

  processed_path <- file.path(config$paths$processed_dir, "fame_analysis_corrected.csv")
  write_csv_reproducible(data, processed_path)

  source_complete <- rep(TRUE, nrow(data))
  core_complete <- complete.cases(data[c("regno", "year", "emp", "cap", "avwage")]) &
    data$emp > 0 & data$cap > 0
  treatment_1_complete <- !is.na(data$treat_1)
  treatment_2_historical_complete <- !is.na(data$treat_2_historical)
  treatment_2_corrected_complete <- !is.na(data$treat_2)
  treatment_3_complete <- !is.na(data$treat_3)

  sample_masks <- list(
    frozen_source = source_complete,
    valid_core_analysis_fields = core_complete,
    treatment_1_complete_case = core_complete & treatment_1_complete,
    treatment_2_historical_case = core_complete & treatment_2_historical_complete,
    treatment_2_corrected_complete_case = core_complete & treatment_2_corrected_complete,
    treatment_3_complete_case = core_complete & treatment_3_complete
  )
  sample_flow <- do.call(rbind, lapply(names(sample_masks), function(step) {
    keep <- sample_masks[[step]]
    data.frame(
      step = step,
      rows = sum(keep),
      firms = length(unique(data$regno[keep])),
      rows_removed_from_source = nrow(data) - sum(keep),
      stringsAsFactors = FALSE
    )
  }))
  rownames(sample_flow) <- NULL
  write_csv_reproducible(
    sample_flow,
    file.path(config$paths$validation_dir, "sample_flow.csv")
  )

  year_counts <- aggregate(
    regno ~ year,
    data = data,
    FUN = length
  )
  names(year_counts)[names(year_counts) == "regno"] <- "rows"
  year_counts$firms <- vapply(
    year_counts$year,
    function(y) length(unique(data$regno[data$year == y])),
    integer(1L)
  )
  write_csv_reproducible(
    year_counts,
    file.path(config$paths$validation_dir, "year_counts.csv")
  )

  treatment_variables <- c("treat_1", "treat_2_historical", "treat_2", "treat_3")
  treatment_counts <- do.call(rbind, lapply(treatment_variables, function(variable) {
    firm_values <- first_firm_value(data[[variable]], data$regno)
    data.frame(
      variable = variable,
      treated_firms = sum(firm_values == 1, na.rm = TRUE),
      control_firms = sum(firm_values == 0, na.rm = TRUE),
      missing_firms = sum(is.na(firm_values)),
      stringsAsFactors = FALSE
    )
  }))
  rownames(treatment_counts) <- NULL
  write_csv_reproducible(
    treatment_counts,
    file.path(config$paths$validation_dir, "treatment_counts.csv")
  )

  wage_exceptions <- data[data$avwage_material_mismatch == 1, c(
    "regno", "year", "renu", "emp", "avwage", "avwage_reconstructed",
    "avwage_abs_diff", "avwage_rel_diff"
  )]
  write_csv_reproducible(
    wage_exceptions,
    file.path(config$paths$processed_dir, "avwage_reconciliation_exceptions_private.csv")
  )
  wage_exception_summary <- data.frame(
    exception_rows = nrow(wage_exceptions),
    affected_firms = length(unique(wage_exceptions$regno)),
    maximum_absolute_difference = if (nrow(wage_exceptions) == 0L) 0 else max(wage_exceptions$avwage_abs_diff),
    maximum_relative_difference = if (nrow(wage_exceptions) == 0L) 0 else max(wage_exceptions$avwage_rel_diff),
    detailed_file = "data/processed/avwage_reconciliation_exceptions_private.csv (not public)",
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(
    wage_exception_summary,
    file.path(config$paths$validation_dir, "avwage_reconciliation_summary.csv")
  )

  list(
    data = data,
    processed_path = processed_path,
    sample_flow = sample_flow,
    year_counts = year_counts,
    treatment_counts = treatment_counts,
    wage_exceptions = wage_exceptions
  )
}

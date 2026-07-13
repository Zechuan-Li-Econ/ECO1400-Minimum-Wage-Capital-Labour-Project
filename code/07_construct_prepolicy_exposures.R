# Construct treatment measures using only the strictly pre-policy 1996-1998 window.

construct_prepolicy_exposures <- function(data, config) {
  exposure_years <- 1996:1998
  minimum_observations <- 2L
  baseline <- data[data$year %in% exposure_years, , drop = FALSE]

  firm_ids <- sort(unique(data$regno))
  wage_counts <- aggregate(!is.na(avwage) ~ regno, baseline, sum)
  names(wage_counts)[[2L]] <- "prepolicy_wage_observations"
  part_time_counts <- aggregate(!is.na(ptwk) ~ regno, baseline, sum)
  names(part_time_counts)[[2L]] <- "prepolicy_parttime_observations"
  mean_wage <- aggregate(avwage ~ regno, baseline, mean)
  names(mean_wage)[[2L]] <- "prepolicy_mean_avwage"
  mean_part_time <- aggregate(ptwk ~ regno, baseline, mean)
  names(mean_part_time)[[2L]] <- "prepolicy_mean_ptwk"

  exposure <- data.frame(regno = firm_ids, stringsAsFactors = FALSE)
  exposure <- merge(exposure, wage_counts, by = "regno", all.x = TRUE, sort = FALSE)
  exposure <- merge(exposure, part_time_counts, by = "regno", all.x = TRUE, sort = FALSE)
  exposure <- merge(exposure, mean_wage, by = "regno", all.x = TRUE, sort = FALSE)
  exposure <- merge(exposure, mean_part_time, by = "regno", all.x = TRUE, sort = FALSE)
  exposure$prepolicy_wage_observations[is.na(exposure$prepolicy_wage_observations)] <- 0L
  exposure$prepolicy_parttime_observations[is.na(exposure$prepolicy_parttime_observations)] <- 0L
  exposure$prepolicy_window_eligible <- exposure$prepolicy_wage_observations >= minimum_observations &
    exposure$prepolicy_parttime_observations >= minimum_observations
  exposure$prepolicy_wage_eligible <- exposure$prepolicy_wage_observations >= minimum_observations
  exposure$prepolicy_parttime_eligible <- exposure$prepolicy_parttime_observations >= minimum_observations
  exposure$treat_lowwage_pre <- ifelse(
    exposure$prepolicy_wage_eligible,
    as.integer(exposure$prepolicy_mean_avwage < config$low_wage_threshold),
    NA_integer_
  )
  exposure$treat_parttime_pre <- ifelse(
    exposure$prepolicy_parttime_eligible,
    as.integer(exposure$prepolicy_mean_ptwk > config$part_time_threshold),
    NA_integer_
  )
  industry_values <- first_firm_value(data$treat_3, data$regno)
  exposure$treat_industry_pre <- as.integer(industry_values[exposure$regno])
  exposure$exposure_year_start <- min(exposure_years)
  exposure$exposure_year_end <- max(exposure_years)
  exposure$minimum_required_observations <- minimum_observations

  firm_index <- match(data$regno, exposure$regno)
  data$prepolicy_wage_observations <- exposure$prepolicy_wage_observations[firm_index]
  data$prepolicy_parttime_observations <- exposure$prepolicy_parttime_observations[firm_index]
  data$prepolicy_mean_avwage <- exposure$prepolicy_mean_avwage[firm_index]
  data$prepolicy_mean_ptwk <- exposure$prepolicy_mean_ptwk[firm_index]
  data$treat_lowwage_pre <- exposure$treat_lowwage_pre[firm_index]
  data$treat_parttime_pre <- exposure$treat_parttime_pre[firm_index]
  data$treat_industry_pre <- exposure$treat_industry_pre[firm_index]
  data$did_lowwage_pre <- ifelse(
    is.na(data$treat_lowwage_pre), NA_integer_,
    as.integer(data$treat_lowwage_pre * data$post2000)
  )
  data$did_parttime_pre <- ifelse(
    is.na(data$treat_parttime_pre), NA_integer_,
    as.integer(data$treat_parttime_pre * data$post2000)
  )
  data$did_industry_pre <- as.integer(data$treat_industry_pre * data$post2000)
  data$improved_did_period <- ifelse(data$year == config$transition_year, "transition_excluded",
                                    ifelse(data$year < config$transition_year, "pre", "post"))

  exposure_path <- file.path(config$paths$processed_dir, "prepolicy_firm_exposures.csv")
  analysis_path <- file.path(config$paths$processed_dir, "fame_analysis_improved.csv")
  write_csv_reproducible(exposure, exposure_path)
  write_csv_reproducible(data, analysis_path)

  treatment_variables <- c("treat_lowwage_pre", "treat_parttime_pre", "treat_industry_pre")
  counts <- do.call(rbind, lapply(treatment_variables, function(variable) {
    values <- exposure[[variable]]
    data.frame(
      treatment = variable,
      treated_firms = sum(values == 1, na.rm = TRUE),
      control_firms = sum(values == 0, na.rm = TRUE),
      excluded_firms = sum(is.na(values)),
      eligible_firms = sum(!is.na(values)),
      stringsAsFactors = FALSE
    )
  }))
  write_csv_reproducible(counts, file.path(config$paths$validation_dir, "prepolicy_exposure_counts.csv"))

  list(data = data, exposure = exposure, counts = counts,
       exposure_path = exposure_path, analysis_path = analysis_path)
}

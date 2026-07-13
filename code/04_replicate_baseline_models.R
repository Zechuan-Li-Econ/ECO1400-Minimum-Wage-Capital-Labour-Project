# Reproduce the original paper's displayed OLS and fixed-effects tables in base R.
#
# No contributed package is required. Clustered covariance matrices use the
# one-way firm-cluster sandwich estimator with the finite-sample correction
# G/(G-1) * (N-1)/(N-K), matching Stata's displayed results to rounding.

significance_stars <- function(p_value) {
  ifelse(
    is.na(p_value), "",
    ifelse(p_value < 0.01, "***", ifelse(p_value < 0.05, "**", ifelse(p_value < 0.10, "*", "")))
  )
}

within_transform <- function(matrix, group) {
  group_index <- match(group, unique(group))
  counts <- tabulate(group_index)
  means <- rowsum(matrix, group_index, reorder = FALSE) / counts
  matrix - means[group_index, , drop = FALSE]
}

coefficient_frame <- function(model_id, table_id, column_id, terms, estimates,
                              standard_errors, degrees_freedom) {
  statistic <- estimates / standard_errors
  p_value <- 2 * pt(abs(statistic), df = degrees_freedom, lower.tail = FALSE)
  data.frame(
    model_id = model_id,
    table_id = table_id,
    column_id = column_id,
    term = terms,
    estimate = as.numeric(estimates),
    std_error = as.numeric(standard_errors),
    statistic = as.numeric(statistic),
    degrees_freedom = degrees_freedom,
    p_value = as.numeric(p_value),
    stars = significance_stars(p_value),
    conf_low_95 = as.numeric(estimates - qt(0.975, degrees_freedom) * standard_errors),
    conf_high_95 = as.numeric(estimates + qt(0.975, degrees_freedom) * standard_errors),
    stringsAsFactors = FALSE
  )
}

fit_ols_hc1 <- function(data, outcome, regressors, model_id, table_id, column_id) {
  variables <- c(outcome, regressors)
  sample <- complete.cases(data[variables])
  model_data <- data[sample, variables, drop = FALSE]
  formula <- reformulate(regressors, response = outcome)
  design <- model.matrix(formula, data = model_data)
  response <- model_data[[outcome]]
  qr_design <- qr(design)
  estimates <- qr.coef(qr_design, response)
  assert_pipeline(!anyNA(estimates), paste("Rank-deficient OLS model:", model_id))
  residuals <- response - drop(design %*% estimates)
  n <- nrow(design)
  k <- ncol(design)
  bread <- solve(crossprod(design))
  meat <- crossprod(design * residuals)
  covariance <- (n / (n - k)) * bread %*% meat %*% bread
  standard_errors <- sqrt(diag(covariance))
  coefficients <- coefficient_frame(
    model_id, table_id, column_id, names(estimates), estimates,
    standard_errors, n - k
  )
  r_squared <- 1 - sum(residuals^2) / sum((response - mean(response))^2)
  list(
    coefficients = coefficients,
    covariance = covariance,
    coefficient_terms = names(estimates),
    sample_mask = sample,
    metadata = data.frame(
      model_id = model_id,
      table_id = table_id,
      column_id = column_id,
      outcome = outcome,
      formula = paste(deparse(formula), collapse = ""),
      treatment_version = "not_applicable",
      controls = paste(regressors, collapse = ";"),
      firm_fixed_effects = FALSE,
      year_fixed_effects = FALSE,
      standard_error = "HC1 heteroskedasticity-robust",
      cluster = "none",
      observations = n,
      firms = length(unique(data$regno[sample])),
      r_squared = r_squared,
      source_sha256 = NA_character_,
      stringsAsFactors = FALSE
    )
  )
}

fit_fe_cluster <- function(data, outcome, regressors, year_effects, model_id,
                           table_id, column_id, treatment_version) {
  variables <- unique(c(outcome, regressors, "regno", "year"))
  sample <- complete.cases(data[variables])
  model_data <- data[sample, variables, drop = FALSE]
  group <- model_data$regno

  design <- as.matrix(model_data[regressors])
  storage.mode(design) <- "double"
  colnames(design) <- regressors
  if (year_effects) {
    years <- factor(model_data$year, levels = sort(unique(data$year)))
    year_design <- model.matrix(~ years)[, -1L, drop = FALSE]
    colnames(year_design) <- paste0("year_", levels(years)[-1L])
    design <- cbind(design, year_design)
  }

  response <- model_data[[outcome]]
  response_within <- drop(within_transform(matrix(response, ncol = 1L), group))
  design_within <- within_transform(design, group)
  varying <- colSums(design_within^2) > .Machine$double.eps
  design <- design[, varying, drop = FALSE]
  design_within <- design_within[, varying, drop = FALSE]

  qr_design <- qr(design_within)
  assert_pipeline(qr_design$rank == ncol(design_within), paste("Rank-deficient FE model:", model_id))
  estimates <- qr.coef(qr_design, response_within)
  residuals <- response_within - drop(design_within %*% estimates)

  group_index <- match(group, unique(group))
  scores <- rowsum(design_within * residuals, group_index, reorder = FALSE)
  n <- nrow(design_within)
  k <- ncol(design_within)
  clusters <- nrow(scores)
  bread <- solve(crossprod(design_within))
  correction <- (clusters / (clusters - 1)) * ((n - 1) / (n - k))
  covariance <- correction * bread %*% crossprod(scores) %*% bread
  standard_errors <- sqrt(diag(covariance))

  coefficients <- coefficient_frame(
    model_id, table_id, column_id, names(estimates), estimates,
    standard_errors, clusters - 1L
  )
  r_squared <- 1 - sum(residuals^2) / sum(response_within^2)
  displayed_formula <- paste(
    outcome, "~", paste(regressors, collapse = " + "),
    if (year_effects) "+ factor(year)" else "", "+ firm FE"
  )
  list(
    coefficients = coefficients,
    covariance = covariance,
    coefficient_terms = names(estimates),
    sample_mask = sample,
    metadata = data.frame(
      model_id = model_id,
      table_id = table_id,
      column_id = column_id,
      outcome = outcome,
      formula = displayed_formula,
      treatment_version = treatment_version,
      controls = paste(setdiff(regressors, c("did1", "did2", "did2_historical", "did3")), collapse = ";"),
      firm_fixed_effects = TRUE,
      year_fixed_effects = year_effects,
      standard_error = "one-way cluster-robust with finite-sample correction",
      cluster = "regno",
      observations = n,
      firms = clusters,
      r_squared = r_squared,
      source_sha256 = NA_character_,
      stringsAsFactors = FALSE
    )
  )
}

benchmark_rows <- function() {
  data.frame(
    model_id = c(
      rep("table1_industry_wage", 5),
      "table2_wage_did1", "table2_wage_did2_historical", "table2_wage_did3",
      "table3_capital_did1_c1", "table3_capital_did1_c2", "table3_capital_did1_c3",
      "table4_capital_did2_historical_c1", "table4_capital_did2_historical_c2", "table4_capital_did2_historical_c3",
      "table5_capital_did3_c1", "table5_capital_did3_c2", "table5_capital_did3_c3"
    ),
    term = c(
      "manuf", "whsle", "retail", "hospitality", "bizservices",
      "did1", "did2_historical", "did3",
      rep("did1", 3), rep("did2_historical", 3), rep("did3", 3)
    ),
    expected_estimate = c(
      -8.935, -6.799, -13.88, -19.59, 0.639,
      -2.083, -2.840, -3.699,
      -0.0308, -0.00981, -0.00793,
      -0.0262, -0.00750, -0.000841,
      -0.206, -0.198, -0.191
    ),
    expected_std_error = c(
      0.491, 0.555, 0.628, 0.526, 0.746,
      0.699, 0.815, 0.577,
      0.0501, 0.0539, 0.0537,
      0.0542, 0.0577, 0.0578,
      0.0789, 0.0812, 0.0810
    ),
    estimate_tolerance = c(
      0.0005, 0.0005, 0.005, 0.005, 0.0005,
      0.0005, 0.0005, 0.0005,
      0.00005, 0.000005, 0.000005,
      0.00005, 0.000005, 0.0000005,
      0.0005, 0.0005, 0.0005
    ) + 1e-10,
    std_error_tolerance = c(
      rep(0.00055, 8),
      0.00005, 0.00005, 0.00005,
      0.00005, 0.00005, 0.00005,
      0.00005, 0.00005, 0.00005
    ) + 1e-10,
    stringsAsFactors = FALSE
  )
}

build_benchmark_comparison <- function(coefficients) {
  expected <- benchmark_rows()
  actual <- coefficients[c("model_id", "term", "estimate", "std_error")]
  comparison <- merge(expected, actual, by = c("model_id", "term"), all.x = TRUE, sort = FALSE)
  comparison$estimate_difference <- comparison$estimate - comparison$expected_estimate
  comparison$std_error_difference <- comparison$std_error - comparison$expected_std_error
  comparison$status <- ifelse(
    !is.na(comparison$estimate) &
      abs(comparison$estimate_difference) <= comparison$estimate_tolerance &
      abs(comparison$std_error_difference) <= comparison$std_error_tolerance,
    "PASS", "FAIL"
  )
  comparison
}

replicate_baseline_models <- function(data, config) {
  models <- list()
  add_model <- function(model) models[[length(models) + 1L]] <<- model

  add_model(fit_ols_hc1(
    data, "avwage", c("manuf", "whsle", "retail", "hospitality", "bizservices"),
    "table1_industry_wage", "Table 1", "1"
  ))

  wage_specs <- list(
    list("did1", "table2_wage_did1", "1", "historical"),
    list("did2_historical", "table2_wage_did2_historical", "2", "historical_bug"),
    list("did3", "table2_wage_did3", "3", "historical")
  )
  for (spec in wage_specs) {
    add_model(fit_fe_cluster(
      data, "avwage", spec[[1L]], TRUE, spec[[2L]], "Table 2", spec[[3L]], spec[[4L]]
    ))
  }

  did_specs <- list(
    list("did1", "table3_capital_did1", "Table 3", "historical"),
    list("did2_historical", "table4_capital_did2_historical", "Table 4", "historical_bug"),
    list("did3", "table5_capital_did3", "Table 5", "historical")
  )
  for (spec in did_specs) {
    add_model(fit_fe_cluster(data, "ln_caplab", spec[[1L]], FALSE,
                             paste0(spec[[2L]], "_c1"), spec[[3L]], "1", spec[[4L]]))
    add_model(fit_fe_cluster(data, "ln_caplab", spec[[1L]], TRUE,
                             paste0(spec[[2L]], "_c2"), spec[[3L]], "2", spec[[4L]]))
    add_model(fit_fe_cluster(data, "ln_caplab", c(spec[[1L]], "unionmem", "female"), TRUE,
                             paste0(spec[[2L]], "_c3"), spec[[3L]], "3", spec[[4L]]))
  }

  # Preserve the code/table discrepancy as explicit diagnostic specifications.
  for (spec in did_specs) {
    add_model(fit_fe_cluster(
      data, "ln_caplab", c(spec[[1L]], "unionmem", "female", "ptwk"), TRUE,
      paste0(spec[[2L]], "_knit_ptwk"), "Knit-code variants", spec[[3L]], spec[[4L]]
    ))
  }

  # Corrected treatment-2 result is deliberately separate from historical replication.
  add_model(fit_fe_cluster(
    data, "ln_caplab", c("did2", "unionmem", "female"), TRUE,
    "corrected_capital_did2_c3", "Corrected comparison", "3", "corrected_missing_preserved"
  ))

  coefficients <- do.call(rbind, lapply(models, `[[`, "coefficients"))
  metadata <- do.call(rbind, lapply(models, `[[`, "metadata"))
  metadata$source_sha256 <- config$expected_source_sha256
  coefficients$source_sha256 <- config$expected_source_sha256
  comparison <- build_benchmark_comparison(coefficients)

  coefficient_path <- file.path(config$paths$model_dir, "baseline_coefficients.csv")
  metadata_path <- file.path(config$paths$model_dir, "baseline_model_metadata.csv")
  comparison_path <- file.path(config$paths$validation_dir, "replication_benchmark_comparison.csv")
  write_csv_reproducible(coefficients, coefficient_path)
  write_csv_reproducible(metadata, metadata_path)
  write_csv_reproducible(comparison, comparison_path)

  preferred_ids <- c(
    "table1_industry_wage", "table2_wage_did1", "table2_wage_did2_historical",
    "table2_wage_did3", "table3_capital_did1_c3",
    "table4_capital_did2_historical_c3", "table5_capital_did3_c3",
    "corrected_capital_did2_c3"
  )
  preferred_terms <- c("manuf", "whsle", "retail", "hospitality", "bizservices", "did1", "did2_historical", "did3", "did2")
  publication <- coefficients[
    coefficients$model_id %in% preferred_ids & coefficients$term %in% preferred_terms,
    c("model_id", "table_id", "term", "estimate", "std_error", "p_value", "stars", "conf_low_95", "conf_high_95")
  ]
  publication <- merge(
    publication,
    metadata[c("model_id", "observations", "firms", "r_squared", "treatment_version")],
    by = "model_id", all.x = TRUE, sort = FALSE
  )
  write_csv_reproducible(publication, file.path(config$paths$tables_dir, "baseline_key_results.csv"))

  list(
    coefficients = coefficients,
    metadata = metadata,
    comparison = comparison,
    coefficient_path = coefficient_path,
    metadata_path = metadata_path,
    comparison_path = comparison_path
  )
}

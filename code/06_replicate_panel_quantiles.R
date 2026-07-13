# Reproduce the three legacy penalized fixed-effects panel-quantile models.

draw_quantile_effect <- function(results, path, treatment_label) {
  png(path, width = 1600, height = 1000, res = 160, bg = "white")
  old_parameters <- par(
    mar = c(5.3, 5.2, 5.0, 1.5), family = "sans",
    col.axis = "#343A40", col.lab = "#212529", fg = "#343A40", las = 1
  )
  on.exit({
    par(old_parameters)
    dev.off()
  }, add = TRUE)
  y_range <- range(c(results$conf_low_95, results$conf_high_95, 0), na.rm = TRUE)
  padding <- diff(y_range) * 0.08
  plot(
    results$quantile, results$estimate,
    type = "n", xlim = c(0.08, 0.92), ylim = y_range + c(-padding, padding),
    xaxt = "n", xlab = "Conditional quantile of log capital-labour ratio",
    ylab = "DID coefficient", main = ""
  )
  title(main = "Panel-quantile DID estimates", line = 2.7, cex.main = 1.35)
  axis(1, at = results$quantile, labels = sprintf("%.1f", results$quantile))
  grid(nx = NA, ny = NULL, col = "#E9ECEF", lty = 1)
  polygon(
    c(results$quantile, rev(results$quantile)),
    c(results$conf_low_95, rev(results$conf_high_95)),
    col = adjustcolor("#4C78A8", alpha.f = 0.18), border = NA
  )
  abline(h = 0, col = "#495057", lty = 2, lwd = 1.8)
  lines(results$quantile, results$estimate, col = "#2F5D8A", lwd = 2.5)
  points(results$quantile, results$estimate, pch = 21, bg = "white", col = "#2F5D8A", lwd = 2, cex = 1.1)
  mtext(
    paste0(treatment_label, "; 95% bootstrap intervals; 200 replications"),
    side = 3, line = 0.5, cex = 0.86, col = "#5C6770"
  )
  box(col = "#ADB5BD")
  invisible(path)
}

replicate_panel_quantiles <- function(data, config, bootstrap_replications = 200L,
                                      base_seed = 1400L) {
  assert_pipeline(requireNamespace("rqpd", quietly = TRUE), paste(
    "Package rqpd is required. Run",
    file.path(config$paths$root, "environment", "install_quantile_dependencies.R"),
    "first."
  ))
  assert_pipeline(identical(as.character(packageVersion("rqpd")), "0.6"),
                  "This replication requires rqpd version 0.6.")

  specifications <- list(
    list(term = "did1", treatment = "Low-wage treatment", version = "historical", figure = "figure_03_panel_quantile_did1.png"),
    list(term = "did2_historical", treatment = "High part-time exposure (historical coding)", version = "historical_bug", figure = "figure_04_panel_quantile_did2_historical.png"),
    list(term = "did3", treatment = "Retail or hospitality exposure", version = "historical", figure = "figure_05_panel_quantile_did3.png")
  )
  taus <- seq(0.1, 0.9, by = 0.1)
  tau_weights <- rep(1 / length(taus), length(taus))
  all_results <- list()
  all_metadata <- list()

  for (index in seq_along(specifications)) {
    specification <- specifications[[index]]
    term <- specification$term
    variables <- c("ln_caplab", term, "unionmem", "female", "ptwk", "id")
    model_data <- data[complete.cases(data[variables]), variables, drop = FALSE]
    formula <- as.formula(paste(
      "ln_caplab ~", term, "+ unionmem + female + ptwk | id"
    ))
    set.seed(base_seed + index - 1L)
    start_time <- proc.time()[[3L]]
    model <- rqpd::rqpd(
      formula = formula,
      panel = rqpd::panel(taus = taus, tauw = tau_weights, method = "pfe"),
      data = model_data
    )
    summary_rqpd <- getFromNamespace("summary.rqpd", "rqpd")
    summary_model <- summary_rqpd(model, R = bootstrap_replications)
    elapsed_seconds <- proc.time()[[3L]] - start_time
    coefficient_table <- summary_model$coefficients
    target_rows <- grep(paste0("^", term, "\\["), rownames(coefficient_table))
    assert_pipeline(length(target_rows) == length(taus), paste("Could not locate all quantile coefficients for", term))
    target <- coefficient_table[target_rows, , drop = FALSE]
    result <- data.frame(
      model_id = paste0("panel_quantile_", term),
      treatment_version = specification$version,
      term = term,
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
      seed = base_seed + index - 1L,
      rqpd_version = as.character(packageVersion("rqpd")),
      source_sha256 = config$expected_source_sha256,
      stringsAsFactors = FALSE
    )
    all_results[[index]] <- result
    all_metadata[[index]] <- data.frame(
      model_id = unique(result$model_id),
      formula = paste(deparse(formula), collapse = ""),
      estimator = "rqpd penalized fixed effects (pfe)",
      year_fixed_effects = FALSE,
      bootstrap_method = "rqpd default weighted xy bootstrap",
      bootstrap_replications = bootstrap_replications,
      seed = base_seed + index - 1L,
      elapsed_seconds = elapsed_seconds,
      stringsAsFactors = FALSE
    )
    draw_quantile_effect(
      result,
      file.path(config$paths$figures_dir, specification$figure),
      specification$treatment
    )
  }

  results <- do.call(rbind, all_results)
  metadata <- do.call(rbind, all_metadata)
  results_path <- file.path(config$paths$model_dir, "panel_quantile_coefficients.csv")
  metadata_path <- file.path(config$paths$model_dir, "panel_quantile_model_metadata.csv")
  write_csv_reproducible(results, results_path)
  write_csv_reproducible(metadata, metadata_path)
  quantile_manifest <- data.frame(
    figure_id = c("Figure 3", "Figure 4", "Figure 5"),
    analytical_question = "Does the estimated DID effect vary across conditional quantiles of log capital-labour ratio?",
    chart_family = "Uncertainty and benchmark",
    chart_type = "line with pointwise 95% interval band",
    treatment_version = c("historical", "historical_bug", "historical"),
    quantiles = "0.10-0.90 in 0.10 increments",
    bootstrap_replications = bootstrap_replications,
    source_sha256 = config$expected_source_sha256,
    output_file = vapply(specifications, `[[`, character(1L), "figure"),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(
    quantile_manifest,
    file.path(config$paths$figures_dir, "panel_quantile_figure_manifest.csv")
  )
  writeLines(
    c(
      "# Panel-Quantile Replication Status", "",
      "Completed with `rqpd` version 0.6 using the formulas retained in the three knit PDFs.",
      paste0("Bootstrap replications per model: ", bootstrap_replications, "."),
      paste0("Seeds: ", paste(metadata$seed, collapse = ", "), "."),
      "The original project did not retain numerical results or seeds, so exact numerical identity cannot be tested.",
      "All new coefficients, standard errors, confidence intervals, sample sizes, formulas, and runtime metadata are exported."
    ),
    file.path(config$paths$figures_dir, "panel_quantile_replication_status.md"),
    useBytes = TRUE
  )
  list(results = results, metadata = metadata, results_path = results_path, metadata_path = metadata_path)
}

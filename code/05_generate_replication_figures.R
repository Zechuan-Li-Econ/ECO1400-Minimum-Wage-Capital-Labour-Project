# Generate the two historical descriptive figures with explicit chart metadata.

draw_histogram <- function(values, path, title, subtitle, x_label, breaks, x_limit = NULL,
                           reference_value = NULL, reference_label = NULL) {
  png(path, width = 1600, height = 1000, res = 160, bg = "white")
  old_parameters <- par(
    mar = c(5.3, 5.2, 5.0, 1.5),
    family = "sans",
    col.axis = "#343A40",
    col.lab = "#212529",
    fg = "#343A40"
  )
  on.exit({
    par(old_parameters)
    dev.off()
  }, add = TRUE)
  hist(
    values,
    breaks = breaks,
    xlim = x_limit,
    col = "#4C78A8",
    border = "#274C77",
    main = title,
    xlab = x_label,
    ylab = "Number of firm-year observations",
    las = 1
  )
  if (!is.null(reference_value)) {
    abline(v = reference_value, col = "#D97706", lty = 2, lwd = 2.5)
    text(
      reference_value, par("usr")[[4L]] * 0.94,
      labels = reference_label, pos = 4, offset = 0.45,
      col = "#9A5700", cex = 0.88, font = 2, xpd = NA
    )
  }
  mtext(subtitle, side = 3, line = 0.5, cex = 0.86, col = "#5C6770")
  grid(nx = NA, ny = NULL, col = "#E9ECEF", lty = 1)
  box(col = "#ADB5BD")
  invisible(path)
}

generate_replication_figures <- function(data, config) {
  wage_values <- data$avwage[!is.na(data$avwage) & data$avwage < 100]
  part_time_values <- data$ptwk[!is.na(data$ptwk) & data$year == config$transition_year]

  wage_path <- file.path(config$paths$figures_dir, "figure_01_average_wage_histogram.png")
  part_time_path <- file.path(config$paths$figures_dir, "figure_02_part_time_share_1999_histogram.png")
  draw_histogram(
    wage_values, wage_path,
    "Distribution of average firm-level wages",
    paste0("Wages below GBP 100,000; 1994-2002; n = ", format(length(wage_values), big.mark = ",")),
    "Average firm-level wage (GBP thousands)",
    breaks = seq(0, 100, by = 2.5), x_limit = c(0, 100),
    reference_value = config$low_wage_threshold,
    reference_label = "Treatment cutoff: GBP 12,000"
  )
  draw_histogram(
    part_time_values, part_time_path,
    "Distribution of industry part-time employment share in 1999",
    paste0("Firm observations in the treatment-classification year; n = ", format(length(part_time_values), big.mark = ",")),
    "Industry proportion of part-time workers",
    breaks = seq(0, 1, by = 0.025), x_limit = c(0, 1),
    reference_value = config$part_time_threshold,
    reference_label = "Treatment cutoff: 30%"
  )

  chart_manifest <- data.frame(
    figure_id = c("Figure 1", "Figure 2"),
    analytical_question = c(
      "How is the wage variable distributed below the original display cutoff?",
      "How is the 1999 part-time exposure variable distributed relative to the 30% threshold?"
    ),
    chart_family = "Distribution",
    chart_type = "histogram",
    filter = c("avwage < 100", "year == 1999"),
    observations = c(length(wage_values), length(part_time_values)),
    palette_policy = "single-root blue plus neutrals",
    source_sha256 = config$expected_source_sha256,
    output_file = c(basename(wage_path), basename(part_time_path)),
    stringsAsFactors = FALSE
  )
  manifest_path <- file.path(config$paths$figures_dir, "figure_manifest.csv")
  write_csv_reproducible(chart_manifest, manifest_path)

  quantile_status <- c(
    "# Panel-Quantile Replication Status",
    "",
    "The original knit PDFs used `rqpd::rqpd(..., method = \"pfe\")` at quantiles 0.10-0.90.",
    "The source materials retain plots but no numerical coefficient table or random-number seed.",
    "",
    if (requireNamespace("rqpd", quietly = TRUE)) {
      "`rqpd` is installed, but exact quantile execution is intentionally deferred to the dedicated quantile module so its coefficients, uncertainty method, and reproducibility controls can be audited."
    } else {
      "`rqpd` is not installed in the current environment. Figures 3-5 are therefore not fabricated or replaced with a different estimator. The next quantile module must pin an auditable package source before executing these models."
    },
    "",
    "This limitation does not affect the base-R replication of Tables 1-5."
  )
  quantile_status_path <- file.path(config$paths$figures_dir, "panel_quantile_replication_status.md")
  writeLines(quantile_status, quantile_status_path, useBytes = TRUE)

  list(
    wage_path = wage_path,
    part_time_path = part_time_path,
    manifest_path = manifest_path,
    quantile_status_path = quantile_status_path
  )
}

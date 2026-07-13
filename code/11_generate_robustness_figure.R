# Draw all aggregate DID sensitivity estimates as a faceted coefficient plot.

generate_robustness_figure <- function(robustness_result, config) {
  data <- robustness_result$coefficients
  treatments <- unique(data$treatment_family)
  x_range <- range(c(data$conf_low_95, data$conf_high_95, 0), na.rm = TRUE)
  padding <- diff(x_range) * 0.06
  x_limits <- x_range + c(-padding, padding)
  path <- file.path(config$paths$figures_dir, "figure_07_robustness_matrix.png")

  png(path, width = 2000, height = 1900, res = 160, bg = "white")
  old_parameters <- par(
    mfrow = c(3, 1), mar = c(4.2, 15.5, 3.8, 1.3), oma = c(0, 0, 3.4, 0),
    family = "sans", col.axis = "#343A40", col.lab = "#212529", fg = "#343A40", las = 1
  )
  on.exit({par(old_parameters); dev.off()}, add = TRUE)

  for (treatment in treatments) {
    panel <- data[data$treatment_family == treatment, , drop = FALSE]
    positions <- rev(seq_len(nrow(panel)))
    colors <- ifelse(panel$specification_id == "primary", "#D97706", "#2F5D8A")
    symbols <- ifelse(panel$specification_id == "primary", 23, 21)
    plot(
      panel$estimate, positions, type = "n", xlim = x_limits,
      ylim = c(0.5, nrow(panel) + 0.5), yaxt = "n",
      xlab = "DID coefficient with 95% firm-clustered interval", ylab = "", main = treatment
    )
    grid(nx = NULL, ny = NA, col = "#E9ECEF", lty = 1)
    abline(v = 0, col = "#495057", lty = 2, lwd = 1.6)
    segments(panel$conf_low_95, positions, panel$conf_high_95, positions,
             col = colors, lwd = 2.2)
    points(panel$estimate, positions, pch = symbols, bg = "white", col = colors, lwd = 2, cex = 1.05)
    axis(2, at = positions, labels = panel$specification_label, las = 1, cex.axis = 0.78, tick = FALSE)
    primary <- panel[panel$specification_id == "primary", , drop = FALSE]
    mtext(
      paste0("Primary = ", formatC(primary$estimate, format = "f", digits = 3),
             " (p = ", formatC(primary$p_value, format = "f", digits = 3), ")"),
      side = 3, line = 0.35, cex = 0.78, col = "#5C6770"
    )
    box(col = "#ADB5BD")
  }
  mtext("DID robustness and placebo estimates", outer = TRUE, side = 3,
        line = 1.2, cex = 1.35, font = 2)

  manifest <- data.frame(
    figure_id = "Figure 7",
    analytical_question = "How stable are the preferred DID estimates across treatment, sample, outcome, control, and placebo choices?",
    chart_family = "Uncertainty and benchmark",
    chart_type = "three-panel horizontal coefficient plot",
    estimates = nrow(data),
    interval = "95% firm-clustered confidence interval",
    palette_policy = "blue robustness estimates; orange primary estimate; neutral zero reference",
    source_sha256 = config$expected_source_sha256,
    output_file = basename(path),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(manifest, file.path(config$paths$figures_dir, "robustness_figure_manifest.csv"))
  path
}

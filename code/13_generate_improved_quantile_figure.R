# Draw the three improved panel-quantile specifications in one faceted figure.

generate_improved_quantile_figure <- function(quantile_result, config) {
  data <- quantile_result$coefficients
  treatments <- unique(data$treatment)
  y_range <- range(c(data$conf_low_95, data$conf_high_95, 0), na.rm = TRUE)
  padding <- diff(y_range) * 0.08
  y_limits <- y_range + c(-padding, padding)
  path <- file.path(config$paths$figures_dir, "figure_08_improved_panel_quantiles.png")

  png(path, width = 1900, height = 760, res = 150, bg = "white")
  old_parameters <- par(
    mfrow = c(1, 3), mar = c(4.8, 4.5, 4.3, 1.2), oma = c(0, 0, 3.2, 0),
    family = "sans", col.axis = "#343A40", col.lab = "#212529", fg = "#343A40", las = 1
  )
  on.exit({par(old_parameters); dev.off()}, add = TRUE)

  for (treatment in treatments) {
    panel <- data[data$treatment == treatment, , drop = FALSE]
    plot(
      panel$quantile, panel$estimate, type = "n", xlim = c(0.08, 0.92), ylim = y_limits,
      xaxt = "n", xlab = "Conditional quantile", ylab = "DID coefficient", main = treatment
    )
    grid(nx = NA, ny = NULL, col = "#E9ECEF", lty = 1)
    abline(h = 0, col = "#495057", lty = 2, lwd = 1.6)
    segments(panel$quantile, panel$conf_low_95, panel$quantile, panel$conf_high_95,
             col = "#2F5D8A", lwd = 2.1)
    lines(panel$quantile, panel$estimate, col = "#6C8EB3", lwd = 1.3)
    points(panel$quantile, panel$estimate, pch = 21, bg = "white", col = "#2F5D8A", lwd = 2, cex = 1.05)
    axis(1, at = panel$quantile, labels = sprintf("%.1f", panel$quantile), cex.axis = 0.84)
    mtext(
      paste0("n = ", format(unique(panel$observations), big.mark = ","),
             "; min BH p = ", formatC(min(panel$p_value_bh), format = "f", digits = 3)),
      side = 3, line = 0.4, cex = 0.76, col = "#5C6770"
    )
    box(col = "#ADB5BD")
  }
  mtext("Improved panel-quantile DID estimates with year effects", outer = TRUE,
        side = 3, line = 1.1, cex = 1.35, font = 2)

  manifest <- data.frame(
    figure_id = "Figure 8",
    analytical_question = "Do strictly pre-policy DID effects differ across conditional capital-intensity quantiles after controlling for year effects?",
    chart_family = "Uncertainty and benchmark",
    chart_type = "three-panel quantile dot-and-interval plot",
    quantiles = "0.10-0.90 in 0.10 increments",
    interval = "95% rqpd bootstrap interval; 200 replications",
    palette_policy = "single-root blue plus neutral zero reference",
    source_sha256 = config$expected_source_sha256,
    output_file = basename(path),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(manifest, file.path(config$paths$figures_dir, "improved_quantile_figure_manifest.csv"))
  path
}

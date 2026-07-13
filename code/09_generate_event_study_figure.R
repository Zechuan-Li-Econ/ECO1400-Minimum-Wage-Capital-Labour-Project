# Draw a three-panel dot-and-interval event-study figure.

generate_event_study_figure <- function(improved_result, config) {
  data <- improved_result$event_coefficients
  pretrends <- improved_result$pretrend_tests
  observed <- data[!data$reference_year, , drop = FALSE]
  y_range <- range(c(observed$conf_low_95, observed$conf_high_95, 0), na.rm = TRUE)
  padding <- diff(y_range) * 0.08
  y_limits <- y_range + c(-padding, padding)
  treatments <- unique(data$treatment)
  path <- file.path(config$paths$figures_dir, "figure_06_event_study_prepolicy.png")

  png(path, width = 1900, height = 760, res = 150, bg = "white")
  old_parameters <- par(
    mfrow = c(1, 3), mar = c(4.8, 4.5, 4.2, 1.2), oma = c(0, 0, 3.2, 0),
    family = "sans", col.axis = "#343A40", col.lab = "#212529", fg = "#343A40", las = 1
  )
  on.exit({par(old_parameters); dev.off()}, add = TRUE)

  for (treatment in treatments) {
    panel <- data[data$treatment == treatment, , drop = FALSE]
    panel <- panel[order(panel$year), , drop = FALSE]
    plot(
      panel$year, panel$estimate, type = "n", xlim = c(1993.7, 2002.3), ylim = y_limits,
      xaxt = "n", xlab = "Year", ylab = "Treatment-by-year coefficient", main = treatment
    )
    usr <- par("usr")
    rect(1998.5, usr[[3L]], 1999.5, usr[[4L]], col = "#F4E6C8", border = NA)
    grid(nx = NA, ny = NULL, col = "#E9ECEF", lty = 1)
    abline(h = 0, col = "#495057", lty = 2, lwd = 1.5)
    abline(v = 1999.5, col = "#D97706", lty = 3, lwd = 1.7)
    intervals <- panel[!panel$reference_year, , drop = FALSE]
    segments(intervals$year, intervals$conf_low_95, intervals$year, intervals$conf_high_95,
             col = "#2F5D8A", lwd = 2)
    points(intervals$year, intervals$estimate, pch = 21, bg = "white", col = "#2F5D8A", lwd = 2, cex = 1.05)
    points(1998, 0, pch = 18, col = "#495057", cex = 1.25)
    axis(1, at = 1994:2002, labels = 1994:2002, las = 2, cex.axis = 0.82)
    p_value <- pretrends$p_value[pretrends$treatment == treatment]
    mtext(paste0("Pre-trend joint test p = ", formatC(p_value, digits = 3, format = "f")),
          side = 3, line = 0.45, cex = 0.78, col = "#5C6770")
    box(col = "#ADB5BD")
  }
  mtext("Event-study estimates using strictly pre-policy treatment exposure", outer = TRUE,
        side = 3, line = 1.1, cex = 1.35, font = 2)

  manifest <- data.frame(
    figure_id = "Figure 6",
    analytical_question = "Do treated and comparison firms show differential pre-policy trends or post-policy changes?",
    chart_family = "Uncertainty and benchmark",
    chart_type = "three-panel dot-and-interval event study",
    reference_year = 1998L,
    transition_year = 1999L,
    interval = "95% firm-clustered confidence interval",
    palette_policy = "single-root blue; orange transition marker; neutrals",
    source_sha256 = config$expected_source_sha256,
    output_file = basename(path),
    stringsAsFactors = FALSE
  )
  write_csv_reproducible(manifest, file.path(config$paths$figures_dir, "event_study_figure_manifest.csv"))
  path
}

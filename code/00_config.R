# Shared configuration and utility functions for the ECO1400 improved project.

abort_pipeline <- function(message) {
  stop(message, call. = FALSE)
}

assert_pipeline <- function(condition, message) {
  if (!isTRUE(condition)) abort_pipeline(message)
  invisible(TRUE)
}

normalize_existing_path <- function(path) {
  normalizePath(path, winslash = "/", mustWork = TRUE)
}

ensure_directory <- function(path) {
  if (!dir.exists(path)) {
    ok <- dir.create(path, recursive = TRUE, showWarnings = FALSE)
    assert_pipeline(ok || dir.exists(path), paste("Could not create directory:", path))
  }
  normalizePath(path, winslash = "/", mustWork = TRUE)
}

project_config <- function(project_root) {
  project_root <- normalize_existing_path(project_root)
  source_dir <- normalize_existing_path(file.path(project_root, ".."))
  private_data_root <- Sys.getenv(
    "ECO1400_PRIVATE_DATA_ROOT",
    unset = file.path(source_dir, "ECO1400_Minimum_Wage_Project_Private_Data")
  )
  private_source <- Sys.getenv(
    "ECO1400_PRIVATE_DATA_FILE",
    unset = file.path(private_data_root, "source", "FAME_cleaned_frozen.csv")
  )
  assert_pipeline(file.exists(private_source), paste(
    "Required private source is missing:", private_source,
    "Set ECO1400_PRIVATE_DATA_FILE or place the frozen FAME CSV in the documented sibling private-data directory."
  ))

  source_columns <- c(
    "regno", "year", "month", "turn", "emp", "renu", "netprofit", "cap",
    "avwage", "ln_avwage", "unionmem", "female", "ptwk", "manuf", "whsle",
    "retail", "hospitality", "bizservices", "id", "pre", "post",
    "caplab_ratio", "ln_caplab", "post2000", "lowwage", "treat_1", "pt99",
    "pt_i", "treat_2", "treat_3", "did1", "did2", "did3"
  )

  paths <- list(
    root = project_root,
    source_dir = source_dir,
    source_csv = normalize_existing_path(private_source),
    processed_dir = ensure_directory(file.path(private_data_root, "processed")),
    validation_dir = ensure_directory(file.path(project_root, "outputs", "validation")),
    tables_dir = ensure_directory(file.path(project_root, "outputs", "tables")),
    figures_dir = ensure_directory(file.path(project_root, "outputs", "figures")),
    model_dir = ensure_directory(file.path(project_root, "outputs", "models")),
    environment_dir = ensure_directory(file.path(project_root, "environment")),
    docs_dir = ensure_directory(file.path(project_root, "docs"))
  )

  list(
    paths = paths,
    expected_source_sha256 = "bdb743e0f0a16caeb58d26eaceda5f30a96d0499e26d0a05b7d213642a1bbf72",
    expected_source_bytes = 2496306,
    expected_rows = 13745L,
    expected_columns = source_columns,
    expected_firms = 2053L,
    expected_years = 1994:2002,
    low_wage_threshold = 12,
    part_time_threshold = 0.30,
    transition_year = 1999L,
    post_start_year = 2000L,
    numeric_tolerance = 1e-8,
    material_relative_tolerance = 1e-6
  )
}

sha256_file <- function(path) {
  path <- normalize_existing_path(path)

  if (requireNamespace("digest", quietly = TRUE)) {
    return(tolower(digest::digest(file = path, algo = "sha256", serialize = FALSE)))
  }

  sha256sum <- Sys.which("sha256sum")
  if (nzchar(sha256sum)) {
    output <- system2(sha256sum, shQuote(path), stdout = TRUE, stderr = TRUE)
    candidate <- sub("[[:space:]].*$", "", output[[1L]])
    if (grepl("^[0-9A-Fa-f]{64}$", candidate)) return(tolower(candidate))
  }

  shasum <- Sys.which("shasum")
  if (nzchar(shasum)) {
    output <- system2(shasum, c("-a", "256", shQuote(path)), stdout = TRUE, stderr = TRUE)
    candidate <- sub("[[:space:]].*$", "", output[[1L]])
    if (grepl("^[0-9A-Fa-f]{64}$", candidate)) return(tolower(candidate))
  }

  certutil <- Sys.which("certutil")
  if (nzchar(certutil)) {
    output <- system2(
      certutil,
      c("-hashfile", shQuote(path), "SHA256"),
      stdout = TRUE,
      stderr = TRUE
    )
    compact <- gsub("[^0-9A-Fa-f]", "", output)
    candidates <- compact[nchar(compact) == 64L]
    if (length(candidates) >= 1L) return(tolower(candidates[[1L]]))
  }

  abort_pipeline(
    paste(
      "No SHA-256 implementation is available.",
      "Install the R package 'digest' or provide sha256sum, shasum, or certutil."
    )
  )
}

write_csv_reproducible <- function(data, path) {
  parent <- ensure_directory(dirname(path))
  path <- file.path(parent, basename(path))
  temporary <- paste0(path, ".tmp")
  write.csv(
    data,
    file = temporary,
    row.names = FALSE,
    na = "",
    fileEncoding = "UTF-8",
    quote = TRUE
  )
  if (file.exists(path)) file.remove(path)
  ok <- file.rename(temporary, path)
  assert_pipeline(ok, paste("Could not finalize output file:", path))
  invisible(normalizePath(path, winslash = "/", mustWork = TRUE))
}

numeric_equal <- function(actual, expected, tolerance) {
  both_missing <- is.na(actual) & is.na(expected)
  both_observed <- !is.na(actual) & !is.na(expected)
  close <- rep(FALSE, length(actual))
  close[both_observed] <- abs(actual[both_observed] - expected[both_observed]) <=
    tolerance * pmax(1, abs(expected[both_observed]))
  both_missing | close
}

first_firm_value <- function(values, firms) {
  result <- tapply(values, firms, function(x) {
    observed <- unique(x[!is.na(x)])
    if (length(observed) == 0L) return(NA_real_)
    observed[[1L]]
  })
  result
}

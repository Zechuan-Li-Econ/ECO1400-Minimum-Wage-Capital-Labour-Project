# Source verification and deterministic import.

import_and_validate_source <- function(config) {
  source_path <- config$paths$source_csv
  source_info <- file.info(source_path)
  actual_hash <- sha256_file(source_path)

  verification <- data.frame(
    source_file = basename(source_path),
    expected_sha256 = config$expected_source_sha256,
    actual_sha256 = actual_hash,
    hash_match = identical(actual_hash, config$expected_source_sha256),
    expected_bytes = config$expected_source_bytes,
    actual_bytes = as.numeric(source_info$size),
    size_match = as.numeric(source_info$size) == config$expected_source_bytes,
    stringsAsFactors = FALSE
  )

  write_csv_reproducible(
    verification,
    file.path(config$paths$validation_dir, "source_verification.csv")
  )

  assert_pipeline(verification$hash_match, "Source SHA-256 does not match the frozen manifest.")
  assert_pipeline(verification$size_match, "Source file size does not match the frozen manifest.")

  header <- names(read.csv(
    source_path,
    nrows = 0L,
    check.names = FALSE,
    fileEncoding = "UTF-8"
  ))
  column_classes <- rep(NA_character_, length(header))
  names(column_classes) <- header
  column_classes[c("regno", "id")] <- "character"

  data <- read.csv(
    source_path,
    check.names = FALSE,
    stringsAsFactors = FALSE,
    na.strings = c("", "NA"),
    colClasses = column_classes,
    fileEncoding = "UTF-8"
  )

  assert_pipeline(
    identical(names(data), config$expected_columns),
    "Source columns or column order differ from the frozen 33-column schema."
  )
  assert_pipeline(nrow(data) == config$expected_rows, "Unexpected source row count.")
  assert_pipeline(length(unique(data$regno)) == config$expected_firms, "Unexpected firm count.")
  assert_pipeline(
    identical(sort(unique(data$year)), config$expected_years),
    "Unexpected source year coverage."
  )
  assert_pipeline(!anyNA(data$regno), "Firm registration number contains missing values.")
  assert_pipeline(!anyNA(data$year), "Year contains missing values.")

  list(data = data, verification = verification)
}

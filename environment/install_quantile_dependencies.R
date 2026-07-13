# Install exact panel-quantile dependencies into an isolated project library.
# Run once with: Rscript environment/install_quantile_dependencies.R

arguments <- commandArgs(trailingOnly = FALSE)
file_argument <- grep("^--file=", arguments, value = TRUE)
if (length(file_argument) != 1L) stop("Execute this file with Rscript.", call. = FALSE)
script_path <- sub("^--file=", "", file_argument[[1L]])
project_root <- normalizePath(file.path(dirname(script_path), ".."), winslash = "/", mustWork = TRUE)
source(file.path(project_root, "code", "00_config.R"), encoding = "UTF-8")

library_path <- file.path(project_root, "environment", "R-library")
dir.create(library_path, recursive = TRUE, showWarnings = FALSE)
library_path <- normalizePath(library_path, winslash = "/", mustWork = TRUE)
.libPaths(c(library_path, .libPaths()))

locked <- data.frame(
  package = c("SparseM", "MatrixModels", "Formula", "quantreg", "rqpd"),
  archive_version = c("1.84-2", "0.5-4", "1.2-5", "6.1", "0.6"),
  normalized_version = c("1.84.2", "0.5.4", "1.2.5", "6.1", "0.6"),
  filename = c("SparseM_1.84-2.tar.gz", "MatrixModels_0.5-4.tar.gz",
               "Formula_1.2-5.tar.gz", "quantreg_6.1.tar.gz", "rqpd_0.6.tar.gz"),
  sha256 = c(
    "2580fdbb8679e76c92b9f0c5bd9bb503c4cb6a750ef6ae96595441690ce98665",
    "f57af9e0a35a3fea77790e46846482c6c7de0d0ea1996a995a5924f2d41cf33c",
    "86254674600d64e18b65d52f42d7ebfc217c8e1945cb63ac06da22cbf04d355c",
    "f42292c5ab25a15f39295b93391deafef192fe09eefde563399a64eba7e0169a",
    "445655d18da37773d321990a0bf17a42f1bad438674e5bad90788b699ead3886"
  ),
  stringsAsFactors = FALSE
)

download_locked_source <- function(package, filename, expected_sha256) {
  if (identical(package, "rqpd")) {
    urls <- paste0("https://R-Forge.R-project.org/src/contrib/", filename)
  } else {
    urls <- c(
      paste0("https://cran.r-project.org/src/contrib/", filename),
      paste0("https://cran.r-project.org/src/contrib/Archive/", package, "/", filename)
    )
  }
  for (url in urls) {
    archive <- tempfile(fileext = ".tar.gz")
    status <- tryCatch({
      suppressWarnings(download.file(url, archive, mode = "wb", quiet = FALSE))
      0L
    }, error = function(error) 1L)
    if (identical(status, 0L) && file.exists(archive)) {
      actual_sha256 <- sha256_file(archive)
      if (!identical(actual_sha256, expected_sha256)) {
        unlink(archive)
        stop("Checksum mismatch for ", package, " from ", url, call. = FALSE)
      }
      attr(archive, "source_url") <- url
      return(archive)
    }
    unlink(archive)
  }
  stop("Could not download locked source for ", package, call. = FALSE)
}

installed_sources <- character(nrow(locked))
for (index in seq_len(nrow(locked))) {
  row <- locked[index, ]
  archive <- download_locked_source(row$package, row$filename, row$sha256)
  installed_sources[[index]] <- attr(archive, "source_url")
  on.exit(unlink(archive), add = TRUE)
  install.packages(archive, lib = library_path, repos = NULL, type = "source", dependencies = FALSE)
  assert_pipeline(
    nzchar(find.package(row$package, lib.loc = library_path, quiet = TRUE)),
    paste("Package was not installed in the isolated library:", row$package)
  )
  actual_version <- packageDescription(row$package, lib.loc = library_path)$Version
  assert_pipeline(
    isTRUE(package_version(actual_version) == package_version(row$normalized_version)),
    paste("Installed version mismatch for", row$package, "expected", row$normalized_version,
          "found", actual_version)
  )
  unlink(archive)
}

write.csv(
  data.frame(
    package = locked$package,
    version = locked$normalized_version,
    source = installed_sources,
    sha256 = locked$sha256,
    stringsAsFactors = FALSE
  ),
  file.path(project_root, "environment", "quantile_package_versions.csv"),
  row.names = FALSE,
  quote = TRUE
)
message("Panel-quantile dependencies verified in isolated library: ", library_path)

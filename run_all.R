# Reproducible project entry point.

arguments <- commandArgs(trailingOnly = FALSE)
file_argument <- grep("^--file=", arguments, value = TRUE)
if (length(file_argument) != 1L) {
  stop("run_all.R must be executed with Rscript.", call. = FALSE)
}
script_path <- sub("^--file=", "", file_argument[[1L]])
project_root <- normalizePath(dirname(script_path), winslash = "/", mustWork = TRUE)
options(eco1400.project_root = project_root)

if (getRversion() < "4.3.0") {
  stop("R 4.3.0 or newer is required.", call. = FALSE)
}

source(file.path(project_root, "code", "00_config.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "01_import_and_validate.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "02_clean_and_construct_variables.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "03_generate_validation_outputs.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "04_replicate_baseline_models.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "05_generate_replication_figures.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "07_construct_prepolicy_exposures.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "08_estimate_improved_did_event_study.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "09_generate_event_study_figure.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "10_run_robustness_checks.R"), encoding = "UTF-8")
source(file.path(project_root, "code", "11_generate_robustness_figure.R"), encoding = "UTF-8")
source(file.path(project_root, "tests", "test_data_integrity.R"), encoding = "UTF-8")
source(file.path(project_root, "tests", "test_replication_results.R"), encoding = "UTF-8")
source(file.path(project_root, "tests", "test_improved_did.R"), encoding = "UTF-8")
source(file.path(project_root, "tests", "test_robustness_results.R"), encoding = "UTF-8")

config <- project_config(project_root)

message("[1/14] Verifying and importing the frozen source...")
import_result <- import_and_validate_source(config)

message("[2/14] Correcting treatment coding and constructing audit fields...")
cleaning_result <- clean_and_construct_variables(import_result$data, config)

message("[3/14] Generating validation outputs...")
validation_result <- generate_validation_outputs(cleaning_result$data, config, cleaning_result)

message("[4/14] Running automated integrity tests...")
test_results <- run_integrity_tests(cleaning_result$data, config)

message("[5/14] Replicating historical baseline models...")
replication_result <- replicate_baseline_models(cleaning_result$data, config)

message("[6/14] Generating historical descriptive figures...")
figure_result <- generate_replication_figures(cleaning_result$data, config)

message("[7/14] Constructing strictly pre-policy treatment exposures...")
exposure_result <- construct_prepolicy_exposures(cleaning_result$data, config)

message("[8/14] Estimating improved DID and event-study models...")
improved_result <- estimate_improved_did_event_study(exposure_result$data, config)

message("[9/14] Generating the event-study figure...")
event_figure_path <- generate_event_study_figure(improved_result, config)

message("[10/14] Running robustness and placebo specifications...")
robustness_result <- run_robustness_checks(exposure_result$data, improved_result, config)

message("[11/14] Generating the robustness figure...")
robustness_figure_path <- generate_robustness_figure(robustness_result, config)

message("[12/14] Running model acceptance tests...")
replication_tests <- run_replication_tests(replication_result, config)
improved_tests <- run_improved_did_tests(exposure_result, improved_result, config)
robustness_tests <- run_robustness_tests(robustness_result, improved_result, config)

message("[13/14] Verifying public outputs contain no firm identifiers...")
public_csv <- list.files(file.path(config$paths$root, "outputs"), pattern = "[.]csv$", recursive = TRUE, full.names = TRUE)
public_headers <- vapply(public_csv, function(path) readLines(path, n = 1L, warn = FALSE), character(1L))
assert_pipeline(!any(grepl('(^|,)("?regno"?|"?id"?)(,|$)', public_headers)),
                "A public CSV contains a firm identifier column.")

message("[14/14] Recording the execution environment...")
session_output <- capture.output(sessionInfo())
writeLines(
  session_output,
  file.path(config$paths$environment_dir, "session_info.txt"),
  useBytes = TRUE
)

message("Data pipeline completed successfully.")
message("Corrected data: ", cleaning_result$processed_path)
message("Validation summary: ", validation_result$summary_path)
message("Tests passed: ", sum(test_results$status == "PASS"), "/", nrow(test_results))
message("Replication benchmarks passed: ", sum(replication_result$comparison$status == "PASS"), "/", nrow(replication_result$comparison))
message("Replication tests passed: ", sum(replication_tests$status == "PASS"), "/", nrow(replication_tests))
message("Improved DID tests passed: ", sum(improved_tests$status == "PASS"), "/", nrow(improved_tests))
message("Robustness tests passed: ", sum(robustness_tests$status == "PASS"), "/", nrow(robustness_tests))
message("Event-study figure: ", event_figure_path)
message("Robustness figure: ", robustness_figure_path)

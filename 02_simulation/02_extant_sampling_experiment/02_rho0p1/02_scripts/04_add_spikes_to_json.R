if (!require(rjson, quietly = TRUE)) install.packages("rjson")
library(rjson)

args <- commandArgs(trailingOnly = TRUE)

# Default values
NSIMS <- 100
REP_DIR <- "01_data/03_simulated-sequences"

# Model configurations
models <- list(
  "RLX"   = list(useSpikeModel = FALSE, useRelaxedClock = TRUE),
  "RLX+S" = list(useSpikeModel = TRUE,  useRelaxedClock = TRUE),
  "STR+S" = list(useSpikeModel = TRUE,  useRelaxedClock = FALSE)
)

# ---- Process Simulations ----
for (simnum in 1:NSIMS) {
  
  rep_suffix <- sprintf("%03d", simnum)
  f <- paste0(REP_DIR, "/rep_", rep_suffix)
  
  cat(paste("Processing:", f, "\n"))
  
  # Read inputs
  json_path <- paste0(f, "/beast2_input_rep_", rep_suffix, ".json")
  log_path  <- paste0(f, "/simulated_spikes_branch_rates_rep_", rep_suffix, ".log")

    if (!file.exists(json_path) || !file.exists(log_path)) {
      cat(paste("  Missing input files in", f, ", skipping...\n"))
      next
    }
  
  JSON <- fromJSON(file = json_path)
  spikes_df <- read.table(log_path, header = TRUE, sep = "\t")
  
  # Extract features
  spikes <- spikes_df[, grepl("^spikes", names(spikes_df))]
  branchRates <- spikes_df[, grepl("^branchRates", names(spikes_df))]
  
  JSON[["branchRates"]] <- paste(branchRates, collapse = " ")
  JSON[["spikes"]] <- paste(spikes, collapse = " ")
  
  # Update base JSON file
  write(toJSON(JSON, indent = 1), json_path)
  
  # ---- Create Model Subfolders & Json Variants ----
  for (mod_name in names(models)) {
    # 1. Create subfolder inside rep folder (e.g., f/sim_mod_RLX)
    subfolder_path <- paste0(f, "/sim_mod_", mod_name)
    if (!dir.exists(subfolder_path)) {
      dir.create(subfolder_path, recursive = TRUE)
    }
    
    # 2. Prepare model-specific JSON copy
    mod_json <- JSON
    mod_json[["useSpikeModel"]]    <- models[[mod_name]]$useSpikeModel
    mod_json[["useRelaxedClock"]] <- models[[mod_name]]$useRelaxedClock
    
    # 3. Write modified JSON with model appendix in filename
    mod_json_path <- paste0(subfolder_path, "/beast2_input_rep_", rep_suffix, "_", mod_name, ".json")
    write(toJSON(mod_json, indent = 1), mod_json_path)
  }
}
if (!require(rjson, quietly = TRUE)) install.packages("rjson")
library(rjson)

args <- commandArgs(trailingOnly = TRUE)

# Default values
NSIMS <- 100
REP_DIR <- "01_data/03_simulated-sequences"
MODELS <- c("RLX", "RLX+S", "STR+S")

# ---- Process Simulations ----
for (simnum in 1:NSIMS) {
  
  rep_suffix <- sprintf("%03d", simnum)
  f <- paste0(REP_DIR, "/rep_", rep_suffix)
  
  cat(paste("Processing replicate:", f, "\n"))
  
  # Inner loop: Process each sim_mod subfolder
  for (mod in MODELS) {
    mod_dir <- paste0(f, "/sim_mod_", mod)
    
    if (!dir.exists(mod_dir)) {
      cat(paste("  Directory", mod_dir, "not found, skipping...\n"))
      next
    }
    
    # 1. Paths for model-specific JSON and sequence XML
    json_path <- paste0(mod_dir, "/beast2_input_rep_", rep_suffix, "_", mod, ".json")
    seq_file  <- paste0(mod_dir, "/simulated_sequences_rep_", rep_suffix, "_", mod, ".xml")
    
    if (!file.exists(json_path) || !file.exists(seq_file)) {
      cat(paste("  Missing input files in", mod_dir, ", skipping...\n"))
      next
    }
    
    # 2. Read existing JSON
    JSON <- fromJSON(file = json_path)
    
    # 3. Parse sequences from model XML
    xml <- readLines(seq_file)
    xml <- gsub('"', "'", xml)
    sequences <- xml[grep("<sequence id", xml)]
    sequences <- sequences[grep("taxon[=]'", sequences)]
    sequences <- sequences[(length(sequences)/2 + 1):length(sequences)]
    sequences <- gsub("id[=].+spec", "spec", sequences)
    
    # 4. Attach seqData to JSON
    JSON[["seqData"]] <- paste(sequences, collapse = "\n")
    
    # 5. Overwrite model-specific JSON file
    JSON_str <- toJSON(JSON, indent = 1)
    write(JSON_str, json_path)
  }
}
if (!require(rjson , quietly = TRUE)) install.packages("rjson")
if (!require(ape , quietly = TRUE)) install.packages("ape")
library(rjson)
library(ape)

# ---- Parse Named Command-Line Arguments ----
args <- commandArgs(trailingOnly = TRUE)

# Default values
NSIMS <- 100
LOG_FILE <- "01_data/02_simulated-trees/truth_parameters_added_tree_statistics.log"
TREE_FILE <- "01_data/02_simulated-trees/truth_trees.tre"
OUT_FILE <- "01_data/03_simulated-sequences"

# Validation check
if (!file.exists(LOG_FILE)) stop(paste("Log file not found:", LOG_FILE))
if (!file.exists(TREE_FILE)) stop(paste("Trees file not found:", TREE_FILE))
if (!dir.exists(OUT_FILE)) {
  dir.create(OUT_FILE, recursive = TRUE)
  cat(sprintf("Created output directory: %s\n", OUT_FILE))
}

# ---- Define helper functions ----
getTrees = function(fileName) {
  file.in = readLines(fileName, warn = FALSE)
  trees = file.in[grep("tree STATE_", file.in)]
  trees = gsub(".+[=] ", "", trees)
  trees
}

# ---- Read Data ----
truth.df = read.table(LOG_FILE, header=TRUE, sep="\t")
species.trees = getTrees(TREE_FILE)

include = seq(from = 1, to = nrow(truth.df), length.out = NSIMS)
include = floor(include)

# ---- Process Simulations ----
for (simnum in 1:NSIMS) {
  rownum = include[simnum]
  f <- paste0(OUT_FILE, "/rep_", sprintf("%03d", simnum))
  cat(paste(f, "\n"))
  dir.create(f, showWarnings = FALSE)

  JSON = list()
  sub.df = truth.df[rownum,]

  for (x in colnames(sub.df)) {
    # if (grepl("nstubs", x) || grepl("ntaxa", x) || grepl("nancestor", x)) next
    JSON[[x]] = sub.df[, x]
  }

  tree_string <- species.trees[rownum]

  # Modify tip labels based on tip age
  tree_obj <- read.tree(text = tree_string)
  node_depths <- node.depth.edgelength(tree_obj)
  tip_depths <- node_depths[1:Ntip(tree_obj)]
  tip_ages <- max(tip_depths) - tip_depths
  is_zero <- abs(tip_ages) < 1e-12
  tree_obj$tip.label[is_zero]  <- paste0("rhoSample_", tree_obj$tip.label[is_zero])
  tree_obj$tip.label[!is_zero] <- paste0("psiSample_", tree_obj$tip.label[!is_zero])
  
  tree_string_updated <- write.tree(tree_obj, digits = 16)

  JSON[["tree"]] = gsub("&", "&amp;", tree_string_updated)
  write(JSON[["tree"]], paste0(f, "/simulated_tree_rep_", sprintf("%03d", simnum), ".tre"))

  # Extract tip labels
  JSON[["taxonRange"]] <- paste0(tree_obj$tip.label, collapse = ",")
  JSON[["nBranches"]] <- Nedge(tree_obj) + 1 # +1 for root branch

  JSON_str = as.character(rjson::toJSON(JSON, indent = 1))
  write(JSON_str, paste0(f, "/beast2_input_", "rep_", sprintf("%03d", simnum), ".json"))

}

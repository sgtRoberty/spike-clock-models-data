#!/usr/bin/env Rscript

# Load libraries
suppressPackageStartupMessages({
  library(FossilSim)
  library(ape)
})

# ---- Parse Named Command-Line Arguments ----
args <- commandArgs(trailingOnly = TRUE)

# Default values
NTAXA <- 30
NFOSSIL <- 0
SEED <- 42

# Helper function to extract named args
get_arg_value <- function(name, default) {
  flag <- paste0("--", name)
  if (flag %in% args) {
    idx <- match(flag, args)
    return(args[idx + 1])
  } else {
    return(default)
  }
}

# Parse named arguments
NTAXA <- as.integer(get_arg_value("ntaxa", NTAXA))
NFOSSIL <- as.integer(get_arg_value("nfossil", NFOSSIL))
SEED <- as.integer(get_arg_value("seed", SEED))

cat(sprintf("Using ntaxa = %s, nfossil = %s, seed = %s\n", NTAXA, NFOSSIL, SEED))

# Load truth data
truth_df <- read.table("01_data/01_simulated-parameters/truth_parameters.log", header = TRUE, sep = "\t")

# Initialize tree string lists
n <- nrow(truth_df)
# n <- 100
unannotated_incomplete_trees <- character(n)

# Initialize vector to store total stubs per tree
num_taxa_vec <- numeric(n)
num_sa_vec <- numeric(n)
root_age_vec <- numeric(n)
origin_time_vec <- numeric(n)
tree_length_vec <- numeric(n)

# Main loop to simulate and annotate trees
for (i in 1:n) {

  set.seed(SEED + i)

  # Extract parameters
  lambda <- truth_df[i, "lambda"]
  mu <- truth_df[i, "mu"]
  psi <- 0 # Fixed no fossil sampling
  rho <- 0.01 # Fixed 1% extant sampling

  max_tips <- 150
  min_tips <- NTAXA + NFOSSIL
  try <- 0

  cat("Simulating tree", i, "\n")
  cat(sprintf("Using lambda = %.4f, mu = %.4f, psi = %.4f, rho = %.4f\n", lambda, mu, psi, rho))

  while (TRUE) {
    try <- try + 1

    inc_tree <- sim.fbd.taxa(
    n = NTAXA,
    numbsim = 1,
    lambda = lambda,
    mu = mu,
    psi = psi,
    frac = rho,
    complete = FALSE
    )[[1]]

    ntips <- Ntip(inc_tree)

    if (ntips >= min_tips && ntips <= max_tips) {
      cat("  Accepted after", try, "tries (", ntips, "tips )\n")
      break
    } else {
      # Provide specific feedback on why it failed
      reason <- ifelse(ntips < min_tips, "too few", "too many")
      limit <- ifelse(ntips < min_tips, min_tips, max_tips)
    
      cat("  Try", try, "failed:", ntips, "tips is", reason, 
          "(limit:", limit, ") — simulating again...\n")
    }
  }

  # Store number of taxa, origin time, root age
  num_taxa_vec[i] <- ntips
  is_tip_edge <- inc_tree$edge[, 2] <= Ntip(inc_tree)
  num_sa_vec[i] <- sum(inc_tree$edge.length[is_tip_edge] == 0)
  root_age_vec[i] <- max(node.depth.edgelength(inc_tree))
  origin_time_vec[i] <- root_age_vec[i] + inc_tree$root.edge
  tree_length_vec[i] <- sum(inc_tree$edge.length)
  # Store trees
  unannotated_incomplete_trees[i] <- paste0("tree STATE_", i - 1, " = ", write.tree(inc_tree, digits = 16))

}

# Write NEXUS-formatted files
write_nexus_file <- function(filename, trees) {
  # Write header and Begin trees block (overwrite file)
  cat("#NEXUS\n\nBegin trees;\n", file = filename)
  
  # Open connection in append mode
  con <- file(filename, open = "a")
  writeLines(trees, con = con)
  close(con)
  
  # Append closing 'End;' line
  cat("End;\n", file = filename, append = TRUE)
}

write_nexus_file("01_data/02_simulated-trees/truth_trees.tre", unannotated_incomplete_trees)

# Update and save truth_param.log
truth_df$nTaxa <- num_taxa_vec
truth_df$nSampledAncestors <- num_sa_vec
truth_df$originTime <- origin_time_vec
truth_df$tree.height <- root_age_vec
truth_df$tree.treeLength <- tree_length_vec
write.table(truth_df, file = "01_data/02_simulated-trees/truth_parameters_added_tree_statistics.log", sep = "\t", quote = FALSE, row.names = FALSE)
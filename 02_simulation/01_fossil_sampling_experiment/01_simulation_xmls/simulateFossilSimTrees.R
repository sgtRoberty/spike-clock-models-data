#!/usr/bin/env Rscript

# Load libraries
suppressPackageStartupMessages({
  library(FossilSim)
  library(ape)
})

# ---- Parse Named Command-Line Arguments ----
args <- commandArgs(trailingOnly = TRUE)

# Default values
NTAXA <- 50
NFOSSIL <- 0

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

cat(sprintf("Using ntaxa = %s, nfossil = %s\n", NTAXA, NFOSSIL))

# Load truth data
truth.df <- read.table("truth_param.log", header = TRUE, sep = "\t")

# Initialize tree string lists
n <- nrow(truth.df)
# annotated_complete_trees <- character(n)
annotated_incomplete_trees <- character(n)
# unannotated_complete_trees <- character(n)
unannotated_incomplete_trees <- character(n)

annotate_tree_newick <- function(tree, tree_index, lambda, mu, psi, rho, clockRate, clockSD, spikeMean, spikeShape) {
  node_heights <- node.depth.edgelength(tree)
  tree_height <- max(node_heights)
  origin_time <- tree_height + tree$root.edge
  parents <- tree$edge[, 1]
  children <- tree$edge[, 2]
  edge_lengths <- tree$edge.length
  num_edges <- nrow(tree$edge)

  c_1 <- abs(sqrt((lambda - mu - psi)^2 + 4 * lambda * psi))
  c_2 <- -(lambda - mu - 2 * lambda * rho - psi) / c_1

  branches_df <- data.frame(
    edge_index = 1:num_edges,
    parent = parents,
    child = children,
    origin_MYA = tree_height - node_heights[parents],
    end_MYA = tree_height - node_heights[children],
    length = edge_lengths
  )

  # Add root edge if it exists
  has_root_edge <- !is.null(tree$root.edge)
  if (has_root_edge) {
    root_node <- Ntip(tree) + 1
    root_branch <- data.frame(
      edge_index = NA,
      parent = NA,
      child = root_node,
      origin_MYA = origin_time,
      end_MYA = tree_height,
      length = tree$root.edge
    )
    branches_df <- rbind(branches_df, root_branch)
  }

  delta_t <- with(branches_df, origin_MYA - end_MYA)
  numerator <- with(branches_df, (c_2 - 1) * exp(-c_1 * end_MYA) - (1 + c_2))
  denominator <- with(branches_df, (c_2 - 1) * exp(-c_1 * origin_MYA) - (1 + c_2))
  term1 <- delta_t * (lambda + mu + psi - c_1)
  term2 <- 2 * log(numerator / denominator)
  branches_df$expected_num_stubs <- term1 + term2
  if (has_root_edge) {
    branches_df$expected_num_stubs[nrow(branches_df)] <- 0
  }

  branches_df$num_stubs <- rpois(nrow(branches_df), lambda = branches_df$expected_num_stubs)
  if (has_root_edge) {
    branches_df$num_stubs[nrow(branches_df)] <- 0
  }

  branches_df$rel_clock_rate <- rlnorm(nrow(branches_df), meanlog = -(clockSD)^2 / 2, sdlog = clockSD)
  # branches_df$abs_clock_rate <- branches_df$rel_clock_rate * clockRate
  # branches_df$rel_spike_size <- rgamma(nrow(branches_df), shape = (branches_df$num_stubs + 1) * spikeShape, scale = 1 / spikeShape)
  # branches_df$abs_spike_size <- branches_df$rel_spike_size * spikeMean

  # Determine shape parameter for each branch based on parent's other branches
  shape_param <- numeric(nrow(branches_df))
  for (i in seq_len(nrow(branches_df))) {
    parent_i <- branches_df$parent[i]
    # Find all branches with the same parent (siblings, including self)
    sibling_rows <- which(branches_df$parent == parent_i)
    # Exclude self
    sibling_rows <- sibling_rows[sibling_rows != i]
    # Check if any sibling has length 0
    has_zero_length_sibling <- any(branches_df$length[sibling_rows] == 0)
    if (has_zero_length_sibling) {
      shape_param[i] <- (branches_df$num_stubs[i] + 0) * spikeShape
    } else {
      shape_param[i] <- (branches_df$num_stubs[i] + 1) * spikeShape
    }
  }

  branches_df$rel_spike_size <- rgamma(nrow(branches_df), shape = shape_param, scale = 1 / spikeShape)

  build_newick <- function(node) {
    children <- which(parents == node)
    if (length(children) == 0) {
      tip_age <- tree_height - node_heights[node]

      if (tip_age < 1e-12) {
        label <- paste0("rhoSample_", tree$tip.label[node])
      } else {
        label <- paste0("psiSample_", tree$tip.label[node])
      }
    } else {
      subtrees <- sapply(tree$edge[which(tree$edge[, 1] == node), 2], build_newick)
      label <- paste0("(", paste(subtrees, collapse = ","), ")")
    }
  
    # Root node number
    root_node <- Ntip(tree) + 1
  
    if (node == root_node && has_root_edge) {
      ann <- branches_df[nrow(branches_df), ]
      annotation <- sprintf("[&nstubs.branch=0.0,branchRates=%.16f,spikes=%.16f,expected.nstubs.branch=%.16f]",
                            ann$rel_clock_rate, ann$rel_spike_size, ann$expected_num_stubs)
      return(sprintf("%s%s:%.16f", label, annotation, ann$length))
    } else {
      edge_row <- which(tree$edge[, 2] == node)
      ann <- branches_df[edge_row, ]
      # Force spikes to 0 if edge length is 0
      spikes_value <- ifelse(ann$length == 0, 0.0, ann$rel_spike_size)
      annotation <- sprintf("[&nstubs.branch=%.1f,branchRates=%.16f,spikes=%.16f,expected.nstubs.branch=%.16f]",
                            ann$num_stubs, ann$rel_clock_rate, spikes_value, ann$expected_num_stubs)
      return(sprintf("%s%s:%.16f", label, annotation, ann$length))
    }
  }

  root_node <- Ntip(tree) + 1

  total_stubs <- sum(branches_df$num_stubs)
  return(list(
  newick = paste0(build_newick(root_node), ";"),
  total_stubs = total_stubs
  ))

}

# Initialize vector to store total stubs per tree
total_stubs_vec <- numeric(n)
num_taxa_vec <- numeric(n)
num_sa_vec <- numeric(n)
root_age_vec <- numeric(n)
origin_time_vec <- numeric(n)

# Main loop to simulate and annotate trees
for (i in 1:n) {
  # Extract parameters
  lambda <- truth.df[i, "lambda"]
  mu <- truth.df[i, "mu"]
  psi <- truth.df[i, "psi"]
  rho <- truth.df[i, "rhoSampling"]
  clockRate <- truth.df[i, "clockMean"]
  clockSD <- truth.df[i, "clockSD"]
  spikeMean <- truth.df[i, "spikeMean"]
  spikeShape <- truth.df[i, "spikeShape"]

  # mu <- lambda / r0
  # psi <- sampl_prop * mu / (1 - sampl_prop)

  max_tips <- 150
  min_tips <- NTAXA + NFOSSIL
  try <- 0

  cat("Simulating tree", i, "\n")
  cat(sprintf("Using lambda = %.4f, mu = %.4f, psi = %.4f, rho = %.4f\n", lambda, mu, psi, rho))
  # set.seed(i)
  # inc_tree <- sim.fbd.taxa(n = 20, numbsim = 1, lambda = lambda, mu = mu, psi = psi, frac = rho, complete = FALSE)[[1]]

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

  # set.seed(i)
  # comp_tree <- sim.fbd.taxa(n = 20, numbsim = 1, lambda = lambda, mu = mu, psi = psi, frac = rho, complete = TRUE)[[1]]

  # Annotate incomplete tree
  annotated_incomplete_results <- annotate_tree_newick(inc_tree, i - 1, lambda, mu, psi, rho, clockRate, clockSD, spikeMean, spikeShape)

  # Store total stubs, number of taxa, origin time, root age
  total_stubs_vec[i] <- annotated_incomplete_results$total_stubs
  num_taxa_vec[i] <- ntips
  is_tip_edge <- inc_tree$edge[, 2] <= Ntip(inc_tree)
  num_sa_vec[i] <- sum(inc_tree$edge.length[is_tip_edge] == 0)
  root_age_vec[i] <- max(node.depth.edgelength(inc_tree))
  origin_time_vec[i] <- root_age_vec[i] + inc_tree$root.edge

  # Store annotated trees
  annotated_incomplete_trees[i] <- paste0("tree STATE_", i - 1, " = ", annotated_incomplete_results$newick)
  # annotated_complete_trees[i] <- paste0("tree STATE_", i - 1, " = ", annotate_tree_newick(comp_tree, i - 1, lambda, mu, psi, rho, clockRate, clockSD, spikeMean, spikeShape))

  # Store unannotated trees
  unannotated_incomplete_trees[i] <- paste0("tree UNANNOTATED_STATE_", i - 1, " = ", write.tree(inc_tree, digits = 16))
  # unannotated_complete_trees[i] <- paste0("tree UNANNOTATED_STATE_", i - 1, " = ", write.tree(comp_tree))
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

write_nexus_file("truth_annotated.trees", annotated_incomplete_trees)
write_nexus_file("truth.trees", unannotated_incomplete_trees)
# write_nexus_file("fossilsim_fbd.annotated.complete.trees", annotated_complete_trees)
# write_nexus_file("truth_full.trees", unannotated_complete_trees)

# Update and save truth_param.log
truth.df$stubs.nstubs <- total_stubs_vec
truth.df$nTaxa <- num_taxa_vec
truth.df$nSampledAncestors <- num_sa_vec
truth.df$rootAge <- root_age_vec
truth.df$originTime <- origin_time_vec
write.table(truth.df, file = "truth_param.log", sep = "\t", quote = FALSE, row.names = FALSE)

cat("In total,", n, "trees simulated\n")
cat("The mean number of taxa is", mean(truth.df$nTaxa), "(", sd(truth.df$nTaxa), ")\n")
cat("The mean tree age is", mean(truth.df$rootAge), "(", sd(truth.df$rootAge), ")\n")
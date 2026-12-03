#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)

get_arg <- function(flag, default = NULL) {
  idx <- which(args == flag)
  if (length(idx) == 0) return(default)
  if (idx == length(args)) return(default)
  return(args[idx + 1])
}

table_path <- get_arg("--table")
tree_path <- get_arg("--tree")
out_path <- get_arg("--out")
method <- get_arg("--method", "mp")
edge_exponent <- as.numeric(get_arg("--edge-exponent", "0.5"))
check_input <- as.logical(get_arg("--check-input", "FALSE"))

if (is.null(table_path) || is.null(tree_path)) {
  stop("Usage: 15_check_hsp_traits.R --table <tsv> --tree <tre> [--out <tsv>] [--method mp|emp_prob] [--edge-exponent 0.5] [--check-input FALSE]")
}

suppressPackageStartupMessages(library(castor))

tree <- read_tree(file = tree_path, check_label_uniqueness = TRUE)
tree$edge.length[which(tree$edge.length == 0)] <- 1e-5
trait_values <- read.delim(table_path, check.names = FALSE, row.names = 1)

unknown_tips <- which(!tree$tip.label %in% rownames(trait_values))
unknown_df <- as.data.frame(matrix(NA, nrow = length(unknown_tips), ncol = ncol(trait_values)))
rownames(unknown_df) <- tree$tip.label[unknown_tips]
colnames(unknown_df) <- colnames(trait_values)
trait_values <- rbind(trait_values, unknown_df)
trait_values <- trait_values[tree$tip.label, , drop = FALSE]

if (method == "mp" || method == "emp_prob") {
  trait_values <- trait_values + 1
} else {
  stop("Only mp or emp_prob supported in this checker.")
}

fail_cols <- c()
fail_msgs <- c()

for (col in colnames(trait_values)) {
  vec <- trait_values[[col]]
  ok <- tryCatch({
    if (method == "mp") {
      hsp_max_parsimony(
        tree = tree,
        tip_states = vec,
        check_input = check_input,
        transition_costs = "proportional",
        edge_exponent = edge_exponent,
        weight_by_scenarios = TRUE
      )
    } else {
      hsp_empirical_probabilities(
        tree = tree,
        tip_states = vec,
        check_input = check_input
      )
    }
    TRUE
  }, error = function(e) {
    fail_cols <<- c(fail_cols, col)
    fail_msgs <<- c(fail_msgs, e$message)
    FALSE
  })
  if (!ok) {
    next
  }
}

res <- data.frame(trait = fail_cols, error = fail_msgs, stringsAsFactors = FALSE)

cat("failing cols:", nrow(res), "\n")
if (nrow(res) > 0) {
  cat(paste(res$trait, collapse = "\n"), "\n")
}

if (!is.null(out_path)) {
  write.table(res, file = out_path, sep = "\t", quote = FALSE, row.names = FALSE)
}

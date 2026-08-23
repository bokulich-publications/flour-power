# scipt to run mixOMICS 'Fruity Aroma'

#install.packages("mixOmics") #did not work..
#install.packages("devtools")
#devtools::install_github("mixOmicsTeam/mixOmics") #-> this worked

library(mixOmics)

#load the feature tables
df_ITS <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/ITS/ASVs/alpha_rarefaction_ASVs/core-metrics-results-2500-sac-deb/20260214_ASV_species_collapsed_ferm_rel_abund.tsv", header=TRUE, row.names=1, sep="\t", check.names = FALSE)
df_16S <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/16S/ASVs/alpha_rarefaction_ASVs/core-metrics-results-1000-lab-aab/20260214_ASV_species_collapsed_ferm_rel_abund.tsv", header=TRUE, row.names=1, sep="\t", check.names = FALSE)
df_MS <- read.csv("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/metabolomics/20260218_feature_table_no_nans_log_annotated.tsv", 
                  header=TRUE, row.names=1, sep="\t", check.names = FALSE)
#df_KO <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/shotgun/subset-100s/shotgun-amplicon-integration/functional_feature_tables/20260114/20260218_KO_table_all_sds_annotated.tsv", header=TRUE, row.names=1, sep="\t", check.names = FALSE)
df_KO <-read.table("/Users/meyeanni/Desktop/git_sourdough/Intelligrate/results/HF_sourdough/pred_full.tss.tsv", header=TRUE, row.names=1, sep="\t")


# Clean rownames: remove dashes and spaces
clean_ids <- function(x) {
  x <- gsub("-", "", x)
  x <- gsub(" ", "", x)
  return(x)
}

# If required filter ITS
# df_ITS<- df_ITS[, grepl("brevis", colnames(df_ITS))]

# if required filter 16S
# df_16S<- df_16S[, grepl("brevis", colnames(df_16S))]

#metadata:
metadata <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/20250902_metadata_with_fruity_aroma.tsv", header=TRUE, row.names=1, fill = TRUE, sep="\t", check.names = FALSE)
dim(metadata)
#filter metadata if required:
# 1) Normalize and convert empty strings to NA across character/factor columns
is_char <- sapply(metadata, is.character)
is_fact <- sapply(metadata, is.factor)

# characters
metadata[is_char] <- lapply(metadata[is_char], function(x) {
  x <- gsub("\u00A0", " ", x)         # replace non-breaking spaces
  x <- trimws(x)                      # drop leading/trailing spaces
  x[x %in% c("", "NA", "NaN")] <- NA  # map empties / string "NA"/"NaN" to NA
  x
})

# factors
metadata[is_fact] <- lapply(metadata[is_fact], function(x) {
  y <- as.character(x)
  y <- gsub("\u00A0", " ", y)
  y <- trimws(y)
  y[y %in% c("", "NA", "NaN")] <- NA
  factor(y, exclude = NULL)
})

# 2) Now drop rows where either field is missing
metadata <- metadata[metadata$`Intense Fruity Aroma` != "" & !is.na(metadata$"Intense Fruity Aroma"), ]

# Quick checks
dim(metadata)
table(metadata$`Intense Fruity Aroma`, useNA = "ifany")

dim(metadata)
table(metadata$"Intense Fruity Aroma")


rownames(df_ITS) <- clean_ids(rownames(df_ITS))
rownames(df_16S) <- clean_ids(rownames(df_16S))
rownames(df_MS) <- clean_ids(rownames(df_MS))
rownames(df_KO) <- clean_ids(rownames(df_KO))

# Get rownames of each original dataset
ids_ITS <- rownames(df_ITS)
ids_16S <- rownames(df_16S)
ids_MS <- rownames(df_MS)
ids_KO <- rownames(df_KO)
ids_metadata <- rownames(metadata)

# Find common IDs across all three datasets
common_ids <- Reduce(intersect, list(ids_ITS, ids_16S, ids_MS, ids_KO, ids_metadata))

# Determine dropped IDs per dataset
dropped_ITS <- setdiff(ids_ITS, common_ids)
dropped_16S <- setdiff(ids_16S, common_ids)
dropped_MS <- setdiff(ids_MS, common_ids)
dropped_KO <- setdiff(ids_KO, common_ids)
dropped_meta <- setdiff(ids_metadata, common_ids)

# Print number and which IDs were dropped
cat("Dropped from ITS:", length(dropped_ITS), "samples\n")
if (length(dropped_ITS) > 0) print(dropped_ITS)

cat("Dropped from 16S:", length(dropped_16S), "samples\n")
if (length(dropped_16S) > 0) print(dropped_16S)

cat("Dropped from MS:", length(dropped_MS), "samples\n")
if (length(dropped_MS) > 0) print(dropped_MS)

cat("Dropped from KO:", length(dropped_KO), "samples\n")
if (length(dropped_KO) > 0) print(dropped_KO)
cat("Dropped from meta:", length(dropped_meta), "samples\n")
if (length(dropped_meta) > 0) print(dropped_meta)

df_16S <- df_16S[common_ids, ]
dim(df_16S)
df_ITS <- df_ITS[common_ids, ]
dim(df_ITS)
df_MS <- df_MS[common_ids, ]
dim(df_MS)

df_KO <- df_KO[common_ids, ]
dim(df_KO)
metadata <- metadata[common_ids, ]
dim(metadata)


#check if all have the same number of rows:

cat("16S:", nrow(df_16S), "\n")
cat("ITS:", nrow(df_ITS), "\n")
cat("MS:", nrow(df_MS), "\n")
cat("KO:", nrow(df_KO), "\n")
any(duplicated(colnames(df_16S)));  which(duplicated(colnames(df_16S)))[1:10]
any(duplicated(colnames(df_ITS)));  which(duplicated(colnames(df_ITS)))[1:10]
any(duplicated(colnames(df_MS)));   which(duplicated(colnames(df_MS)))[1:10]
any(duplicated(colnames(df_KO)));   which(duplicated(colnames(df_KO)))[1:10]

is.null(colnames(df_16S)) || any(is.na(colnames(df_16S)) | colnames(df_16S) == "")
is.null(colnames(df_ITS))  || any(is.na(colnames(df_ITS))  | colnames(df_ITS)  == "")
is.null(colnames(df_MS))   || any(is.na(colnames(df_MS))   | colnames(df_MS)   == "")
is.null(colnames(df_KO))   || any(is.na(colnames(df_KO))   | colnames(df_KO)   == "")

## Helpers:
##########################################################################################
suppressPackageStartupMessages({
  library(mixOmics)
  library(stats)
  library(Matrix)
  library(igraph)
  library(dplyr)
})

# ---- uniqueness & safety of feature names ----
make_block_names <- function(df, prefix){
  nm <- colnames(df)
  nm[is.na(nm) | nm == ""] <- paste0("unnamed_", seq_len(sum(is.na(nm) | nm == "")))
  nm <- make.unique(nm, sep=".")
  colnames(df) <- paste0(prefix, "__", nm)
  df
}

# ---- CLR with small pseudocount (for compositional 16S/ITS) ----
clr <- function(A, pseudo = 0.5){
  A <- as.matrix(A)
  A <- A + pseudo
  A <- sweep(A, 1, rowSums(A), "/")
  L <- log(A)
  sweep(L, 1, rowMeans(L), "-")
}

# ---- project out covariates: residuals of X ~ covars ----
residualize_matrix <- function(X, covars) {
  X <- as.matrix(X)
  C <- as.matrix(covars)
  # hat matrix for projection onto C
  CtC <- crossprod(C)
  P <- C %*% solve(CtC, t(C))
  X - P %*% X
}

# ---- drop constant / near-zero variance features ----
drop_const <- function(M, tol = 1e-12){
  s <- apply(M, 2, function(x) sd(x, na.rm=TRUE))
  M[, s > tol, drop = FALSE]
}
##################################################################################################
## make ids consistent and rename metadata once
# Harmonize column names used as covariates / outcome
rename_map <- c(
  "Dough Yield" = "hydration",
  "Temperature During Feeding (°C)" = "temp",
  "Time Feeding/Fermentation (h)" = "time",
  "Backslopping Frequency (per Month)" = "backslop",
  "Flour Type Reduced" = "flour",
  "Flour Organic" = "organic",
  "Sample Country Origin" = "country",
  "Sample Source" = "source",
  "Sample Received Month" = "season",
  "Storage After Feeding" = "storage",
  "Dough Source" = "source_d",
  "Intense Fruity Aroma" = "Y_fruity"   # binary factor expected
)
for (k in names(rename_map)) {
  if (k %in% colnames(metadata)) {
    colnames(metadata)[colnames(metadata)==k] <- rename_map[[k]]
  }
}

# Ensure factors and numeric types
meta_keep <- c("Y_fruity","hydration","temp","time","backslop","flour","organic","country","source","season","storage","source_d")
stopifnot(all(meta_keep %in% colnames(metadata)))

metadata$Y_fruity <- factor(metadata$Y_fruity, levels = c("non-fruity","fruity"))
metadata$flour    <- factor(metadata$flour)
metadata$organic <-factor(metadata$organic)
metadata$country  <- factor(metadata$country)
metadata$source   <- factor(metadata$source)
metadata$season <- factor(metadata$season)
metadata$storage <- factor(metadata$storage)
metadata$source_d <- factor(metadata$source_d)

num_cols <- c("hydration","temp","time","backslop")
for (c in num_cols) metadata[[c]] <- suppressWarnings(as.numeric(metadata[[c]]))

# Align on common IDs (you already compute common_ids)
df_16S <- df_16S[common_ids, , drop=FALSE]
df_ITS <- df_ITS[common_ids, , drop=FALSE]
df_MS  <- df_MS [common_ids, , drop=FALSE]
df_KO <- df_KO[common_ids, , drop=FALSE]
metadata <- metadata[common_ids, , drop=FALSE]

# Make feature names unique and prefixed by block
#df_16S <- make_block_names(df_16S, "Bac")
#df_ITS <- make_block_names(df_ITS, "Fun")
#df_MS  <- make_block_names(df_MS,  "Met")
########################################################################################################
## covariate adjustment per block
## ---- choose covariates present in your metadata ----
cov_cols <- c("hydration","temp","time","backslop","flour","organic","country","source","season","storage","source_d")

# keep only rows with all covariates observed (no NA) and drop unused levels
meta_cov <- metadata[, cov_cols, drop = FALSE]
keep_ids <- rownames(meta_cov)[complete.cases(meta_cov)]
meta_cov <- droplevels(meta_cov[keep_ids, , drop = FALSE])

# subset *all* matrices to the same IDs and in the same order
df_16S  <- df_16S [keep_ids, , drop = FALSE]
df_ITS  <- df_ITS [keep_ids, , drop = FALSE]
df_MS   <- df_MS  [keep_ids, , drop = FALSE]
df_KO <- df_KO [keep_ids, , drop = FALSE]
metadata <- metadata[keep_ids, , drop = FALSE]

## ---- build model matrix (no intercept) on the covariate-clean metadata ----
covars <- model.matrix(
  ~ scale(hydration) + scale(temp) + scale(time) + scale(backslop) +
    flour + organic + country + source + season + storage + source_d + 0,
  data = meta_cov
)
stopifnot(nrow(covars) == nrow(df_MS),
          nrow(df_16S) == nrow(df_MS),
          nrow(df_ITS) == nrow(df_MS),
          nrow(df_KO) == nrow(df_MS)
          )

## ---- numerically stable residualizer using QR (handles rank-deficiency) ----
residualize_matrix <- function(X, C) {
  X <- as.matrix(X)
  C <- as.matrix(C)
  if (nrow(X) != nrow(C)) stop("X and C must have same number of rows.")
  qrC <- qr(C)
  beta <- qr.coef(qrC, X)           # coefficients for all columns of X
  resid <- X - C %*% beta           # residuals
  dimnames(resid) <- dimnames(X)
  resid
}

## ---- transforms + residualize per block ----
clr <- function(A, pseudo = 0.0000000001) {
  A <- as.matrix(A) + pseudo
  A <- sweep(A, 1, rowSums(A), "/")
  L <- log(A); sweep(L, 1, rowMeans(L), "-")
}
drop_const <- function(M, tol = 1e-12) {
  s <- apply(M, 2, function(x) sd(x, na.rm = TRUE))
  M[, s > tol, drop = FALSE]
}
######remove clr
#X16S_res <- residualize_matrix(df_16S, covars)  |> drop_const()
#XITS_res <- residualize_matrix(df_ITS, covars)  |> drop_const()
#XMS_res  <- residualize_matrix(as.matrix(df_MS), covars) |> drop_const()
## do not residualize:
X16S_res <- df_16S  |> drop_const()
XITS_res <- df_ITS |> drop_const()
XMS_res  <- as.matrix(df_MS) |> drop_const()
XKO_res  <- as.matrix(df_KO) |> drop_const()

data_res <- list(Bacteria = X16S_res, Fungi = XITS_res, Metabolites = XMS_res, 'Functional profile' = XKO_res)
Y        <- metadata$Y_fruity
#design   <- {M <- matrix(1, 3, 3); diag(M) <- 0; M}

# sanity checks
#cat("n(rows):", sapply(data_res, nrow), "\n")
#cat("n(cols):", sapply(data_res, ncol), "\n")
#stopifnot(all(sapply(data_res, nrow) == nrow(covars)))



########################################################################################################
#597 samples remaining
# Combine and run mixOMICS
data_list <- list(
  Bacteria = X16S_res,
  Fungi = XITS_res,
  Metabolites = XMS_res,
  'Functional profile' = XKO_res
)
# Design matrix: full integration
design <- matrix(1, ncol = 4, nrow = 4)
diag(design) <- 0

# Factor to discriminate (e.g. Source)
Y        <- metadata$Y_fruity
#Y <- as.factor(metadata$"Intense Fruity Aroma")
#Y <- as.factor(metadata$"Flour Type (Grain)")
#Y <- as.factor(metadata$"Flour Milling Grade")
#Y <- as.factor(metadata$"Flour Organic")
# Run DIABLO
# keepX <- list(
#   Bacteria = 10,
#   Fungi = 10,
#   Metabolites = 10
# )
keepX <- list(
  Bacteria = rep(15, 3),     # 10 variables per component
  Fungi = rep(15, 3),
  Metabolites = rep(10, 3),
  'Functional profile' = rep(5, 3)
)

diablo_res <- block.splsda(X = data_list, Y = Y, design = design, ncomp = 3, keepX = keepX, near.zero.var = TRUE)


colors_hex <- c("#240E31FF","#CB6BCEFF", "#468892FF", "#74F3D3FF", "#751C6DFF", "#FDC067FF", "#AC9ECEFF", "#6EC5ABFF")
# Circos plot
color_blocks <- c(
  Bacteria = "#FDC067FF",
  Fungi = "#468892FF",
  Metabolites = "#AC9ECEFF",
  'Functional profile' = "#751C6DFF"
)

pdf("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/Figs/sensory_case_study/20260218_diablo_circos_plot_ASV_collapsed_fruitiness_no_clr_no_res_ferm.pdf", width = 10, height = 10)  # Adjust size as needed
par(mar = c(1, 1, 1, 1), oma = c(7, 7, 7, 7), xpd = NA)
#plot.new()
circosPlot(diablo_res, 
           comp = c(1,2,3), 
           cutoff = 0.4, 
           #var.names = selected_vars,
           keep.only.connected = TRUE, 
           color.blocks = color_blocks,
           color.cor = c("#CB6BCE","#74F3D3"),
           color.Y = c("#240E31FF", "#6EC5ABFF"),
           size.variables = 0.7, 
           size.labels = 0.7, 
           block.labels.adj = 0,
           linkWidth = 1.5,
           legend = TRUE,
           size.legend = 0.7,
           legend.title = 'Fruitiness',
           line = TRUE,
           showIntraLinks = FALSE)
dev.off()
diablo_res$keepX

plotVar(diablo_res, 
        comp = c(1, 2), 
        var.names = TRUE, 
        legend = TRUE,
        cex = c(5, 5, 5, 5), 
        col = color_blocks,  # your block color list
        cutoff = 0.5,         # optional: label only top correlated features
        title = "Correlation Circle Plot")


# Define your DIABLO result and components
comp_to_plot <- c(2, 3)

# Extract top contributing variables per block and components
get_top_var_names <- function(block, n = 5, comps = comp_to_plot) {
  unique(unlist(lapply(comps, function(comp) {
    selectVar(diablo_res, block = block, comp = comp)$name[1:n]
  })))
}

top_var_names <- c(
  get_top_var_names("Bacteria", n = 5),
  get_top_var_names("Fungi", n = 5),
  get_top_var_names("Metabolites", n = 5),
  get_top_var_names("Functional profile", n=5)
)

# Plot
plotVar(diablo_res,
        comp = comp_to_plot,
        var.names = TRUE,                      # enable labels
        legend = TRUE,
        cutoff = 0.0001,                       # show all dots
        cex = c(5, 5,5, 5),                         # label size
        col = color_blocks,                   # color per block
        title = "Correlation Circle Plot")



#export some results for replotting in python:
# Combine loadings from all blocks
library(dplyr)

# Extract component loadings (already scaled for correlation circle)
comp_to_plot <- c(1, 2, 3)

circle_data <- do.call(rbind, lapply(names(diablo_res$loadings), function(block) {
  coords <- as.data.frame(diablo_res$loadings[[block]][, comp_to_plot])
  coords$Feature <- rownames(coords)
  coords$Block <- block
  return(coords)
}))

colnames(circle_data)[1:3] <- c("Component1", "Component2", "Component3")



# Save to CSV
write.csv(circle_data, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_variable_loadings_fruitiness_cov_not_rem_ferm.csv", row.names = FALSE)
circle_data
diablo_res$loadings

coords <- plotVar(diablo_res, comp = 1:2, plot = FALSE)
coords
write.csv(coords, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_coords_to_python_fruitiness_cov_not_rem_ferm.csv")

coords <- plotVar(diablo_res, comp = 2:3, plot = FALSE)
coords
write.csv(coords, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_coords_to_python_fruitiness_cov_not_rem_ferm_comp23.csv")


# Convert to data frame
expl_var_df <- do.call(rbind, diablo_res$prop_expl_var)
expl_var_df <- as.data.frame(expl_var_df)
expl_var_df$Block <- rownames(expl_var_df)

# Reorder columns
expl_var_df <- expl_var_df[, c("Block", "comp1", "comp2", "comp3")]
expl_var_df
# Save to CSV
write.csv(expl_var_df, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_blockwise_explained_variance_fruitiness_cov_not_rem_ferm.csv", row.names = FALSE)

# in R (mixOmics object: diablo_res)
write.csv(diablo_res$X$Bacteria,    "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_X_bacteria.csv")
write.csv(diablo_res$X$Fungi,       "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_X_fungi.csv")
write.csv(diablo_res$X$Metabolites, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20160218_X_metabolites.csv")
write.csv(diablo_res$X$'Functional profile', "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20160218_X_functional_profile.csv")
library(dplyr)
# coords is a LIST: coords$X holds per-block data frames for variables
coords <- plotVar(diablo_res, comp = 1:2, plot = FALSE)

circle_df <- bind_rows(lapply(names(coords$X), function(b) {
  df <- as.data.frame(coords$X[[b]])
  tibble(
    Feature = rownames(df),
    x = df[, 1],        # corr with comp1
    y = df[, 2],        # corr with comp2
    Block = b
  )
}))

# Optional: keep only top-K per block by radius


write.csv(circle_df,
          file = "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_var_corcoords_comp12_2_ferm.csv",
          row.names = FALSE
)

#######################
# --- Export variable ↔ component correlations for DIABLO (block.splsda) ---
# This reproduces mixOmics' correlation circle numerically.
export_diablo_var_corcoords <- function(obj, comp = c(1, 2), file) {
  stopifnot(all(comp %in% seq_len(ncol(obj$variates[[1]]))))
  blocks <- names(obj$X)
  out <- lapply(blocks, function(b) {
    Xb <- obj$X[[b]]                     # samples × features (as used in the model)
    tb <- obj$variates[[b]][, comp, drop = FALSE]  # block-specific scores
    # center/scale features per column (as in mixOmics)
    Z  <- scale(Xb, center = TRUE, scale = TRUE)
    r1 <- as.numeric(cor(Z, tb[, 1], use = "pairwise.complete.obs"))
    r2 <- as.numeric(cor(Z, tb[, 2], use = "pairwise.complete.obs"))
    data.frame(Feature = colnames(Xb), x = r1, y = r2, Block = b, stringsAsFactors = FALSE)
  })
  coords_df <- do.call(rbind, out)
  
  # optional: keep top-K per block by radius (comment out if you want all)
  K <- 12
  coords_df <- do.call(rbind, lapply(split(coords_df, coords_df$Block), function(d) {
    d$mag <- sqrt(d$x^2 + d$y^2)
    d[order(d$mag, decreasing = TRUE), ][seq_len(min(K, nrow(d))), c("Feature","x","y","Block")]
  }))
  
  write.csv(coords_df, file = file, row.names = FALSE)
  invisible(coords_df)
}

# --- Run it ---
coords_df <- export_diablo_var_corcoords(
  obj  = diablo_res,
  comp = c(1, 2),
  file = "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_var_corcoords_comp12_2_ferm.csv"
)

########################
#export additional data for plotting in python:
## 0) Ensure diablo_res is the covariate-adjusted fit you want to show
##    (CLR for 16S/ITS, log for MS; residualized; tuned keepX)

library(dplyr); library(tidyr); library(tibble); library(stats); library(base)

# --- A. Orient components so 'fruity' is on the + side (for sign interpretability)
orient_to_fruity <- function(fit, Y, comps = 1:3){
  for (k in comps){
    ref_block <- names(fit$variates)[1]
    m <- tapply(fit$variates[[ref_block]][,k], Y, mean)
    if (m["fruity"] < m["non-fruity"]) {
      for (bl in names(fit$variates)){
        fit$variates[[bl]][,k] <- -fit$variates[[bl]][,k]
        fit$loadings[[bl]][,k] <- -fit$loadings[[bl]][,k]
      }
      fit$loadings$Y[,k] <- -fit$loadings$Y[,k]
    }
  }
  fit
}
dio <- orient_to_fruity(diablo_res, Y, comps = 1:3)


# assumes: dio = oriented DIABLO object (after CLR/log + residualization)
#          Y   = factor with levels c("non-fruity","fruity")
#          metadata with rownames matching samples

suppressPackageStartupMessages({
  library(mixOmics)
  library(dplyr); library(tidyr); library(tibble); library(igraph)
})

base <- "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study"
dir.create(base, showWarnings = FALSE, recursive = TRUE)

blocks <- names(dio$variates)
Y <- factor(metadata$Y_fruity, levels = c("non-fruity","fruity"))

# 1) Sample scores (per block, z-scored across samples) + Consensus
scores_long <- bind_rows(lapply(blocks, function(bl){
  S <- as.data.frame(dio$variates[[bl]][, 1:3, drop = FALSE])
  S <- as.data.frame(scale(S))                             # scale across samples per block
  S$SampleID <- rownames(S); S$Block <- bl; S
})) |>
  relocate(SampleID, .before = 1) |>
  rename(comp1 = comp1, comp2 = comp2, comp3 = comp3) |>
  left_join(tibble(SampleID = rownames(metadata), Class = as.character(Y)), by = "SampleID")

consensus <- scores_long |>
  group_by(SampleID, Class) |>
  summarise(comp1 = mean(comp1), comp2 = mean(comp2), comp3 = mean(comp3), .groups = "drop") |>
  mutate(Block = "Consensus")

scores_out <- bind_rows(scores_long, consensus)
write.csv(scores_out, file.path(base, "20260218_diablo_scores2.csv"), row.names = FALSE)

# (optional) class-wise ellipse stats for the Consensus panel
ell <- consensus |>
  group_by(Class) |>
  summarise(
    n = dplyr::n(),
    mean_x = mean(comp1), mean_y = mean(comp2),
    cov_xx = cov(comp1, comp1), cov_xy = cov(comp1, comp2), cov_yy = cov(comp2, comp2),
    .groups = "drop"
  )
write.csv(ell, file.path(base, "20260218_diablo_consensus_ellipses.csv"), row.names = FALSE)

# 2) Variable coordinates for biplots (plotVar) — comp1–2 and comp2–3
tidy_plotVar_safe <- function(obj, comps = c(1, 2)) {
  pv <- mixOmics::plotVar(obj, comp = comps, var.names = TRUE, plot = FALSE)
  if (!is.list(pv)) stop("plotVar did not return a list of blocks.")
  
  out <- lapply(names(pv), function(bl) {
    A <- pv[[bl]]
    if (is.null(A) || length(A) == 0) return(NULL)
    
    M <- as.matrix(A)
    # Ensure we have two columns; pad or trim as needed
    if (ncol(M) < 2) {
      M <- cbind(M[, 1, drop = TRUE], rep(0, nrow(M)))
    } else if (ncol(M) > 2) {
      M <- M[, 1:2, drop = FALSE]
    }
    colnames(M) <- c("vx", "vy")
    
    df <- as.data.frame(M)
    df$Feature <- rownames(M)
    df$Block   <- bl
    df
  })
  
  do.call(rbind, out)
}


var12 <- tidy_plotVar_safe(dio, comps = c(1, 2))
var23 <- tidy_plotVar_safe(dio, comps = c(2, 3))

write.csv(var12, file.path(base, "20260218_diablo_var_coords_comp12.csv"), row.names = FALSE)
write.csv(var23, file.path(base, "20260218_diablo_var_coords_comp23.csv"), row.names = FALSE)

# 3) Loadings (for bar plots)
loads <- bind_rows(lapply(blocks, function(bl){
  as.data.frame(dio$loadings[[bl]][, 1:3, drop = FALSE]) |>
    rownames_to_column("Feature") |>
    mutate(Block = bl)
})) |>
  rename(loading1 = comp1, loading2 = comp2, loading3 = comp3)
write.csv(loads, file.path(base, "20260218_diablo_loadings.csv"), row.names = FALSE)

# 4) Selected features per component (keepX audit)
sel_tbl <- bind_rows(lapply(blocks, function(bl){
  bind_rows(lapply(1:3, function(k){
    tibble(Block = bl, Component = k,
           Feature = mixOmics::selectVar(dio, block = bl, comp = k)$name)
  }))
}))
write.csv(sel_tbl, file.path(base, "20260218_diablo_selected_features.csv"), row.names = FALSE)

# 5) Explained variance (per block and, if available, for Y)
# mixOmics stores this in `object$prop_expl_var`
ev <- as.data.frame(do.call(rbind, dio$prop_expl_var))
ev$Block <- rownames(ev)

# keep the first 3 components; rename for consistency
keep_cols <- intersect(colnames(ev), c("comp1","comp2","comp3"))
ev <- ev[, c("Block", keep_cols), drop = FALSE]

write.csv(ev,
          file.path(base, "20260218_diablo_explained_variance.csv"),
          row.names = FALSE
)
##########################STOP HERE ########################################################################################
######################not working #######################################################################################
# 5) Cross-block edges for modules (from mixOmics network)
# Selected features per block (components 1–3)
# Run once in R, using your oriented 'dio' and the matrices you fitted on (X16S_res, XITS_res, XMS_res)
library(mixOmics); library(dplyr); library(tibble); library(readr)

# Selected features (components 1–3)
get_sel <- function(fit, block, comps=1:3)
  unique(unlist(lapply(comps, function(k) mixOmics::selectVar(fit, block=block, comp=k)$name)))

sel <- list(
  Bacteria    = get_sel(dio, "Bacteria",    1:3),
  Fungi       = get_sel(dio, "Fungi",       1:3),
  Metabolites = get_sel(dio, "Metabolites", 1:3),
  'Functional profile' = get_sel(dio, "Functional profile", 1:3)
)


# Export only those columns, sample-aligned, from the **residualised** matrices
write_csv(as.data.frame(X16S_res[, sel$Bacteria,    drop=FALSE]) |> rownames_to_column("SampleID"),
          "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_X_Bacteria_selected.csv")
write_csv(as.data.frame(XITS_res[, sel$Fungi,       drop=FALSE]) |> rownames_to_column("SampleID"),
          "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_X_Fungi_selected.csv")
write_csv(as.data.frame(XMS_res[,  sel$Metabolites, drop=FALSE]) |> rownames_to_column("SampleID"),
          "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_X_Metabolites_selected.csv")

write_csv(as.data.frame(XKO_res[,  sel$'Functional profile', drop=FALSE]) |> rownames_to_column("SampleID"),
          "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20260218_diablo_X_Functional_profile_selected.csv")

########################################################################################################
## tune sparsity (keepX) and fit adjusted DIABOLO
## ---------- 1) Parallel back-end (set once) ----------
suppressPackageStartupMessages(library(BiocParallel))

workers <- max(1L, parallel::detectCores() - 2L)

if (.Platform$OS.type == "windows") {
  BP <- SnowParam(workers = workers, type = "SOCK", RNGseed = 1)
} else {
  BP <- MulticoreParam(workers = workers, RNGseed = 1)
}

BP

## ---------- 2) (Optional) very light unsupervised prefilter to speed tuning ----------
prefilter_topvar <- function(M, top = 1500L) {
  p <- ncol(M); if (p <= top) return(M)
  v <- apply(M, 2, var)
  M[, order(v, decreasing = TRUE)[seq_len(top)], drop = FALSE]
}
#delete?
data_tune <- list(
  Bacteria    = prefilter_topvar(data_res$Bacteria,    top = 1500L),
  Fungi       = prefilter_topvar(data_res$Fungi,       top = 1500L),
  Metabolites = prefilter_topvar(data_res$Metabolites, top = 1500L),
  'Functional profile' = prefilter_topvar(data_res$'Functional profile', top = 1500L)
)

## ---------- 3) Coarse grid (fast) ----------
pB <- ncol(data_tune$Bacteria); pF <- ncol(data_tune$Fungi); pM <- ncol(data_tune$Metabolites); pK <- ncol(data_tune$'Functional profile')
coarse <- function(p) unique(pmin(c(5, 10, 20, 40), p))

test.keepX.coarse <- list(
  Bacteria    = coarse(pB),
  Fungi       = coarse(pF),
  Metabolites = coarse(pM),
  'Functional profile' = coarse(pK)
)

set.seed(101)
tune_coarse <- tune.block.splsda(
  X = data_tune, Y = Y, ncomp = 3, design = design,
  validation = "Mfold", folds = 5, nrepeat = 10,   # smaller repeat for scouting
  dist = "max.dist",
  test.keepX = test.keepX.coarse,
  BPPARAM = BP, progressBar = TRUE
)
keepX1 <- tune_coarse$choice.keepX
print(keepX1)

## ---------- 4) Refined grid around coarse optimum ----------
ref <- function(best, p) {
  cand <- best + c(-10, -5, 0, +5, +10)
  cand <- cand[cand > 2]                # keep >=3 features
  cand <- unique(pmin(pmax(cand, 3), p))
  if (length(cand) == 0) cand <- best
  cand
}
test.keepX.refined <- list(
  Bacteria    = ref(keepX1$Bacteria,    pB),
  Fungi       = ref(keepX1$Fungi,       pF),
  Metabolites = ref(keepX1$Metabolites, pM),
  'Functional profile' = ref(keepX1$'Functional profile', pK)
)

set.seed(202)
tune_refined <- tune.block.splsda(
  X = data_tune, Y = Y, ncomp = 3, design = design,
  validation = "Mfold", folds = 5, nrepeat = 20,   # higher repeat for stability
  dist = "max.dist",
  test.keepX = test.keepX.refined,
  BPPARAM = BP, progressBar = TRUE
)
keepX_opt <- tune_refined$choice.keepX
print(keepX_opt)

## ---------- 5) Final adjusted model on FULL residualized data ----------
set.seed(303)
diablo_adj <- block.splsda(
  X = data_res, Y = Y, design = design,
  ncomp = 3, keepX = keepX_opt, near.zero.var = TRUE
)

## Cross-validated performance (parallel)
perf_adj <- perf(diablo_adj, validation = "Mfold", folds = 5, nrepeat = 50,
                 dist = "max.dist", BPPARAM = BP, progressBar = TRUE)
print(perf_adj$error.rate)


########################################################################################################
## ending in an endless loop, do not run..
## permutation test (label shuffling) for discrimination
# ----- Helpers -----

# Stratified K-fold indices
make_stratified_folds <- function(y, K = 5L, seed = 1L) {
  set.seed(seed)
  levs <- levels(y)
  idx_by_lev <- lapply(levs, function(L) which(y == L))
  names(idx_by_lev) <- levs
  folds <- vector("list", K)
  for (k in seq_len(K)) folds[[k]] <- integer(0)
  for (L in levs) {
    ids <- sample(idx_by_lev[[L]])
    parts <- split(ids, cut(seq_along(ids), breaks = K, labels = FALSE))
    for (k in seq_along(parts)) folds[[k]] <- c(folds[[k]], parts[[k]])
  }
  lapply(folds, sort)
}

# Balanced Error Rate
ber_vec <- function(y_true, y_pred) {
  levs <- levels(y_true)
  stopifnot(identical(levels(y_true), levels(y_pred)))
  errs <- numeric(0)
  for (L in levs) {
    denom <- sum(y_true == L)
    if (denom == 0) next
    errs <- c(errs, 1 - sum(y_true == L & y_pred == L) / denom)
  }
  mean(errs)
}

# Safe extractor of predicted classes from mixOmics predict()
extract_classes <- function(pr, ncomp = 3L) {
  # Prefer max.dist, then centroids.dist, then mahalanobis.dist
  cand <- intersect(c("max.dist", "centroids.dist", "mahalanobis.dist"), names(pr$class))
  if (length(cand) == 0) stop("No class distances found in predict() output.")
  obj <- pr$class[[cand[1]]]
  # obj can be: vector, factor, list, matrix or data.frame
  if (is.factor(obj) || is.character(obj)) {
    return(factor(obj, levels = levels(obj)))
  }
  if (is.vector(obj)) {
    # length == n_test (already classes) OR length == ncomp (per-comp single obs)
    return(factor(obj[[length(obj)]], levels = levels(obj)))
  }
  if (is.list(obj)) {
    # per-component entries
    return(factor(obj[[ncomp]]))
  }
  if (is.matrix(obj) || is.data.frame(obj)) {
    return(factor(obj[, ncomp, drop = TRUE]))
  }
  stop("Unsupported class() of pr$class component: ", paste(class(obj), collapse = ", "))
}

# Cross-validated BER for DIABLO with robust predict handling
cv_ber_diablo <- function(X_list, Y, design, keepX, ncomp = 3L, K = 5L, seed = 42L) {
  folds <- make_stratified_folds(Y, K = K, seed = seed)
  ber_k <- numeric(length(folds))
  for (k in seq_along(folds)) {
    te <- folds[[k]]
    tr <- setdiff(seq_len(nrow(X_list[[1]])), te)
    Xtr <- lapply(X_list, function(M) M[tr, , drop = FALSE])
    Xte <- lapply(X_list, function(M) M[te, , drop = FALSE])
    Ytr <- Y[tr]; Yte <- Y[te]
    
    fit <- try(mixOmics::block.splsda(
      X = Xtr, Y = Ytr, design = design, ncomp = ncomp,
      keepX = keepX, near.zero.var = TRUE, max.iter = 2000
    ), silent = TRUE)
    if (inherits(fit, "try-error")) { ber_k[k] <- NA_real_; next }
    
    pr <- try(predict(fit, newdata = Xte, dist = "max.dist", comp = ncomp),
              silent = TRUE)
    if (inherits(pr, "try-error")) { ber_k[k] <- NA_real_; next }
    
    cls <- try(extract_classes(pr, ncomp = ncomp), silent = TRUE)
    if (inherits(cls, "try-error")) { ber_k[k] <- NA_real_; next }
    
    # Ensure factor levels match Y
    cls <- factor(cls, levels = levels(Y))
    ber_k[k] <- ber_vec(Yte, cls)
  }
  mean(ber_k, na.rm = TRUE)
}


# ----- Observed BER -----
set.seed(1001)
ber_obs <- cv_ber_diablo(
  X_list = data_res, Y = Y, design = design,
  keepX = keepX_opt, ncomp = 3L, K = 5L, seed = 1001L
)
cat("Observed BER (5-fold CV):", round(ber_obs, 3), "\n")

# Permutation test
set.seed(1313)
B <- 200L
ber_null <- rep(NA_real_, B)
for (b in seq_len(B)) {
  Yperm <- sample(Y)
  ber_null[b] <- cv_ber_diablo(
    X_list = data_res, Y = Yperm, design = design,
    keepX = keepX_opt, ncomp = 3L, K = 5L, seed = 1000L + b
  )
  if (b %% 20 == 0) cat("perm", b, "of", B, "\n")
}
p_perm <- mean(ber_null <= ber_obs, na.rm = TRUE)  # one-sided
cat("Permutation p-value (BER):", signif(p_perm, 3), "\n")


# Optional: quick density plot
plot(density(ber_null, na.rm = TRUE), main = "Permutation null (BER)", xlab = "BER")
abline(v = ber_obs, col = 2, lwd = 2)


########################################################################################################
## stability of selected features (bootstrap resamples)
set.seed(14)
Bstab <- 200
sel_counts <- lapply(names(data_res), function(x) integer(0)); names(sel_counts) <- names(data_res)

for (b in seq_len(Bstab)) {
  idx <- sample(seq_len(nrow(XMS_res)), replace = TRUE)
  Xb <- lapply(data_res, function(M) M[idx, , drop=FALSE])
  Yb <- Y[idx]
  fit_b <- try(block.splsda(X=Xb, Y=Yb, design=design, ncomp=3, keepX=keepX_opt), silent=TRUE)
  if (inherits(fit_b, "try-error")) next
  for (bl in names(data_res)) {
    nm <- unlist(lapply(1:3, function(k) selectVar(fit_b, block=bl, comp=k)$name))
    sel_counts[[bl]] <- c(sel_counts[[bl]], nm)
  }
}
stab <- lapply(sel_counts, function(v) sort(table(v)/Bstab, decreasing=TRUE))
# Inspect features with stability >= 0.5, for example:
lapply(stab, function(tb) tb[tb >= 0.1])

########################################################################################################
## plots from adjusted model
color_blocks <- c(Bacteria="#FDC067FF", Fungi="#468892FF", Metabolites="#AC9ECEFF")
color_Y <- c("non-fruity"="#240E31FF", "fruity"="#6EC5ABFF")

pdf("/.../Figs/sensory_case_study/20250902_DIABLO_ADJ_circos.pdf", width=9, height=9)
par(mar=c(1,1,1,1), oma=c(6,6,6,6), xpd=NA)
circosPlot(diablo_adj, comp=1:3, cutoff=0.6, keep.only.connected=TRUE,
           color.blocks=color_blocks, color.cor=c("#CB6BCE","#74F3D3"),
           color.Y=color_Y, size.variables=0.7, size.labels=0.7,
           linkWidth=1.5, legend=TRUE, size.legend=0.7, legend.title='Fruitiness',
           line=TRUE, showIntraLinks=FALSE)
dev.off()

plotIndiv(diablo_adj, group=Y, legend=TRUE, title="Adj DIABLO: comp1–2")
plotVar(diablo_adj, comp=c(1,2), var.names=TRUE, legend=TRUE,
        cex=c(5,5,5), col=color_blocks, title="Adj correlation circle")

########################################################################################################
## leave one country out grouped CV (optional)
set.seed(15)
countries <- droplevels(metadata$country)
lv <- levels(countries)
ber_gcv <- numeric(length(lv))

for (i in seq_along(lv)) {
  test_idx  <- which(countries == lv[i])
  train_idx <- setdiff(seq_len(nrow(XMS_res)), test_idx)
  Xtr <- lapply(data_res, function(M) M[train_idx, , drop=FALSE])
  Xte <- lapply(data_res, function(M) M[test_idx,  , drop=FALSE])
  Ytr <- Y[train_idx]; Yte <- Y[test_idx]
  
  fit_i <- block.splsda(X=Xtr, Y=Ytr, design=design, ncomp=3, keepX=keepX_opt)
  pred  <- predict(fit_i, newdata=Xte, dist="max.dist")
  cls   <- factor(pred$class$mahalanobis.dist[,3], levels=levels(Y))  # comp3 prediction; adjust if you prefer
  ber_gcv[i] <- 0.5 * (mean(cls[Yte=="fruity"] != "fruity") + mean(cls[Yte=="non-fruity"] != "non-fruity"))
}
data.frame(country=lv, BER=ber_gcv, stringsAsFactors=FALSE)
cat("Mean BER (leave-one-country-out):", mean(ber_gcv, na.rm=TRUE), "\n")

########################################################################################################
## extract modules (communities) from adjusted network
# Build cross-block network on adjusted model
net <- network(diablo_adj, comp=1:3, cutoff=0.6, color.node = color_blocks, save="none")
# 'net' is a list of igraphs (one per comp) in recent mixOmics versions.
Gs <- if (inherits(net, "igraph")) list(net) else net

mod_summaries <- lapply(seq_along(Gs), function(i){
  g <- Gs[[i]]; if (is.null(g)) return(NULL)
  cl <- cluster_louvain(g)
  memb <- membership(cl)
  df <- data.frame(feature = names(memb), module = as.integer(memb), stringsAsFactors = FALSE)
  # Attach block and loading sign for that component
  ld_all <- do.call(rbind, lapply(names(diablo_adj$loadings), function(b){
    data.frame(feature=rownames(diablo_adj$loadings[[b]]),
               block=b,
               loading=diablo_adj$loadings[[b]][, i],
               stringsAsFactors=FALSE)
  }))
  df <- df %>% left_join(ld_all, by="feature")
  # Rank modules by mean |loading|
  df %>% group_by(module) %>%
    summarise(n=dplyr::n(),
              mean_abs_loading=mean(abs(loading), na.rm=TRUE),
              blocks=paste(sort(unique(block)), collapse=", ")) %>%
    arrange(desc(mean_abs_loading))
})

mod_summaries   # Inspect; pick top modules for narration

########################################################################################################

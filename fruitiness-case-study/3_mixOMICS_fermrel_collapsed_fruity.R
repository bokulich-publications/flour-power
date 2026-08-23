# scipt to run mixOMICS 'Fruity Aroma'

#install.packages("mixOmics") did not work..
#install.packages("devtools")
#devtools::install_github("mixOmicsTeam/mixOmics") -> this worked

library(mixOmics)

#load the feature tables
df_ITS <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/ITS/ASVs/alpha_rarefaction_ASVs/core-metrics-results-2500-sac-deb/20250704_combined_species_table.tsv", header=TRUE, row.names=1, sep="\t", check.names = FALSE)
df_16S <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/16S/ASVs/alpha_rarefaction_ASVs/core-metrics-results-1000-lab-aab/20250730_combined_species_table.tsv", header=TRUE, row.names=1, sep="\t", check.names = FALSE)
df_MS <- read.csv("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/metabolomics/20250902_feature_table_no_nans_log_annotated.csv", 
                  header = TRUE, row.names = 1, check.names = FALSE)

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

# Get rownames of each original dataset
ids_ITS <- rownames(df_ITS)
ids_16S <- rownames(df_16S)
ids_MS <- rownames(df_MS)
ids_metadata <- rownames(metadata)

# Find common IDs across all three datasets
common_ids <- Reduce(intersect, list(ids_ITS, ids_16S, ids_MS, ids_metadata))

# Determine dropped IDs per dataset
dropped_ITS <- setdiff(ids_ITS, common_ids)
dropped_16S <- setdiff(ids_16S, common_ids)
dropped_MS <- setdiff(ids_MS, common_ids)
dropped_meta <- setdiff(ids_metadata, common_ids)

# Print number and which IDs were dropped
cat("Dropped from ITS:", length(dropped_ITS), "samples\n")
if (length(dropped_ITS) > 0) print(dropped_ITS)

cat("Dropped from 16S:", length(dropped_16S), "samples\n")
if (length(dropped_16S) > 0) print(dropped_16S)

cat("Dropped from MS:", length(dropped_MS), "samples\n")
if (length(dropped_MS) > 0) print(dropped_MS)


cat("Dropped from meta:", length(dropped_meta), "samples\n")
if (length(dropped_meta) > 0) print(dropped_meta)

df_16S <- df_16S[common_ids, ]
dim(df_16S)
df_ITS <- df_ITS[common_ids, ]
dim(df_ITS)
df_MS <- df_MS[common_ids, ]
dim(df_MS)
metadata <- metadata[common_ids, ]
dim(metadata)


#check if all have the same number of rows:

cat("16S:", nrow(df_16S), "\n")
cat("ITS:", nrow(df_ITS), "\n")
cat("MS:", nrow(df_MS), "\n")
any(duplicated(colnames(df_16S)));  which(duplicated(colnames(df_16S)))[1:10]
any(duplicated(colnames(df_ITS)));  which(duplicated(colnames(df_ITS)))[1:10]
any(duplicated(colnames(df_MS)));   which(duplicated(colnames(df_MS)))[1:10]

is.null(colnames(df_16S)) || any(is.na(colnames(df_16S)) | colnames(df_16S) == "")
is.null(colnames(df_ITS))  || any(is.na(colnames(df_ITS))  | colnames(df_ITS)  == "")
is.null(colnames(df_MS))   || any(is.na(colnames(df_MS))   | colnames(df_MS)   == "")


#597 samples remaining
# Combine and run mixOMICS
data_list <- list(
  Bacteria = df_16S,
  Fungi = df_ITS,
  Metabolites = df_MS
)
# Design matrix: full integration
design <- matrix(1, ncol = 3, nrow = 3)
diag(design) <- 0

# Factor to discriminate (e.g. Source)

Y <- as.factor(metadata$"Intense Fruity Aroma")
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
  Metabolites = rep(15, 3)
)

diablo_res <- block.splsda(X = data_list, Y = Y, design = design, ncomp = 3, keepX = keepX, near.zero.var = TRUE)

# selected_vars <- list(
#   Bacteria = selectVar(diablo_res, block = "Bacteria", comp = 1)$name,
#   Fungi = selectVar(diablo_res, block = "Fungi", comp = 1)$name,
#   Metabolites = selectVar(diablo_res, block = "Metabolites", comp = 1)$name
# )
# Get all components (1 to 3)
# components <- 1:3
# 
# # Combine selected variables across all components (1–3)
# get_all_selected_vars <- function(block, comps = 1:3) {
#   unique(unlist(lapply(comps, function(comp) {
#     selectVar(diablo_res, block = block, comp = comp)$name
#   })))
# }
# 
# selected_vars <- list(
#   Bacteria = get_all_selected_vars("Bacteria"),
#   Fungi = get_all_selected_vars("Fungi"),
#   Metabolites = get_all_selected_vars("Metabolites")
# )

colors_hex <- c("#240E31FF","#CB6BCEFF", "#468892FF", "#74F3D3FF", "#751C6DFF", "#FDC067FF", "#AC9ECEFF", "#6EC5ABFF")
# Circos plot
color_blocks <- c(
  Bacteria = "#FDC067FF",
  Fungi = "#468892FF",
  Metabolites = "#AC9ECEFF"
)

pdf("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/Figs/sensory_case_study/20250902_diablo_circos_plot_ASV_collapsed_fermrel_fruitiness.pdf", width = 9, height = 9)  # Adjust size as needed
par(mar = c(1, 1, 1, 1), oma = c(7, 7, 7, 7), xpd = NA)
#plot.new()
circosPlot(diablo_res, 
           comp = c(1,2,3), 
           cutoff = 0.6, 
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
        cex = c(5, 5, 5), 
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
  get_top_var_names("Metabolites", n = 5)
)

# Plot
plotVar(diablo_res,
        comp = comp_to_plot,
        var.names = TRUE,                      # enable labels
        legend = TRUE,
        cutoff = 0.0001,                       # show all dots
        cex = c(5, 5,5),                         # label size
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
write.csv(circle_data, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20250902_diablo_variable_loadings_fruitiness.csv", row.names = FALSE)
circle_data
diablo_res$loadings

coords <- plotVar(diablo_res, comp = 1:2, plot = FALSE)
coords
write.csv(coords, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20250902_coords_to_python_fruitiness.csv")


# Convert to data frame
expl_var_df <- do.call(rbind, diablo_res$prop_expl_var)
expl_var_df <- as.data.frame(expl_var_df)
expl_var_df$Block <- rownames(expl_var_df)

# Reorder columns
expl_var_df <- expl_var_df[, c("Block", "comp1", "comp2", "comp3")]
expl_var_df
# Save to CSV
write.csv(expl_var_df, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/sensory_case_study/20250902_diablo_blockwise_explained_variance_fruitiness.csv", row.names = FALSE)




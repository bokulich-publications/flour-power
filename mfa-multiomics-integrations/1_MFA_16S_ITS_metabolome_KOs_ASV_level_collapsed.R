# scipt to calculate MFA

#install.packages("FactoMineR")
library(FactoMineR)

#load the feature tables
df_ITS <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/ITS/ASVs/alpha_rarefaction_ASVs/core-metrics-results-4150/20260214_ASV_species_collapsed_rel_abund.tsv", header=TRUE, row.names=1, sep="\t")
df_16S <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/16S/ASVs/alpha_rarefaction_ASVs/core-metrics-results-1200/20260214_ASV_species_collapsed_rel_abund.tsv", header=TRUE, row.names=1, sep="\t")
df_KO <-read.table("/Users/meyeanni/Desktop/git_sourdough/Intelligrate/results/HF_sourdough/pred_full.tss.tsv", header=TRUE, row.names=1, sep="\t")
df_MS <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/metabolomics/20260217_feature_table_no_nans_log.tsv", header=TRUE, row.names=1, sep="\t")
# Clean rownames: remove dashes and spaces
clean_ids <- function(x) {
  x <- gsub("-", "", x)
  x <- gsub(" ", "", x)
  return(x)
}

rownames(df_ITS) <- clean_ids(rownames(df_ITS))
rownames(df_16S) <- clean_ids(rownames(df_16S))
rownames(df_MS) <- clean_ids(rownames(df_MS))
rownames(df_KO) <- clean_ids(rownames(df_KO))

# Get rownames of each original dataset
ids_ITS <- rownames(df_ITS)
ids_16S <- rownames(df_16S)
ids_MS <- rownames(df_MS)
ids_KO <- rownames(df_KO)

# Find common IDs across all three datasets
common_ids <- Reduce(intersect, list(ids_ITS, ids_16S, ids_MS, ids_KO))

# Determine dropped IDs per dataset
dropped_ITS <- setdiff(ids_ITS, common_ids)
dropped_16S <- setdiff(ids_16S, common_ids)
dropped_MS <- setdiff(ids_MS, common_ids)
dropped_KO <- setdiff(ids_KO, common_ids)

# Print number and which IDs were dropped
cat("Dropped from ITS:", length(dropped_ITS), "samples\n")
if (length(dropped_ITS) > 0) print(dropped_ITS)

cat("Dropped from 16S:", length(dropped_16S), "samples\n")
if (length(dropped_16S) > 0) print(dropped_16S)

cat("Dropped from MS:", length(dropped_MS), "samples\n")
if (length(dropped_MS) > 0) print(dropped_MS)

cat("Dropped from KO:", length(dropped_KO), "samples\n")
if (length(dropped_KO) > 0) print(dropped_KO)

df_16S <- df_16S[common_ids, ]
dim(df_16S)
df_ITS <- df_ITS[common_ids, ]
dim(df_ITS)
df_MS <- df_MS[common_ids, ]
dim(df_MS)

df_KO <- df_KO[common_ids, ]
dim(df_KO)


#check if all have the same number of rows:

cat("16S:", nrow(df_16S), "\n")
cat("ITS:", nrow(df_ITS), "\n")
cat("MS:", nrow(df_MS), "\n")
cat("KO:", nrow(df_KO), "\n")
#597 samples remaining
# Combine and run MFA
data_combined <- cbind(df_16S, df_ITS, df_MS, df_KO)
blocks <- c(ncol(df_16S), ncol(df_ITS), ncol(df_MS), ncol(df_KO))


mfa_result <- MFA(data_combined,
                  group = blocks,
                  type = rep("c", length(blocks)),
                  ncp = 5, 
                  name.group = c("Bacteria", "Fungi", "Metabolome", "Functional profile"),
                  graph = FALSE)

str(mfa_result)
summary(mfa_result)
plot(mfa_result, choix = "group")

#install.packages("factoextra")
library(factoextra)

fviz_screeplot(mfa_result)

fviz_mfa_ind(mfa_result, 
             repel = TRUE, label = TRUE)

# Basic biplot: individuals + quantitative variables
library(FactoMineR)
library(factoextra)

# Plot individuals
p1 <- fviz_mfa_ind(mfa_result, 
                   repel = TRUE, label = "none")


# Plot variables
p2 <- fviz_mfa_var(mfa_result, 
                   repel = TRUE)

# Combine the two plots manually if needed, or overplot them
# This works because both functions return ggplot2 objects
library(ggplot2)

biplot <- p1 + geom_segment(data = p2$data, 
                            aes(x = 0, y = 0, xend = x, yend = y), 
                            arrow = arrow(length = unit(2, "cm")),
                            color = "gray50") +
  geom_text(data = p2$data, 
            aes(x = x, y = y, label = name), 
            size = 3, color = "black", vjust = 1)

print(biplot)
library(factoextra)

# Top 10 contributing variables
fviz_mfa_var(mfa_result, 
             select.var = list(contrib = 10), 
             repel = TRUE, 
             col.var = "contrib", 
             gradient.cols = c("#00AFBB", "#E7B800", "#FC4E07"))

library(ggplot2)

var_coords <- as.data.frame(mfa_result$quanti.var$coord)
top10 <- head(var_coords[order(rowSums(var_coords[, 1:2]^2), decreasing = TRUE), ], 10)

ggplot(top10, aes(x = 0, y = 0)) +
  geom_segment(aes(xend = Dim.1*2, yend = Dim.2*2),  # scale arrow length here
               arrow = arrow(length = unit(0.2, "cm")), color = "red") +
  geom_text(aes(x = Dim.1*2, y = Dim.2*2, label = rownames(top10)), vjust = 1.5) +
  coord_equal() +
  theme_minimal() +
  labs(title = "Top 10 Contributing Variables (MFA)", x = "Dim.1", y = "Dim.2")




fviz_contrib(mfa_result, "group", axes = 1)
fviz_contrib(mfa_result, "group", axes = 2)
?MFA
# Define export base path
base_path <- "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/MFA/ASV_collapsed/"

# 1. Export individual coordinates (samples)
write.csv(mfa_result$ind$coord, 
          paste0(base_path, "20260217_mfa_individuals_coords_16S_ITS_ASVs_KOs_metabolome.csv"))

# 2. Export quantitative variable information
if (!is.null(mfa_result$quanti.var)) {
  write.csv(mfa_result$quanti.var$coord, paste0(base_path, "20260217_mfa_quanti_variables_coords.csv"))
  write.csv(mfa_result$quanti.var$contrib, paste0(base_path, "20260217_mfa_quanti_variables_contributions.csv"))
  write.csv(mfa_result$quanti.var$cos2, paste0(base_path, "20260217_mfa_quanti_variables_cos2.csv"))
}

# 3. Export group coordinates
write.csv(mfa_result$group$coord, 
          paste0(base_path, "20260217_mfa_group_coords_16S_ITS_ASVs_KOs_metabolome.csv"))

# 4. Export explained variance per dimension
write.csv(mfa_result$eig, 
          paste0(base_path, "20260217_mfa_eigenvalues_16S_ITS_ASVs_KOs_metabolome.csv"))

# 5. Export partial axes (how each individual projects per block)
if (!is.null(mfa_result$partial.axes)) {
  write.csv(mfa_result$partial.axes$coord, 
            paste0(base_path, "20260217_mfa_partial_axes_coords.csv"))
}

# 6. Export full summary to a text file
capture.output(summary(mfa_result), 
               file = paste0(base_path, "20260217_mfa_summary.txt"))

# Optional: check dimensions of key components
cat("Individuals:", dim(mfa_result$ind$coord), "\n")
cat("Quant vars:", dim(mfa_result$quanti.var$coord), "\n")
cat("Groups:", dim(mfa_result$group$coord), "\n")


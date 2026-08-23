# scipt to calculate block-wise variance partitioning

#install.packages('vegan')
#install.packages('tidyverse')
#load required packages:
library(vegan)
library(tidyverse)

#load the distance matrix:
dist_matrix <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/16S/ASVs/alpha_rarefaction_ASVs/core-metrics-results-1200/exported_distances_bray/filtered_distance_matrix.tsv", header=TRUE, row.names=1, sep="\t", check.names=FALSE)
dist_matrix <- as.dist(as.matrix(dist_matrix))

#load metadata blocks:
bias <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_collection_bias_block.tsv", header=TRUE, row.names=1, sep="\t")
geo <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_geo_block.tsv", header=TRUE, row.names=1, sep="\t")
fermentation <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_fermentation_block.tsv", header=TRUE, row.names=1, sep="\t")
ingredient <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_ingredient_block.tsv", header=TRUE, row.names=1, sep="\t")
indoor <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_indoor_block.tsv", header=TRUE, row.names=1, sep="\t")
outdoor <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_outdoor_block.tsv", header=TRUE, row.names=1, sep="\t")
agriculture <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_agriculture_block.tsv", header=TRUE, row.names=1, sep="\t")
sociocultural <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/preprocessed_sociocultural_block.tsv", header=TRUE, row.names=1, sep="\t")
sociocultural_agriculture <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/combined_agri_socio_block.tsv", header=TRUE, row.names=1, sep="\t")
fermentation_system <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/combined_fermentation_system.tsv", header=TRUE, row.names=1, sep="\t")
outdoor_environment <- read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/important_metadata/combined_outdoor_environment.tsv", header=TRUE, row.names=1, sep="\t")
#then ensure that all samples align:
common_ids <- Reduce(intersect, list(rownames(geo), rownames(fermentation), rownames(ingredient),
                                     rownames(indoor), rownames(outdoor), rownames(agriculture), rownames(sociocultural), rownames(sociocultural_agriculture),
                                     rownames(fermentation_system), rownames(outdoor_environment),
                                     labels(dist_matrix)))
bias <- bias[common_ids, ]
geo <- geo[common_ids, ]
fermentation <- fermentation[common_ids, ]
ingredient <- ingredient[common_ids, ]
indoor <- indoor[common_ids, ]
outdoor <- outdoor[common_ids, ]
agriculture <- agriculture[common_ids, ]
sociocultural <- sociocultural[common_ids, ]
sociocultural_agriculture <- sociocultural_agriculture[common_ids, ]
fermentation_system <- fermentation_system[common_ids, ]
outdoor_environment <- outdoor_environment[common_ids, ]
# Convert to square matrix
dist_mat <- as.matrix(dist_matrix)

# Subset to common sample IDs (defined already)
dist_mat <- dist_mat[common_ids, common_ids]

# (Optional) Convert back to dist if needed
dist_matrix <- as.dist(dist_mat)


#check if all have the same number of rows:
cat("dist_matrix:", attr(dist_matrix, "Size"), "\n")
cat("sociocultural_agriculture:", nrow(sociocultural_agriculture), "\n")
cat("fermentation_system:", nrow(fermentation_system), "\n")
cat("outdoor_environment:", nrow(outdoor_environment), "\n")
cat("indoor:", nrow(indoor), "\n")

#check if they all have the same order of rows:
all.equal(rownames(sociocultural_agriculture), rownames(fermentation_system))
all.equal(rownames(sociocultural_agriculture), rownames(outdoor_environment))
all.equal(rownames(sociocultural_agriculture), rownames(indoor))

#check clumn types:
sapply(sociocultural_agriculture, class)
sapply(fermentation_system, class)
sapply(outdoor_environment, class)
sapply(indoor, class)
print(class(dist_matrix))
length(labels(dist_matrix))
head(labels(dist_matrix))
all.equal(labels(dist_matrix), rownames(sociocultural_agriculture))
dist_mat <- as.matrix(dist_matrix)
dist_mat <- dist_mat[common_ids, common_ids]  # force reorder and drop extras
dist_matrix <- as.dist(dist_mat)  # re-convert

#seems that dfs can only be passed as matrices, and no NaNs, Infs are tolerated, therefore only one solution: impute...
#install.packages('missForest')
library(missForest)

# Combine blocks
all_blocks <- cbind(
  sociocultural_agriculture[common_ids, ],
  fermentation_system[common_ids, ],
  outdoor_environment[common_ids, ],
  indoor[common_ids, ]
)

# Run missForest imputation (you can set maxiter = 5 for speed, or higher for accuracy)
set.seed(42)
imputed_result <- missForest(all_blocks, maxiter = 15, ntree = 100)

# Extract imputed data
imputed_data <- imputed_result$ximp
#then re-split the data:

# Get dimensions
dims <- c(ncol(sociocultural_agriculture), 
          ncol(fermentation_system), 
          ncol(outdoor_environment), 
          ncol(indoor))

# See if there are any names in the original block not in the imputed data
setdiff(colnames(sociocultural_agriculture), colnames(imputed_data))
summary(sociocultural_agriculture$Sample.Source)

# And vice versa
setdiff(colnames(imputed_data), colnames(sociocultural_agriculture))

# Split imputed data using original column names
X1 <- imputed_data[, colnames(sociocultural_agriculture)]
X2 <- imputed_data[, colnames(fermentation_system)]
X3 <-imputed_data[, colnames(outdoor_environment)]
X4 <- imputed_data[, colnames(indoor)]


# Slice and print column names for verification

print(colnames(X1))

print(colnames(X2))

print(colnames(X3))

print(colnames(X4))



# Now run varpart
dist_clean <- as.dist(as.matrix(dist_matrix)[common_ids, common_ids])
varpart_result <- varpart(dist_clean, X1, X2, X3, X4)
#save the varpart stats:
# Save the fractions of explained variance
fractions <- varpart_result$part$indfract
write.csv(fractions, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/varpart/20250706_variance_partitioning_fractions_bray_ASVs_16S.csv")
summary(varpart_result)

#plot it:
plot(varpart_result)
# Pretty color palette
#colors <- c("#66c2a5", "#fc8d62", "#8da0cb", "#e78ac3")
hex_colors = [
  "#345084FF", "#CB6BCEFF", "#468892FF", "#74F3D3FF",
  "#751C6DFF", "#FDC067FF", "#AC9ECEFF", "#6EC5ABFF"
]
colors <- c("#345084FF",  "#6EC5ABFF", "#FDC067FF", "#751C6DFF")
# Better plot
plot(varpart_result, 
     bg = colors,
     cex = 1.2,           # Text size
     Xnames = c("Sociocultural", "Fermentation", "Outdoor", "Indoor"),
     #Xnames = rep("", 4),  # hide default labels
     cutoff = 0)       # Show all fractions
title(main = "Variation Partitioning 16S ASVs Bray-Curtis",
      font.main = 2,          # Bold
      col.main = "black",  # Title color
      cex.main = 1.4)         # Title size

# Save as PDF
pdf("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/Figs/varpart/20250706_variance_partitioning_plot_bray_ASVs_16S.pdf", 
    width = 8, height = 6)  # or any size like 10x8 for larger plot

plot(varpart_result, bg = colors, cex = 1.2, 
     Xnames = c("Sociocultural", "Fermentation", "Outdoor", "Indoor"),
     cutoff = 0)
title(main = "Variation Partitioning 16S ASVs Bray-Curtis",
      font.main = 2,          # Bold
      col.main = "black",  # Title color
      cex.main = 1.4)         # Title size
dev.off()


### next: calculate df-RDAs for more granular stats
#have to rename the dfs again:

library(vegan)
str(bias)
summary(bias)
# Run missForest imputation (you can set maxiter = 5 for speed, or higher for accuracy)
set.seed(42)
imputed_bias <- missForest(bias, maxiter = 15, ntree = 100)

# Extract imputed data
bias_imp <- imputed_bias$ximp
# Define blocks
#blocks <- list(
  #Sociocultural = X1,
  #Fermentation = X2,
  #Outdoor = X3,
  #Indoor = X4,
  #Collection = bias_imp
#)
# Compare column names
setdiff(colnames(sociocultural), colnames(X1))  # In sociocultural but not in X1

# Compare column names
setdiff(colnames(agriculture), colnames(X1))  # In sociocultural but not in X1
setdiff(colnames(fermentation), colnames(X2))  # In sociocultural but not in X1
setdiff(colnames(ingredient), colnames(X2))  # In sociocultural but not in X1
setdiff(colnames(outdoor), colnames(X3))  # In sociocultural but not in X1
setdiff(colnames(geo), colnames(X3))  # In sociocultural but not in X1
setdiff(colnames(indoor), colnames(X4))  # In sociocultural but not in X1
setdiff(colnames(bias), colnames(bias_imp))  # In sociocultural but not in X1

blocks <- list(
  Sociocultural = X1[, colnames(sociocultural)],
  Agriculture = X1[, colnames(agriculture)],
  Fermentation = X2[, colnames(fermentation)],
  Ingredients = X2[, colnames(ingredient)],
  Outdoor = X3[, colnames(outdoor)],
  Geography = X3[, colnames(geo)],
  Indoor = X4,
  Collection = bias_imp
)

# Define consistent column names
expected_block_cols <- c("Block1", "Block", "Model", "Adj_R2", "F_value", "P_value")

# Initialize results
block_results <- data.frame(matrix(ncol = length(expected_block_cols), nrow = 0))
colnames(block_results) <- expected_block_cols
variable_results <- data.frame()

total_blocks <- length(blocks)
start_all <- Sys.time()

for (i in seq_along(blocks)) {
  block_name <- names(blocks)[i]
  cat("\nRunning block", i, "of", total_blocks, ":", block_name, "\n")
  block_start <- Sys.time()
  
  current_block <- blocks[[block_name]]
  control_blocks <- blocks[names(blocks) != block_name]
  control_matrix <- do.call(cbind, control_blocks)
  
  cat("Block:", block_name, "- NAs:", sum(is.na(current_block)), 
      "Zero var cols:", sum(apply(current_block, 2, var, na.rm = TRUE) == 0), "\n")
  
  model_uncontrolled <- tryCatch({
    capscale(dist_clean ~ ., data = current_block)
  }, error = function(e) {
    warning(paste("Uncontrolled model failed for", block_name, ":", e$message))
    return(NULL)
  })
  
  # Identify merged Block1
  if (block_name %in% c('Sociocultural', 'Agriculture')) {
    block_name2 <- 'Sociocultural'
  } else if (block_name %in% c('Fermentation', 'Ingredients')) {
    block_name2 <- 'Fermentation'
  } else if (block_name %in% c('Outdoor', 'Geography')) {
    block_name2 <- 'Outdoor'
  } else if (block_name == 'Indoor') {
    block_name2 <- 'Indoor'
  } else {
    block_name2 <- 'Collection'
  }
  
  if (!is.null(model_uncontrolled)) {
    anova_uncontrolled <- tryCatch({
      anova(model_uncontrolled, permutations = 199)
    }, error = function(e) NULL)
    
    r2_uncontrolled <- RsquareAdj(model_uncontrolled)$adj.r.squared
    
    row_df <- data.frame(
      Block1 = block_name2,
      Block = block_name,
      Model = "Uncontrolled",
      Adj_R2 = r2_uncontrolled,
      F_value = if (!is.null(anova_uncontrolled)) anova_uncontrolled$F[1] else NA,
      P_value = if (!is.null(anova_uncontrolled)) anova_uncontrolled$`Pr(>F)`[1] else NA,
      stringsAsFactors = FALSE
    )
    
    block_results <- rbind(block_results, row_df[, expected_block_cols])
    
    # Per-variable stats
    anova_terms <- tryCatch({
      anova(model_uncontrolled, by = "terms", permutations = 199)
    }, error = function(e) NULL)
    
    if (!is.null(anova_terms)) {
      variable_r2s <- anova_terms$"SumOfSqs" / model_uncontrolled$tot.chi
      
      temp_var_stats <- data.frame(
        Block1 = block_name2,
        Block = block_name,
        Variable = rownames(anova_terms),
        F_value = anova_terms$F,
        P_value = anova_terms$`Pr(>F)`,
        R2_contribution = variable_r2s,
        stringsAsFactors = FALSE
      )
      variable_results <- rbind(variable_results, temp_var_stats)
    }
  }
  
  # CONTROLLED model
  model_controlled <- tryCatch({
    capscale(dist_clean ~ . + Condition(as.matrix(control_matrix)), data = current_block)
  }, error = function(e) {
    warning(paste("Controlled model failed for", block_name, ":", e$message))
    return(NULL)
  })
  
  if (!is.null(model_controlled)) {
    anova_controlled <- tryCatch({
      anova(model_controlled, permutations = 199)
    }, error = function(e) NULL)
    
    r2_controlled <- RsquareAdj(model_controlled)$adj.r.squared
    
    row_df <- data.frame(
      Block1 = block_name2,
      Block = block_name,
      Model = "Controlled",
      Adj_R2 = r2_controlled,
      F_value = if (!is.null(anova_controlled)) anova_controlled$F[1] else NA,
      P_value = if (!is.null(anova_controlled)) anova_controlled$`Pr(>F)`[1] else NA,
      stringsAsFactors = FALSE
    )
    
    block_results <- rbind(block_results, row_df[, expected_block_cols])
  }
  
  block_end <- Sys.time()
  time_elapsed <- difftime(block_end, block_start, units = "secs")
  total_elapsed <- difftime(block_end, start_all, units = "mins")
  time_per_block <- as.numeric(total_elapsed) / i
  time_remaining <- (total_blocks - i) * time_per_block
  
  cat(sprintf("✓ Done with %s in %.1f sec (%.1f min total elapsed, ~%.1f min remaining)\n", 
              block_name, as.numeric(time_elapsed), as.numeric(total_elapsed), time_remaining))
}

# Initialize results
block_results <- data.frame()
variable_results <- data.frame()

total_blocks <- length(blocks)
start_all <- Sys.time()

for (i in seq_along(blocks)) {
  block_name <- names(blocks)[i]
  cat("\nRunning block", i, "of", total_blocks, ":", block_name, "\n")
  block_start <- Sys.time()
  
  current_block <- blocks[[block_name]]
  control_blocks <- blocks[names(blocks) != block_name]
  control_matrix <- do.call(cbind, control_blocks)
  
  cat("Block:", block_name, "- NAs:", sum(is.na(current_block)), 
      "Zero var cols:", sum(apply(current_block, 2, var, na.rm = TRUE) == 0), "\n")
  
  # Run UNCONTROLLED model
  model_uncontrolled <- tryCatch({
    capscale(dist_clean ~ ., data = current_block)
  }, error = function(e) {
    warning(paste("Uncontrolled model failed for", block_name, ":", e$message))
    return(NULL)
  })
  
  if (!is.null(model_uncontrolled)) {
    anova_uncontrolled <- tryCatch({
      anova(model_uncontrolled, permutations = 199)
    }, error = function(e) NULL)
    
    r2_uncontrolled <- RsquareAdj(model_uncontrolled)$adj.r.squared
    if (block_name %in% c('Sociocultural', 'Agriculture')) {
      block_name2 <- 'Sociocultural'
    } else if (block_name %in% c('Fermentation', 'Ingredients')) {
      block_name2 <- 'Fermentation'
    } else if (block_name %in% c('Outdoor', 'Geography')) {
      block_name2 <- 'Outdoor'
    } else if (block_name == 'Indoor') {
      block_name2 <- 'Indoor'
    } else {
      block_name2 <- 'Collection'
    }
    block_results <- rbind(block_results, data.frame(
      Block1 = block_name2,
      Block = block_name,
      Model = "Uncontrolled",
      Adj_R2 = r2_uncontrolled,
      F_value = if (!is.null(anova_uncontrolled)) anova_uncontrolled$F[1] else NA,
      P_value = if (!is.null(anova_uncontrolled)) anova_uncontrolled$`Pr(>F)`[1] else NA
    ))
    
    # Per-variable stats
    anova_terms <- tryCatch({
      anova(model_uncontrolled, by = "terms", permutations = 199)
    }, error = function(e) NULL)
    
    if (!is.null(anova_terms)) {
      total_r2 <- summary(model_uncontrolled)$constr.chi / model_uncontrolled$tot.chi
      variable_r2s <- anova_terms$"SumOfSqs" / model_uncontrolled$tot.chi
      if (block_name %in% c('Sociocultural', 'Agriculture')) {
        block_name2 <- 'Sociocultural'
      } else if (block_name %in% c('Fermentation', 'Ingredients')) {
        block_name2 <- 'Fermentation'
      } else if (block_name %in% c('Outdoor', 'Geography')) {
        block_name2 <- 'Outdoor'
      } else if (block_name == 'Indoor') {
        block_name2 <- 'Indoor'
      } else {
        block_name2 <- 'Collection'
      }
      
      temp_var_stats <- data.frame(
        Block1 = block_name2,
        Block = block_name,
        Variable = rownames(anova_terms),
        F_value = anova_terms$F,
        P_value = anova_terms$`Pr(>F)`,
        R2_contribution = variable_r2s
      )
      variable_results <- rbind(variable_results, temp_var_stats)
    }
  }
  
  # Run CONTROLLED model
  model_controlled <- tryCatch({
    capscale(dist_clean ~ . + Condition(as.matrix(control_matrix)), data = current_block)
  }, error = function(e) {
    warning(paste("Controlled model failed for", block_name, ":", e$message))
    return(NULL)
  })
  
  if (!is.null(model_controlled)) {
    anova_controlled <- tryCatch({
      anova(model_controlled, permutations = 199)
    }, error = function(e) NULL)
    
    r2_controlled <- RsquareAdj(model_controlled)$adj.r.squared
    if (block_name %in% c('Sociocultural', 'Agriculture')) {
      block_name2 <- 'Sociocultural'
    } else if (block_name %in% c('Fermentation', 'Ingredients')) {
      block_name2 <- 'Fermentation'
    } else if (block_name %in% c('Outdoor', 'Geography')) {
      block_name2 <- 'Outdoor'
    } else if (block_name == 'Indoor') {
      block_name2 <- 'Indoor'
    } else {
      block_name2 <- 'Collection'
    }
    
    block_results <- rbind(block_results, data.frame(
      Block1 = block_name2,
      Block = block_name,
      Model = "Controlled",
      Adj_R2 = r2_controlled,
      F_value = if (!is.null(anova_controlled)) anova_controlled$F[1] else NA,
      P_value = if (!is.null(anova_controlled)) anova_controlled$`Pr(>F)`[1] else NA
    ))
  }
  
  # Estimate time
  block_end <- Sys.time()
  time_elapsed <- difftime(block_end, block_start, units = "secs")
  total_elapsed <- difftime(block_end, start_all, units = "mins")
  time_per_block <- as.numeric(total_elapsed) / i
  time_remaining <- (total_blocks - i) * time_per_block
  
  cat(sprintf("✓ Done with %s in %.1f sec (%.1f min total elapsed, ~%.1f min remaining)\n", 
              block_name, as.numeric(time_elapsed), as.numeric(total_elapsed), time_remaining))
}

library(dplyr)

# Apply FDR correction block-wise for variable results
variable_results <- variable_results %>%
  group_by(Block) %>%
  mutate(
    P_adj_fdr = p.adjust(P_value, method = "fdr")
    ) %>%
  ungroup()

library(ggplot2)

ggplot(block_results, aes(x = Block, y = Adj_R2, fill = Model)) +
  geom_bar(stat = "identity", position = "dodge") +
  facet_wrap(~ Block1, scales = "free_x") +  # if you grouped blocks
  labs(title = "Variance Explained by Each Block",
       x = "Variable Block", y = "Adjusted R²") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

ggplot(variable_results, aes(x = reorder(Variable, R2_contribution), 
                             y = R2_contribution, 
                             color = Block1)) +
  geom_point(size = 3) +
  coord_flip() +
  facet_wrap(~ Block1, scales = "free_y") +
  labs(title = "Variance Contributions by Variables",
       x = "Variables", y = "R² Contribution") +
  theme_minimal()
plot(model_uncontrolled, display = "bp", main = "Ordination Plot - Full Model")

# Export results
write.csv(block_results, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/varpart/20250706_variance_partitioning_block_stats_bray_ASVs_16S.csv", row.names = FALSE)
write.csv(variable_results, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/varpart/20250706_variance_partitioning_variable_stats_bray_ASVs_16S.csv", row.names = FALSE)
#install.packages("writexl")

library(writexl)

write_xlsx(block_results, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/varpart/20250706_variance_partitioning_block_stats_bray_ASVs_16S.xlsx")
write_xlsx(variable_results, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/varpart/20250706_variance_partitioning_variable_stats_bray_ASVs_16S.xlsx")


# scipt to calculate WGCNA topologies for metabolomics -> estimate a single metabolite co-variation structure using all samples!

#install.packages(c("WGCNA", "data.table", "impute", "dynamicTreeCut"))
library(WGCNA)
library(data.table)
library(impute)

options(stringsAsFactors = FALSE)
enableWGCNAThreads()

#load the feature tables
#M <-read.table("/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/20260303_log_ms_zscored.tsv", header=TRUE, row.names=1, sep="\t", check.names = FALSE)
M <- read.table(
  "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/20260303_log_ms_zscored.tsv",
  header = TRUE,
  sep = "\t",
  check.names = FALSE,
  fill = TRUE,
  comment.char = "",
  quote = "",
  row.names=1
)

sapply(M, class) |> table()

bad_cols <- names(M)[!sapply(M, is.numeric)]
bad_cols

###### residualize the matrix: ##########################################
traits <- read.table(
  "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/20260303_trait_matrix_encoded.tsv",
  header = TRUE,
  sep = "\t",
  check.names = FALSE,
  fill = TRUE,
  comment.char = "",
  quote = "",
  row.names=1
)

# traits: samples x covariates, rownames = sample IDs matching M
######################################### do not regress anything out right now.SKIP #########################################
# choose nuisance covariates (edit this list)
nuisance_vars <- c("Latitude", "Longitude", "Elevation (m)", "Flour Type (Grain)_other", "Flour Type (Grain)_rye", "Flour Type (Grain)_spelt", "Flour Type (Grain)_wheat")
# keep only those that exist
nuisance_vars <- nuisance_vars[nuisance_vars %in% colnames(traits)]

if(length(nuisance_vars) > 0){
  X <- traits[, nuisance_vars, drop=FALSE]
  # one-hot encode factors
  X <- model.matrix(~ . , data=X)
  X <- X[, colnames(X) != "(Intercept)", drop=FALSE]
  
  # align
  common <- intersect(rownames(M), rownames(X))
  M0 <- M[common, , drop=FALSE]
  X0 <- X[common, , drop=FALSE]
  
  # residualise each metabolite
  M_res <- sapply(colnames(M0), function(feat){
    fit <- lm(M0[[feat]] ~ X0)
    resid(fit)
  })
  M_res <- as.data.frame(M_res)
  rownames(M_res) <- rownames(M0)
  
  # re-zscore columns (important)
  M <- as.data.frame(scale(M_res))
}
###########################################################################################################################

###### choose soft-thresholding power (diagnostic) -> R2 has to be ≥0.8, mean connectivity not yet fully collapsing ###################################################
powers <- c(1:20, 22, 24, 26, 28, 30)
sft <- pickSoftThreshold(M, powerVector=powers, networkType="signed", verbose=5)

par(mfrow=c(1,2))
plot(sft$fitIndices[,1],
     -sign(sft$fitIndices[,3])*sft$fitIndices[,2],
     xlab="Soft threshold (power)", ylab="Scale free topology model fit, signed R^2",
     type="n", main="Scale independence")
text(sft$fitIndices[,1],
     -sign(sft$fitIndices[,3])*sft$fitIndices[,2],
     labels=powers, cex=0.8, col="red")
abline(h=0.8, col="blue", lty=2)

plot(sft$fitIndices[,1],
     sft$fitIndices[,5],
     xlab="Soft threshold (power)", ylab="Mean connectivity",
     type="n", main="Mean connectivity")
text(sft$fitIndices[,1], sft$fitIndices[,5], labels=powers, cex=0.8, col="red")
abline(h=10, col="blue", lty=2)

#lowest power where singed R2 ≥0.8: 9, and for 9 the mean connectivity also remains ≥10 -> take 9 as power
#### build network, detect modules: ###################################################

softPower <- sft$powerEstimate

#it assigned 1 based on diagnostics, therefore overwrite to 9 based on diagnostics, 9 makes sense
softPower <- 9

#########################################################################################
adj <- adjacency(M, power=softPower, type="signed")
TOM <- TOMsimilarity(adj, TOMType="signed")
dissTOM <- 1 - TOM

geneTree <- hclust(as.dist(dissTOM), method="average")
module_size_table <- function(colors){
  tab <- sort(table(colors), decreasing=TRUE)
  data.frame(module=names(tab), size=as.integer(tab), stringsAsFactors=FALSE)
}

eigengene_cor_summary <- function(MEs){
  C <- cor(MEs, use="p")
  diag(C) <- NA
  vals <- C[upper.tri(C)]
  vals <- vals[!is.na(vals)]
  data.frame(
    n_pairs = length(vals),
    mean = mean(vals),
    median = median(vals),
    p90 = quantile(vals, 0.90),
    p95 = quantile(vals, 0.95),
    max = max(vals),
    frac_gt_0.75 = mean(vals > 0.75),
    frac_gt_0.80 = mean(vals > 0.80),
    frac_gt_0.90 = mean(vals > 0.90)
  )
}


# --- dynamic cut once ---
minModuleSize <- 3   # recommend 10 or 20 (3 is rarely defensible)
deepSplit <- 2
pamRespectsDendro <- FALSE

dynamicMods <- cutreeDynamic(
  dendro=geneTree, distM=dissTOM,
  deepSplit=deepSplit, pamRespectsDendro=pamRespectsDendro,
  minClusterSize=minModuleSize
)
dynamicColors <- labels2colors(dynamicMods)

ME_dyn <- moduleEigengenes(M, colors=dynamicColors)$eigengenes

pre_sizes <- module_size_table(dynamicColors)
pre_cor_summary <- eigengene_cor_summary(ME_dyn)

# --- grid of merge cut heights ---
merge_grid <- c(0.15, 0.20, 0.25, 0.30)

merge_summaries <- list()
all_module_maps <- list()
all_MEs <- list()

for (h in merge_grid){
  merge <- mergeCloseModules(M, dynamicColors, cutHeight=h, verbose=0)
  colors_m <- merge$colors
  MEs_m <- merge$newMEs
  
  post_sizes <- module_size_table(colors_m)
  post_cor_summary <- eigengene_cor_summary(MEs_m)
  
  merge_summaries[[as.character(h)]] <- data.frame(
    mergeCutHeight = h,
    n_modules_pre = nrow(pre_sizes),
    n_modules_post = nrow(post_sizes),
    min_size_post = min(post_sizes$size),
    median_size_post = median(post_sizes$size),
    max_size_post = max(post_sizes$size),
    pre_cor_mean = pre_cor_summary$mean,
    post_cor_mean = post_cor_summary$mean,
    pre_frac_gt_0.80 = pre_cor_summary$frac_gt_0.80,
    post_frac_gt_0.80 = post_cor_summary$frac_gt_0.80
  )
  
  all_module_maps[[as.character(h)]] <- colors_m
  all_MEs[[as.character(h)]] <- MEs_m
}

merge_summary_df <- do.call(rbind, merge_summaries)
merge_summary_df


plot(merge_summary_df$mergeCutHeight, merge_summary_df$n_modules_post, type="b",
     xlab="mergeCutHeight", ylab="# modules (post-merge)",
     main="Module count vs mergeCutHeight")

par(mfrow=c(2,2))
hist(cor(ME_dyn, use="p")[upper.tri(cor(ME_dyn, use="p"))],
     breaks=30, main="ME corr (pre-merge)", xlab="cor")


for(h in merge_grid){
  MEs_m <- all_MEs[[as.character(h)]]
  C <- cor(MEs_m, use="p"); diag(C) <- NA
  vals <- C[upper.tri(C)]; vals <- vals[!is.na(vals)]
  hist(vals, breaks=30, main=paste0("ME corr (h=", h, ")"), xlab="cor")
}
par(mfrow=c(1,1))
#########################################################################################

# now choose the tree cutting -->> 0.25 looks defensible
minModuleSize <- 3
dynamicMods <- cutreeDynamic(dendro=geneTree, distM=dissTOM,
                             deepSplit=2, pamRespectsDendro=FALSE,
                             minClusterSize=minModuleSize)

dynamicColors <- labels2colors(dynamicMods)

# Merge close modules
MEList <- moduleEigengenes(M, colors=dynamicColors)
MEs <- MEList$eigengenes
MEDiss <- 1 - cor(MEs)
METree <- hclust(as.dist(MEDiss), method="average")
mergeCutHeight <- 0.25  # typical
merge <- mergeCloseModules(M, dynamicColors, cutHeight=mergeCutHeight, verbose=3)

moduleColors <- merge$colors
MEs <- merge$newMEs

# Plot dendrogram + colors
plotDendroAndColors(geneTree, moduleColors, "Modules",
                    dendroLabels=FALSE, hang=0.03,
                    addGuide=TRUE, guideHang=0.05)

###################################################################################################
h_final <- 0.25
moduleColors <- all_module_maps[[as.character(h_final)]]
MEs <- all_MEs[[as.character(h_final)]]

# 1) metabolite -> module
module_map <- data.frame(
  metabolite = colnames(M),
  module_color = moduleColors,
  stringsAsFactors=FALSE
)
write.table(module_map, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_metabolite_module_map.tsv", sep="\t", quote=FALSE, row.names=FALSE)

# 2) module eigengenes
write.table(MEs, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_module_eigengenes.tsv", sep="\t", quote=FALSE, col.names=NA)

# 3) kME (module membership strength)
kME <- signedKME(M, MEs, outputColumnName="kME")
kME_df <- cbind(metabolite=rownames(kME), kME)
write.table(kME_df, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_kME.tsv", sep="\t", quote=FALSE, row.names=FALSE)

# 4) module sizes
sizes <- module_size_table(moduleColors)
write.table(sizes, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_module_sizes.tsv", sep="\t", quote=FALSE, row.names=FALSE)

# 5) metabolites per module:
topN <- 300 #just all of them, and since one cluster has nearly 300, put 300
top_list <- list()

for(mod in unique(moduleColors)){
  if(mod == "grey") next
  colname <- paste0("kME", mod)
  if(!(colname %in% colnames(kME))) next
  
  inMod <- moduleColors == mod
  ord <- order(abs(kME[inMod, colname]), decreasing=TRUE)
  mets <- rownames(kME)[inMod][ord][1:min(topN, sum(inMod))]
  
  top_list[[mod]] <- data.frame(
    module_color = mod,
    metabolite = mets,
    kME = kME[mets, colname],
    stringsAsFactors=FALSE
  )
}

top_df <- do.call(rbind, top_list)
write.table(top_df, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_top_metabolites_per_module.tsv", sep="\t", quote=FALSE, row.names=FALSE)


#### module-class associations (and other covariates) ###################################################
traits <- read.table(
  "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/20260303_trait_matrix_encoded_reduced.tsv",
  header = TRUE,
  sep = "\t",
  check.names = FALSE,
  fill = TRUE,
  comment.char = "",
  quote = "",
  row.names=1
)


# Example: cluster as factor, one-hot encode
traitMat <- copy(traits)

# Align with MEs
common <- intersect(rownames(MEs), rownames(traitMat))
MEs2 <- MEs[common, ]
traitMat2 <- traitMat[common, ]

moduleTraitCor <- cor(MEs2, traitMat2, use="p")
moduleTraitP <- corPvalueStudent(moduleTraitCor, nrow(MEs2))


# BH-FDR across all tests
pvec <- as.vector(moduleTraitP)
qvec <- p.adjust(pvec, method="BH")
moduleTraitQ <- matrix(qvec, nrow=nrow(moduleTraitP), ncol=ncol(moduleTraitP))
rownames(moduleTraitQ) <- rownames(moduleTraitP)
colnames(moduleTraitQ) <- colnames(moduleTraitP)

write.table(moduleTraitCor, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_module_trait_cor.tsv", sep="\t", quote=FALSE, col.names=NA)
write.table(moduleTraitP, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_module_trait_p.tsv", sep="\t", quote=FALSE, col.names=NA)
write.table(moduleTraitQ, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_module_trait_q.tsv", sep="\t", quote=FALSE, col.names=NA)

# Heatmap with p-values
textMatrix <- paste(signif(moduleTraitCor, 2), "\n(",
                    signif(moduleTraitP, 1), ")", sep="")
labeledHeatmap(Matrix=moduleTraitCor,
               xLabels=colnames(traitMat2),
               yLabels=colnames(MEs2),
               ySymbols=colnames(MEs2),
               colorLabels=FALSE,
               colors=blueWhiteRed(50),
               textMatrix=textMatrix,
               setStdMargins=FALSE,
               cex.text=0.6,
               main="Module–class relationships (cor and p)")

### save the outputs (source data) #################################################
write.table(moduleColors, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_module_colors.tsv", sep="\t", quote=FALSE, col.names=NA)


C <- cor(MEs, use="p")
diag(C) <- NA
vals <- C[upper.tri(C)]
cat("Frac |cor| > 0.8:", mean(abs(vals) > 0.8), "\n")
cat("Max |cor|:", max(abs(vals), na.rm=TRUE), "\n")



### hub metabolites per module (kME) + intramodular connectivity #################################################
kME <- signedKME(M, MEs, outputColumnName="kME")
write.table(kME, "/Users/meyeanni/Desktop/git_sourdough/SourdoughFlow/LP5/Citizen_reports/LP5_LP7_integration/stats/community_types/WGCNA/wgcna_kME.tsv", sep="\t", quote=FALSE, col.names=NA)

# Top hubs in a module (e.g., "blue")
module <- "blue"
inMod <- moduleColors == module
topHub <- sort(kME[inMod, paste0("kME", module)], decreasing=TRUE)[1:20]
topHub





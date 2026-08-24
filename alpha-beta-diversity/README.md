# Alpha and beta diversity

This folder documents alpha- and beta-diversity analyses for the HealthFerm sourdough microbiome. The notebooks test metadata associations with bacterial 16S and fungal ITS alpha diversity, run beta-diversity PERMANOVA and Mantel analyses, export distance matrices for R, and visualize variance-partitioning outputs for manuscript figures.

## Notebook flow

1. `1_16S_alpha_diversity_stats.ipynb` and `1_ITS_alpha_diversity_stats.ipynb` join ASV, OTU, and k-mer alpha-diversity metrics to metadata, then test categorical and numerical metadata associations.
2. `2_16S_beta_diversity_stats.ipynb` and `2_ITS_beta_diversity_stats.ipynb` run beta-diversity PERMANOVA, ordination visualizations, and Mantel tests for bacterial and fungal distance matrices.
3. `2.1_16S_beta_diversity_stats_with_hub.ipynb` and `2.1_ITS_beta_diversity_stats_with_hub.ipynb` repeat the beta-diversity workflows with hub-related metadata variables included.
4. `3_exporting_betadiv_metrics_16S.ipynb`, `3_exporting_betadiv_metrics_16S_lab_aab.ipynb`, `3_exporting_betadiv_metrics_ITS.ipynb`, and `3_exporting_betadiv_metrics_ITS_sac_deb.ipynb` export and filter QIIME 2 distance matrices for use in R-based variance partitioning.
5. `5_variance_partitioning_visuals.ipynb` visualizes block-wise variance-partitioning outputs across bacterial, fungal, fermentation-relevant, and metabolomics distance metrics.
6. `6_variance_partitioning_visuals_alpha_beta_div_16S.ipynb` and `6_variance_partitioning_visuals_alpha_beta_div_ITS.ipynb` combine alpha-diversity partial R2 plots with beta-diversity variance-partitioning visuals for selected metadata blocks.

## R scripts

The `4_variance_partitioning_*.R` scripts run vegan-based block-wise variance partitioning for Bray-Curtis or Jaccard distance matrices across ASV, OTU, and k-mer representations. Separate scripts cover 16S, ITS, and fermentation-relevant subsets such as Lactobacillales/Acetobacterales and Saccharomycetales/Debaryomycetales. Their block-level and variable-level outputs are used by the variance-partitioning visualization notebooks.

## Notes for reuse

Notebook outputs are included as examples of expected result formats and figure appearance. Several steps depend on local LP5/LP7 integration paths, QIIME 2 artifacts, exported distance matrices, metadata block files, R packages such as `vegan` and `tidyverse`, manual filtering choices, exploratory plotting branches, and manually selected variables for final figures. When rerunning, verify sample-ID normalization, excluded technical variables, rarefaction-depth-specific paths, metadata block definitions, and which hub-inclusive analyses are intended for the target comparison.

# Metabolomics analysis

This folder contains the LC-MS metabolomics workflows used to prepare feature tables, calculate alpha- and beta-diversity statistics, and summarize variance-partitioning results for the HealthFerm sourdough samples.

## Notebook flow

1. `1_data_prep_MS.ipynb` imports the normalized LC-MS feature table, checks sample IDs against metadata, creates TSS, log, and z-score transformed feature tables, computes Euclidean distance matrices, and exports Europe-filtered distance matrices.
2. `2_MS_alpha_diversity_stats.ipynb` derives metabolomics richness, evenness, and Shannon metrics and tests associations with categorical and numerical metadata variables.
3. `3_MS_beta_diversity_stats.ipynb` runs PERMANOVA, ordination plotting, and Mantel tests for the metabolomics distance matrices.
4. `5_variance_partitioning_visuals_alpha_beta_div_metabolites.ipynb` visualizes metabolomics alpha- and beta-diversity variance-partitioning outputs and compares selected metadata-block variables.

## R scripts

The `4_variance_partitioning_*.R` scripts run vegan-based variance partitioning for metabolomics distance matrices using TSS- or log-transformed inputs and alternative metadata block definitions. These include variants with or without outdoor/environment blocks and variants that combine metabolomics with fungal and bacterial composition blocks. Their outputs feed the variance-partitioning visualization notebook.

`6_WGCNA_metabolome.R` runs a WGCNA workflow on the z-scored log metabolomics table to estimate metabolite co-variation modules, inspect soft-thresholding and module-merging diagnostics, export module assignments, eigengenes, module sizes, top metabolites per module, and module-trait association tables.

## Notes for reuse

Notebook outputs are included as examples of expected result formats and figure appearance. Before rerunning, verify the LC-MS feature-table version, normalization choice, sample-ID corrections, Europe filtering, metadata block files, WGCNA input tables, local path assumptions, and required Python, QIIME 2, scikit-bio, R/vegan, and R/WGCNA dependencies.

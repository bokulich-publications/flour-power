# Metabolomics analysis

This folder contains the LC-MS metabolomics workflows used to prepare feature tables, calculate alpha- and beta-diversity statistics, and summarize variance-partitioning results for the HealthFerm sourdough samples.

## Notebook flow

| Stage | Files | Purpose and dependencies |
| --- | --- | --- |
| 1. Feature preparation | [Metabolomics tables and distances](1_data_prep_MS.ipynb) | Read the already normalized source table, fill missing values with zero, inspect/manual-correct IDs, apply TSS/log/z-score branches, and calculate/filter Euclidean matrices. Review the export mismatch below. |
| 2. Alpha diversity | [MS alpha associations](2_MS_alpha_diversity_stats.ipynb) | Join metabolomics and microbial metadata, calculate TSS-based feature richness/evenness/Shannon, export combined metadata, and test categorical/numerical associations. |
| 3. Beta diversity | [MS beta associations](3_MS_beta_diversity_stats.ipynb) | Read filtered TSS, nominal z-score, and log matrices; run PERMANOVA, PCoA overlays, and Mantel tests. |
| 4. Variance partitioning | `4_variance_partitioning_*.R` | Use selected distances and preprocessed metadata blocks, including alternative environmental/microbiome definitions, to export fractions and predictor statistics. |
| 5. Alpha/beta effect figures | [Metabolomics block comparisons](5_variance_partitioning_visuals_alpha_beta_div_metabolites.ipynb) | Fit alpha partial R² against imputed predictors and compare R-generated beta contributions. Opening ordering checks also require precomputed bacterial/fungal and MS alpha statistics. |
| 6. Co-variation modules | [WGCNA script](6_WGCNA_metabolome.R) | Use separately staged z-scored log metabolomics and encoded trait tables to estimate modules, eigengenes, and module–trait associations. |

Metadata blocks come from [geodata and metadata preparation](../geodata-retrieval-and-metadata/README.md); microbial comparison statistics for notebook 5 come from [alpha/beta diversity](../alpha-beta-diversity/README.md). The numbered stages include parallel branches and precomputed/manual handoffs rather than one automatic end-to-end run.

## R scripts

The `4_variance_partitioning_*.R` scripts use vegan, preprocessed metadata blocks, and imputed predictors to compare TSS/log distance variants. Alternatives omit the outdoor block or combine environmental, sociocultural, fermentation, and fungal/bacterial composition blocks. Inspect the selected `X1`–`X4` definitions and actual output paths for each variant.

[4_variance_partitioning_metabolites_log.R](4_variance_partitioning_metabolites_log.R) writes the `20250706_..._metabolites_log` result tables and `imputed_predictors_for_python_metabolites_log.tsv` read by notebook 5. The similarly named [4_variance_partitioning_log.R](4_variance_partitioning_log.R) is another variant with different exports. Some scripts share output filenames, including `metabolites_tss_controlled.xlsx` and the `bact_fungi_outdoor_indoor` tables; filenames alone do not identify the analysis that produced them.

WGCNA reads `20260303_log_ms_zscored.tsv` and encoded trait tables from `stats/community_types/`. Its nuisance-regression block remains active when the selected covariates exist, despite the nearby “SKIP” comment. The script fixes soft power to 9, minimum module size to 3, and merge height to 0.25 after diagnostic trials. Outputs under `stats/community_types/WGCNA/` include module maps, eigengenes, membership, sizes, top metabolites, and trait correlations/p-values with BH-FDR across the collected module–trait tests.

## Notes for reuse

- Set local LP5/LP7 integration paths and verify the source normalization, metadata versions, manual sample-ID corrections, and sample intersections. TSS is sample-wise intensity scaling; log uses `log(x + 1)`; standardization is feature-wise across samples. The three-sample prevalence cutoff is an analysis choice, and these cells do not rarefy reads.
- Notebook 1 computes a z-score-only table, but its `_z.csv` export currently writes the earlier log-plus-z-score table. This mismatch is annotated without a code change; verify the file's contents before interpreting downstream nominal z-score results.
- Distance exports initially write under `metabolomics/`, while subsequent filtering reads `metabolomics/distance_matrices/`; the TSS filename also changes `_TSS` to `_tss`. Stage the intended files explicitly. Filtering retains collected samples and excludes the United States and United Kingdom, then reuses the first matrix's `common_ids` for the other variants.
- Alpha tests apply FDR within each metric; pairwise contrasts iterate over the full current overall-results table. Correlation corrections are separate by metric and method. Beta PERMANOVA/Mantel corrections operate within each distance metric. Predictor lists and later display filters can differ, so retain the selected fields and correction family with each export.
- Notebook 3 repeats the same MS matrices under bacterial/fungal/metadata suffixes to select PCoA overlay tables. Those suffixes do not create new biological distances. The exploratory PCoA/UMAP/t-SNE block is commented out, and later cells change directories and reload dated statistics.
- Notebook 5 uses manually selected predictor dictionaries after its initial consensus ranking. Alpha signs come from marginal contrasts/correlations, combined with within-block partial R² magnitudes; beta FDR is recomputed on the displayed subset. Its two beta paths currently name the same file, and only the first beta plot is active.
- Review active R definitions, imputation, residualization, sample alignment, and output paths before selecting a script. Dependencies vary by stage and include pandas, SciPy/statsmodels, scikit-bio, plotting/Excel tools, QIIME 2 imports, and R packages such as vegan, missForest, writexl, and WGCNA. Saved outputs and retained plot variants record earlier analysis states.

# Alpha and beta diversity

This folder documents alpha- and beta-diversity analyses for the HealthFerm sourdough microbiome. The notebooks test metadata associations with bacterial 16S and fungal ITS diversity, export distance matrices for R, and visualize variance-partitioning results. A separate cross-layer analysis tests community-class associations with metabolite, sensory, acidity, and pathway profiles.

## Notebook flow

| Stage | Files | Purpose and dependencies |
| --- | --- | --- |
| 1. Alpha diversity | [16S](1_16S_alpha_diversity_stats.ipynb), [ITS](1_ITS_alpha_diversity_stats.ipynb) | Join ASV, OTU, and k-mer richness, evenness, and Shannon metrics to metadata; run Kruskal–Wallis, pairwise Mann–Whitney, and numerical correlation tests. Run 16S first: ITS reads its exported metadata and writes the combined table. |
| 2. Beta diversity | [16S](2_16S_beta_diversity_stats.ipynb), [ITS](2_ITS_beta_diversity_stats.ipynb) | Load precomputed Bray–Curtis/Jaccard matrices, run categorical PERMANOVA and numerical Mantel tests, and plot ordinations and association summaries. |
| 2.1. Include collection hub | [16S with hub](2.1_16S_beta_diversity_stats_with_hub.ipynb), [ITS with hub](2.1_ITS_beta_diversity_stats_with_hub.ipynb) | Include `Sample Collection Hub` in the categorical predictor list. These are alternative analyses to stage 2. |
| 3. Export matrices | [All 16S](3_exporting_betadiv_metrics_16S.ipynb), [16S LAB/AAB](3_exporting_betadiv_metrics_16S_lab_aab.ipynb), [all ITS](3_exporting_betadiv_metrics_ITS.ipynb), [ITS Sac/Deb](3_exporting_betadiv_metrics_ITS_sac_deb.ipynb) | Export QIIME 2 distance matrices, filter samples, and write TSV inputs for the R scripts. |
| 4. Variance partitioning | `4_variance_partitioning_*.R` | Analyze the exported distances with metadata predictor blocks; produce block/variable statistics and figures. |
| 5. Variance-partitioning figures | [Overview and per-variable plots](5_variance_partitioning_visuals.ipynb) | Compare bacterial, fungal, fermentation-relevant, and metabolomics results. Opening cells retain plot prototypes; metric-by-metric figures start at “Final plotting approach”. |
| 6. Alpha/beta effect plots | [16S](6_variance_partitioning_visuals_alpha_beta_div_16S.ipynb), [ITS](6_variance_partitioning_visuals_alpha_beta_div_ITS.ipynb) | Combine within-block alpha partial R² with R-generated beta contributions. Require the combined alpha metadata, beta result CSVs, and imputed predictor TSVs from the matching Bray–Curtis k-mer R scripts. |
| 7. Community-class associations across layers | [Cross-layer PERMANOVA](7_permanovas_over_metabolome_fruitiness_trp_pathways.ipynb) | Compute Euclidean distances for metabolite, WGCNA module, aromatic-amino-acid pathway, aroma, fruity-descriptor, and acidity layers; test the metadata `Class` grouping and assemble an R² comparison. Requires separately prepared metabolomics, functional, sensory, and class tables. |

The numbers group related workflows; not every notebook is a mandatory step in one sequential run. QIIME 2 diversity artifacts and metadata are prepared upstream.

## R scripts

The `4_variance_partitioning_*.R` scripts run vegan-based variance partitioning for Bray–Curtis or Jaccard matrices across ASV, OTU, and k-mer representations. Separate scripts cover 16S, ITS, and fermentation-relevant subsets: Lactobacillales/Acetobacterales (LAB/AAB) and Saccharomycetales/Debaryomycetales (Sac/Deb).

Inputs include `filtered_distance_matrix.tsv` files from stage 3 and preprocessed metadata blocks under `important_metadata/`. Outputs include fraction, block, and variable statistics under `stats/varpart/` and figures under `Figs/varpart/`. The Bray–Curtis k-mer 16S/ITS scripts also export `imputed_predictors_for_python_*.tsv` for stage 6. Metabolomics result tables read by stage 5 must be supplied separately; this folder's R scripts cover amplicon matrices.

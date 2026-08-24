# Sourdough community types

This folder contains workflows for defining and interpreting sourdough community types from bacterial and fungal community profiles, then testing their ecological, geographic, shipping, taxonomic, metabolomic, and predictive associations.

## Notebook flow

1. `1_sourdough_community_clusters_ferm.ipynb` defines five sourdough community classes from combined fermentative 16S and ITS relative-abundance profiles and exports cluster-aware metadata and feature summaries.
2. `2_16S_beta_diversity_cluster_types.ipynb`, `2_ITS_beta_diversity_cluster_types.ipynb`, and `2_16S_ITS_beta_diversity_cluster_types.ipynb` test class-level beta-diversity separation with PERMANOVA, PERMDISP, and ordination plots.
3. `3_16S_alpha_diversity_cluster_types.ipynb` and `3_ITS_alpha_diversity_cluster_types.ipynb` compare alpha-diversity metrics across community classes.
4. `4_16S_ferm_ancombc2.ipynb`, `4_16S_all_ancombc2.ipynb`, `4_ITS_ferm_ancombc2.ipynb`, and `4_ITS_all_ancombc2.ipynb` run ANCOM-BC2 one-vs-rest class comparisons for fermentative taxa and all taxa.
5. `5_sourdough_class_predictions_all_layers.ipynb` and `5_sourdough_class_predictions_all_layers_ferm_metadata.ipynb` predict community classes from metadata, metabolomics, bacterial, and fungal feature layers using nested cross-validation.
6. `6_shipping_conditions_cluster_types.ipynb` summarizes community classes across sample receipt timing, shipping duration, hub temperature, and distance to collection hub.
7. `7_biogeography_cluster_types.ipynb` maps community classes, tests geographic enrichment, and models class probabilities across the sampled European domain.

## Notes for reuse

Notebook outputs are included as examples of expected result formats and figure appearance. Before rerunning, verify the selected five-class solution, cluster metadata exports, 16S and ITS feature-table versions, metabolomics table paths, ANCOM-BC2/QIIME 2 inputs, local path assumptions, and Python geospatial, scikit-bio, scikit-learn, SHAP, and plotting dependencies.

# Biogeography

This folder documents analyses of geographic, seasonal, and substrate-associated structure in the HealthFerm sourdough microbiome and metabolome. The notebooks cover country and flour-type prediction, distance-decay analyses, local spatial autocorrelation, and seasonal diversity fluctuation models used for manuscript figures and supporting analyses.

## Notebook flow

| Analysis | Notebooks | Purpose |
| --- | --- | --- |
| Country/flour-type prediction | [All taxa](1_country_predictions_all_layers.ipynb), [fermentation-relevant microbiome](1_country_predictions_all_layers_ferm_rel_microbiome.ipynb) | Compare metadata, bacterial, fungal, metabolomics, and combined predictors using five-fold stratified random-forest evaluation and separate SHAP interpretation fits. |
| Geographic distance–dissimilarity | [Bacteria](2_distance_decay_bacteria.ipynb), [fungi](2_distance_decay_fungi.ipynb), [integrated microbiome](2_distance_decay_integrated_microbiome.ipynb), [metabolomics](2_distance_decay_MS.ipynb) | Compare great-circle distances with precomputed biological matrices using fit summaries, Mantel tests, confounder-adjusted branches, and exploratory spatial-scale checks. |
| Local spatial autocorrelation | [16S](3_autocorrelations_16S.ipynb), [ITS](3_autocorrelations_ITS.ipynb) | Calculate Local Moran's I on neighborhood mean dissimilarity, summarize significant sample locations across radii, and explore maps and regional indicators. |
| Earlier seasonal trials | [Initial modeling attempts](4_seasonal_diversity_fluctuation_modelling.ipynb) | Preserve initial Fourier, curve-fit, and per-sample attempts that were superseded by the later workflow. |
| Seasonal models and figures | [Residual and modulation modeling](4_seasonal_diversity_fluctuation_modeling_with_residual_modeling.ipynb) | Compare monthly fits, equal-month weighting, residualization, driver screening, and selected numerical/categorical modulation plots. |

These analysis families are parallel workflows. They use separately prepared metadata, [diversity artifacts](../alpha-rarefactions/README.md), annotated species tables, metabolomics tables, and, for selected seasonal plots, community-cluster labels. Set the local LP5/LP7 integration directory and verify dated input files before running individual sections.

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

## Notes for reuse

- Prediction notebooks align the shared sample set across layers, transform microbial abundances with CLR, and use the log metabolomics table directly. The active evaluation uses a single five-fold stratified loop with feature selection refitted inside training folds; it has no inner tuning loop. SHAP uses separate full-data fits. Review target/predictor lists, rare-class filtering, and each `X0` assignment. The final macro/micro comparison workbooks are separately compiled inputs.
- The geographic analyses use the recorded `Longitude > -50` filter; verify its sample scope and complete coordinates for new data. Align biological and geographic matrices by ordered sample IDs. Geographic distances are in kilometers; metric-specific intersections can change sample sets.
- Distance-decay notebooks retain raw and nuisance-distance residual branches. Both CSV filename variants export the active `results_df`, so preserve the corresponding model state before saving. In spatial-scale helpers, Mantel tests use full submatrices of samples represented by a pair/radius mask, while pair bootstraps use bin-restricted entries. Interpret these summaries according to those different selections.
- Local Moran analyses test per-sample neighborhood mean dissimilarity. FDR is applied within each metric/radius across valid samples; the summary column `Significant Regions` counts significant sample locations. KDE maps and later regional ASV/species tests are exploratory branches with their own grouping, thresholds, and correction choices.
- Seasonal models use `Sample Received Month`. Check monthly coverage, missing-data retention, chosen confounders, and whether the active `raw_df` contains adjusted values. The retained modulation helpers and selected metric/driver exports are labeled in the later notebook; earlier split and Lotka–Volterra-style trials remain for reference.
- Outputs are generally written under `stats/biogeography/`, `Figs/biogeography/`, `stats/seasonality/`, or `Figs/seasonal_models/`. Check each actual path, dated input, and active helper definition. Dependencies vary by notebook and include QIIME 2, scikit-learn/SHAP, scikit-bio, statsmodels, and geospatial packages such as GeoPandas, libpysal, and esda. Saved figures and outputs record earlier runs; annotations do not establish that every retained exploratory branch runs from a fresh kernel.

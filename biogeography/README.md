# Biogeography

This folder documents analyses of geographic, seasonal, and substrate-associated structure in the HealthFerm sourdough microbiome and metabolome. The notebooks cover country and flour-type prediction, distance-decay analyses, local spatial autocorrelation, and seasonal diversity fluctuation models used for manuscript figures and supporting analyses.

## Notebook flow

1. `1_country_predictions_all_layers.ipynb` predicts sample country of origin and reduced flour type from metadata, bacterial and fungal microbiome features, metabolomics features, and integrated feature sets.
2. `1_country_predictions_all_layers_ferm_rel_microbiome.ipynb` repeats the prediction workflow using fermentation-relevant bacterial and fungal taxa, while keeping metadata and metabolomics layers comparable to the all-taxa analysis.
3. `2_distance_decay_bacteria.ipynb`, `2_distance_decay_fungi.ipynb`, `2_distance_decay_integrated_microbiome.ipynb`, and `2_distance_decay_MS.ipynb` test distance-decay relationships between geographic distance and bacterial, fungal, integrated microbiome, or metabolomics dissimilarity matrices.
4. `3_autocorrelations_16S.ipynb` and `3_autocorrelations_ITS.ipynb` run Local Moran's I spatial autocorrelation analyses, map significant beta-diversity clusters, and explore geographically enriched ASVs or species.
5. `4_seasonal_diversity_fluctuation_modelling.ipynb` records early seasonal diversity modelling attempts that were later superseded but retained for provenance.
6. `4_seasonal_diversity_fluctuation_modeling_with_residual_modeling.ipynb` contains the main seasonal alpha-diversity workflow, including unequal-sampling correction, confounder residualization, driver screening, and final seasonal modulation plots.

## Notes for reuse

Notebook outputs are included as examples of expected result formats and figure appearance. Several cells depend on local paths, QIIME 2 artifacts, intermediate statistics folders, optional Python packages, exploratory branches, manual interpretation notes, and manuscript-specific plotting decisions. When rerunning, verify file paths, sample-ID normalization, metadata column names, distance-matrix availability, and which exploratory sections are intended for reproduction versus provenance only.

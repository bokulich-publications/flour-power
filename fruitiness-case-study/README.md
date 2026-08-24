# Fruitiness case study

This folder documents the fruitiness-focused sensory case study for HealthFerm sourdoughs. The analyses define the fruity/non-fruity phenotype, prepare annotated multi-omics feature tables, run prediction and mixOmics integrations, and explore fungal enrichments, diversity patterns, and spatial structure linked to fruitiness.

## Notebook flow

1. `1_sensory_case_studies_integrations.ipynb` screens sensory variables, defines the combined fruity/vegetal aroma proxy, creates binary fruitiness labels, and prepares annotated metabolomics and KO tables for integration.
2. `2_fruitiness_predictions.ipynb` and `2_fruitiness_predictions2.ipynb` test targeted fungal associations and build multi-layer random-forest models for fruitiness prediction using microbiome, metabolomics, KO, and metadata feature blocks.
3. `4_mixOMICS_sensory_case_study_fruity_visuals.ipynb` imports mixOmics outputs from R and generates component-score and feature-coordinate visualizations for fruity versus non-fruity samples.
4. `5_fruitiness_predictions_WA_MS_presence.ipynb` predicts presence and abundance-threshold classes for `Wickerhamomyces anomalus` and `Monosporozyma servazzii`, while removing the target taxa from fungal predictors to avoid leakage.
5. `6_enrichments_fruity_fungi.ipynb` maps sampling-corrected KDE enrichment surfaces for fruitiness-associated fungal species.
6. `7_fruitiness_diversity_multi_omics.ipynb` tests fruitiness, fruity-associated fungi, and aroma variables against community classes and multi-omics beta-diversity using PERMANOVA, PERMDISP, ordination plots, and enrichment screens.
7. `8_autocorrelations_fruitiness.ipynb` builds sensory dissimilarity matrices from fruity and vegetal aroma variables and evaluates their spatial autocorrelation with Local Moran's I.

## R scripts

The `3_mixOMICS_*.R` scripts run mixOmics fruitiness integrations under different feature-table and preprocessing choices, including all taxa versus fermentation-relevant taxa, collapsed versus non-collapsed ASV labels, with or without covariate adjustment, and with or without CLR-style preprocessing. Their exported coordinates and summaries are used by the mixOmics visualization notebook.

## Notes for reuse

Notebook outputs are included as examples of expected result formats and figure appearance. Several steps depend on local LP5/LP7 integration paths, QIIME 2 outputs, metadata exports, mixOmics R package setup, metabolomics annotations, KO prediction tables, manual checks, exploratory branches, and manually selected fruitiness thresholds. When rerunning, verify sample-ID normalization, target-label definitions, feature-table versions, covariate choices, and which exploratory sections are intended for reproduction versus provenance only.

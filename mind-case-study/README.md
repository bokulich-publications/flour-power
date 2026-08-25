# MIND case study

This folder contains notebooks for the MIND case study, which integrates predicted microbial functions, metabolomics features, metadata, and spatial analyses around tryptophan metabolism, synaptic pathways (short MIND = Microbial Indicators of Neuroactive Derivatives).

## Notebook flow

1. `1_neuro_case_study_integrations_intelligrate_outputs_KOs.ipynb` builds KO-based MIND, T-MIND, and S-MIND scores from Intelligrate outputs, integrates them with neuroactive metabolite scores, tests pairwise associations, and exports categorized metadata.
2. `2_neuro_case_study_integrations_intelligrate_outputs_PWYs.ipynb` repeats the MIND-score construction and integration workflow for KEGG pathway-level Intelligrate outputs.
3. `3_MIND_predictions_all_layers_intelligrate_outputs_KOs.ipynb` predicts KO-derived MIND categories from metadata, metabolomics, bacterial, and fungal feature layers using nested cross-validation.
4. `4_MIND_predictions_all_layers_intelligrate_outputs_PWYs.ipynb` repeats the multi-layer prediction workflow for pathway-derived MIND categories.
5. `5_autocorrelations_MINDness.ipynb` explores spatial autocorrelation of MIND-related functional profiles and tests approaches for identifying geographic indicator ASVs and species.

## Notes for reuse

Notebook outputs are included as examples of expected result formats and figure appearance. Before rerunning, verify the manual thresholds, Intelligrate KO/PWY outputs, neuroactive metabolite annotations, merged metadata versions, feature-table paths, taxonomy files, local path assumptions, and required Python geospatial, scikit-bio, scikit-learn, and plotting dependencies.

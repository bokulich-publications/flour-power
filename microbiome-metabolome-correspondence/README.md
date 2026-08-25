# Microbiome-metabolome correspondence

This folder contains notebooks that compare microbiome beta-diversity spaces with metabolomics distance spaces, then extend the ITS analysis with fungal trait annotations and enrichment tests.

## Contents

1. `1_metabolome_microbiome_disparity.ipynb` compares separate 16S, ITS, and metabolomics distance matrices. It computes PCoA ordinations, aligns shared samples, runs Procrustes permutation tests, and summarizes disparity patterns with heatmaps.
2. `2_metabolome_combined_microbiome_disparity.ipynb` combines 16S and ITS feature tables before comparison with metabolomics. It evaluates both equal bacteria/fungi weighting and CFU-based weighting, then repeats distance, PCoA, Procrustes, and heatmap summaries.
3. `3_ITS_q2_fungal_traits_diversity.ipynb` links ITS features to q2-fungal-traits metadata. It reannotates feature IDs, summarizes fungal growth forms, clusters samples by growth-form composition, and tests associations with sample metadata.
4. `4_ITS_q2_fungal_traits_enrichments_no_norm.ipynb` tests fungal growth-form enrichments without additional normalization. It focuses on filamentous fungi and yeasts across country and flour metadata, with follow-up correlations for enriched taxa.

## Notes for reuse

Notebook outputs are included as examples of expected Procrustes summaries, heatmaps, fungal-trait tables, and enrichment/correlation result formats. Before rerunning, verify paths to QIIME 2 artifacts, metabolomics distance matrices, metadata tables, UNITE taxonomy mappings, q2-fungal-traits metadata, and the `stats/disparity` and `stats/fungal_traits` output directories.

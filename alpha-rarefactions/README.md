# Alpha rarefactions

This folder documents rarefaction-depth selection and downstream diversity-table preparation for the combined LP5/LP7 HealthFerm sourdough amplicon datasets. The notebooks generate ASV, OTU, k-mer, core-metrics, relative-frequency, and annotated species-level outputs used by later microbiome, biogeography, and manuscript analyses.

## Notebook flow

1. `1_LP5_LP7_combined_16S_alpha_rarefactions.ipynb` filters the combined bacterial 16S dataset to sourdough samples, selects 1200 reads per sample, and prepares ASV, OTU, k-mer, relative-frequency, and annotated species-level tables.
2. `2_LP5_LP7_combined_16S_alpha_rarefactions_acetobacterales_lactobacillales.ipynb` repeats the 16S workflow for Lactobacillales and Acetobacterales, using 1000 reads per sample for this fermentation-relevant bacterial subset.
3. `3_LP5_LP7_combined_ITS_alpha_rarefactions.ipynb` filters the fungal ITS dataset to sourdough samples, selects 4150 reads per sample, and prepares ASV, OTU, k-mer, relative-frequency, and annotated species-level tables.
4. `4_LP5_LP7_combined_ITS_alpha_rarefactions_saccharomycetales_debaryomycetales.ipynb` repeats the ITS workflow for Saccharomycetales and Debaryomycetales, using 2500 reads per sample for this fermentation-relevant fungal subset.

## Notes for reuse

Notebook outputs are included as examples of expected QIIME 2 result formats, tables, and visual checks. Several cells depend on local LP5/LP7 integration paths, QIIME 2 artifacts, SILVA and UNITE reference files, taxonomy mapping tables, optional QIIME plugins, manual checks, exploratory downstream sections, and manually curated naming decisions. When rerunning, verify the selected rarefaction depths, metadata filenames, sample-ID formatting, taxonomy references, and which later exploratory cells are needed for the intended analysis.

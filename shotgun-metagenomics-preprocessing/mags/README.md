# Shotgun MAG preprocessing

This subfolder documents MAG quality filtering, dereplication, taxonomic classification, abundance estimation, and eggNOG-derived functional feature-table construction for the HealthFerm 100-sample shotgun subset.

## Workflow

1. `0_mag_classification_abundance_estimation.ipynb` is the commented driver notebook for MAG QC and abundance estimation. It documents BUSCO setup, MAG filtering, sourmash dereplication, Kraken2 classification, MAG length estimation, read-to-MAG mapping, abundance estimation, and final QZA export.
2. `1_get_busco.sh` and `2_run_busco.sh` fetch BUSCO references and evaluate MAG quality across bacterial, fungal, and plant lineages.
3. `3_filter_mags.sh` filters MAGs by completeness and contamination thresholds.
4. `4_derep_mags_bact.sh` and `4_derep_mags_fungi.sh` dereplicate bacterial and fungal MAGs with sourmash and mosh.
5. `5_classify_derep_mags_kraken2_bact.sh`, `5_classify_derep_mags_kraken2_fungi.sh`, `6_classify_derep_mags_kraken2_bact_to_features.sh`, and `6_classify_derep_mags_kraken2_fungi_to_features.sh` classify dereplicated MAGs and convert Kraken2 reports into taxonomy/feature outputs.
6. `7_mag_length_estimation_bact.sh` and `7_mag_length_estimation_fungi.sh` estimate MAG lengths and build MAG indexes.
7. `8_map_reads_to_mags.sh`, `9_collate_alignment_maps_mags.sh`, `9.1_collate_alignment_maps_mags2.sh`, and `10_mag_abundance_estimation.sh` map reads to dereplicated MAGs, collate alignment maps, and estimate MAG abundance.
8. `11_MAG_eggnog_annotation_extractions.ipynb` explores BUSCO and eggNOG outputs and extracts KEGG module, KO, pathway, BRITE, and CAZyme annotations.
9. `12_make_MAG_eggnog_functional_feature_tables.ipynb` combines MAG abundance with MAG-level functional annotations to create sample-level KO, pathway, and CAZyme feature tables.

## Notes for reuse

Notebook outputs are included as examples of expected BUSCO summaries, MAG filtering checks, eggNOG exports, and functional feature-table formats. Before rerunning, verify MAG cache keys, BUSCO lineages and thresholds, dereplication similarity threshold, Kraken2 database, read cache layout, MAG index keys, read-to-MAG map collation settings, eggNOG annotation artifacts, and required QIIME 2/MOSH, sourmash, BUSCO, and Python dependencies.

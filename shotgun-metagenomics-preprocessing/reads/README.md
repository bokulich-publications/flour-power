# Shotgun read preprocessing

This subfolder documents read-level taxonomic classification and abundance estimation for the HealthFerm 100-sample shotgun subset.

## Workflow

1. `0_read_classification_abundance_estimation.ipynb` is the commented driver notebook for the read workflow. It records cache setup, Kraken2 read classification, collation of per-sample outputs, Bracken abundance estimation, filtering/export steps, and final read-artifact merging.
2. `1_copy_data_from_one_cache_to_another.sh` copies per-sample fastp read artifacts into the working cache layout.
3. `2_classify_kraken2_reads_HF.sh` and `2_classify_kraken2_reads_HF_batches.sh` classify reads with Kraken2, either across all sample caches or in smaller batches.
4. `3_collate_outputs_kraken_reads.sh` collates per-sample Kraken2 reports and hit outputs into all-sample cache artifacts.
5. `4_read_abundance_estimation.sh` estimates taxonomic abundances from collated Kraken2 reports with Bracken.
6. `5_fetch_reads_from_cache_to_qza.sh` fetches per-sample read artifacts from cache into QZA files.
7. `6_combine_read_qzas_into_one_qza.sh` combines per-sample read QZAs into one all-sample read artifact.

## Notes for reuse

Notebook outputs are included as examples of expected cache keys, Kraken2/Bracken outputs, and command logs. Before rerunning, verify the per-sample cache layout, fastp read key naming, Kraken2/Bracken database keys, batch size and `BATCH_ID` settings, output cache paths, and required QIIME 2/MOSH environment.

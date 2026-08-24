# ENA uploads

This folder documents preparation and submission of HealthFerm raw amplicon sequencing data to the European Nucleotide Archive (ENA). The notebooks cover metadata reconciliation, demultiplexed read filtering, ENA metadata artifact creation, identifier checks, submission with `q2-ena-uploader`, and receipt export for LP5 and LP7 16S/ITS data.

## Notebook flow

1. `1_LP5_16S_ENA_upload.ipynb` prepares and submits the LP5 bacterial 16S raw read set and ENA metadata.
2. `1_LP5_ITS_ENA_upload.ipynb` prepares and submits the LP5 fungal ITS raw read set and ENA metadata.
3. `2_LP7_16S_ENA_upload.ipynb` prepares and submits the LP7 bacterial 16S raw read set and ENA metadata.
4. `2_LP7_ITS_ENA_upload.ipynb` prepares and submits the LP7 fungal ITS raw read set and ENA metadata.

## Notes for reuse

The notebooks retain their original code, outputs, terminal-command records, and manual ENA validation notes. They depend on local upload directories, run-specific metadata files, demultiplexed QIIME 2 artifacts, `seq_ids.tsv` mapping files, prepared `study_metadata.tsv`, `sample_metadata.tsv`, and `experiment_metadata.tsv` files, ENA credentials set as environment variables, and a QIIME 2 environment with `q2-ena-uploader`. When rerunning, verify sample-ID normalization, country and collection-date formatting accepted by ENA, target marker metadata, and that FASTQ aliases exactly match ENA sample aliases before submission.

LP5 and LP7 were independent sequencing runs. For samples sequenced in both runs, reads were combined for analysis to increase read depth, but only after denoising, filtering, and cleaning had been completed separately for each run to reduce run-associated biases. All downstream analyses were then performed on the combined LP5/LP7 data.

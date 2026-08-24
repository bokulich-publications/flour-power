# Amplicon preprocessing

This folder documents preprocessing of 16S and ITS amplicon data for the LP5 and LP7 sourdough sequencing runs. The notebooks move from raw FGCZ FASTQ download and QIIME 2 import, through DADA2 denoising, marker-specific taxonomic classification, contaminant and low-abundance filtering, and finally LP5/LP7 merging for downstream citizen-report and manuscript analyses.

## Notebook flow

1. `1_getting_and_preparing_data_LP5.ipynb` and `1_getting_and_preparing_data_LP7.ipynb` record raw data download, FASTQ organization, QIIME 2 import, primer/adaptor trimming, DADA2 denoising, and first read-quality checks for each sequencing run.
2. `2_LP5_16S_filtering_cleaning.ipynb` and `2.1_LP7_16S_filtering_cleaning.ipynb` classify and clean bacterial 16S ASVs, including HF sample filtering, non-bacterial read removal, decontam screening, low-abundance filtering, taxonomic inspection, and sourdough-only output preparation.
3. `2_LP5_ITS_filtering_cleaning.ipynb` and `2.1_LP7_ITS_filtering_cleaning.ipynb` classify and clean fungal ITS ASVs, including non-fungal read removal, decontam screening, removal of macrofungal/lichenized/mycorrhizal groups where appropriate, taxonomic inspection, and sourdough-only output preparation.
4. `3_Combining_LP5_LP7_data_16S.ipynb` and `3_Combining_LP5_LP7_data_ITS.ipynb` harmonize sample identifiers, merge LP5 and LP7 feature tables and representative sequences, and generate closed-reference clustered outputs for downstream analyses.

## Notes for reuse

Notebook outputs are included as examples of expected command outputs, tables, and visual checks. Several steps depend on external paths on the HEST cloud, group NAS, local storage volumes, visual checks, and manual inspection or editing of intermediate metadata tables. When rerunning, verify paths, QIIME 2 environment versions, classifier/reference files, and manually curated exclusion lists before producing final artifacts.

LP5 and LP7 were independent sequencing runs. For samples sequenced in both runs, reads were combined for downstream analysis to increase read depth, but only after denoising, filtering, and cleaning had been completed separately for each run to reduce run-associated biases. All downstream analyses were then performed on the combined LP5/LP7 data.

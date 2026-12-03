# Amplicon preprocessing

This folder records 16S and ITS amplicon preprocessing for the LP5 and LP7 sequencing runs: FASTQ retrieval/import, DADA2 denoising, classification, contaminant screening, abundance/taxonomy filtering, and merging of cleaned feature counts. Shared cleaning includes HealthFerm sourdough and other fermented-food samples; separate branches prepare sourdough-only outputs.

## Notebook flow

| Stage | Notebooks | Main products and dependencies |
| --- | --- | --- |
| Retrieval and denoising | [LP5](1_getting_and_preparing_data_LP5.ipynb), [LP7](1_getting_and_preparing_data_LP7.ipynb) | Retrieve FGCZ deliveries, organize marker-specific FASTQs, import and review quality, then produce `dada1` tables, sequences, and statistics. LP7 also records manual metadata harmonization and read-recovery/plate diagnostics. |
| Bacterial cleaning | [LP5 16S](2_LP5_16S_filtering_cleaning.ipynb), [LP7 16S](2.1_LP7_16S_filtering_cleaning.ipynb) | Classify with the SILVA region-specific reference, remove listed off-target taxa, inspect decontam scores, remove controls, and apply abundance/taxonomy filters before sourdough-only exports. |
| Fungal cleaning | [LP5 ITS](2_LP5_ITS_filtering_cleaning.ipynb), [LP7 ITS](2.1_LP7_ITS_filtering_cleaning.ipynb) | Classify with UNITE, remove listed non-fungal assignments, review decontam, and apply curated guild/taxonomic exclusions. Preserve shared `filt-7` artifacts and the separate sourdough `filt-8-sd` branch. |
| Run integration | [Combine 16S](3_Combining_LP5_LP7_data_16S.ipynb), [combine ITS](3_Combining_LP5_LP7_data_ITS.ipynb) | Stage cleaned run-specific artifacts and metadata, group matching biological sample IDs, sum overlapping counts, and merge sequences. Additional reporting branches cluster against SILVA at 99% or UNITE at 90%. |

LP5 and LP7 were denoised and cleaned separately before combining feature counts. LP7 includes resequenced LP5 material; the curated identifier mapping determines which counts are summed. Use the merged ASV tables/sequences for [alpha-rarefaction preparation](../alpha-rarefactions/README.md). The 16S combining notebook's SILVA 99% reporting branch is distinct from the SILVA 97% OTUs generated in that later folder.

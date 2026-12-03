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

## Notes for reuse

- The notebooks mix terminal/cloud commands, Python cells, manual transfers, and curated metadata inputs. Check FGCZ deliveries, HEST/NAS/local paths, QIIME 2 environments/plugins, and reference versions. Treat saved quality plots and read-count notes as records of the original runs, then review new inputs before reusing trimming settings.
- The retained denoising uses forward-only ITS after primer/adaptor trimming and paired 16S truncated to 150 bp in each direction. Alternate commands and parameter ideas remain annotated as trials. LP7 metadata linking requires manual review, including possible collisions from the 23-character sample-renaming rule.
- Decontam screening uses `UniqueFeaturesCount` as its frequency covariate and negative-control labels for prevalence. Removal was not retained for either 16S run or LP5 ITS; those branches continue from the pre-decontam tables. LP7 ITS applies removal at threshold 0.03. A `decontam/` path alone does not establish that feature removal occurred.
- The retained abundance filter requires at least 10 total reads per feature and presence in at least one sample. Earlier 20-read/two-sample trials write to the same output paths. Review the active artifact and exact exclusion commands; the historical taxonomic notes include choices that differ from the final command lists.
- Match tables and representative sequences by provenance and feature IDs when staging merge inputs. Some combining filenames differ from the cleaning notebooks' exported suffixes. Select shared sourdough/fermented-food artifacts or sourdough-only artifacts according to the downstream workflow.
- LP7 read-count/plate diagnostics and other inspection cells can depend on interactive objects or earlier helper versions. Follow the section notes before a fresh-kernel run. Embedded figures, saved outputs, and manual taxonomy decisions document earlier analysis states.

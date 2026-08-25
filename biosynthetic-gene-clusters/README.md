# Biosynthetic gene clusters

This folder contains the antiSMASH workflow for detecting biosynthetic gene clusters (BGCs) in shotgun contigs, parsing KnownClusterBlast/MiBiG evidence, classifying biosynthetic dark matter, and analyzing BGC patterns across sourdough taxa and community classes.

## Workflow

1. `0_antismash_bgc_annotations_of_contigs.ipynb` documents the setup and cluster workflow for running antiSMASH on bacterial and fungal contigs. It covers scripts `1_` to `7_`, including antiSMASH database download, bacterial antiSMASH arrays, MMseqs/UniRef database setup, MetaEuk-based fungal gene prediction, fungal antiSMASH runs, failed-output checks, duplicate-CDS cleanup, and fungal reruns.
2. `8_contig_antismash_data_extraction.ipynb` documents extraction and post-processing of antiSMASH outputs. It covers scripts `9_` to `18_`, including region/status extraction, KnownClusterBlast and MiBiG parsing, contig-taxonomy rebuilding, master region-table construction, dark-matter threshold sweeps, final BGC classification, and taxonomy/product aggregation.
3. `19_antismash_dark_matter_sensitivity_tests.ipynb` and `19_antismash_dark_matter_sensitivity_tests_fungi.ipynb` evaluate threshold sensitivity for bacterial and fungal dark-matter classification and record the final threshold configuration.
4. `20_antismash_dark_matter_bacteria_and_fungi.ipynb` summarizes bacterial and fungal biosynthetic dark matter by status, product, taxonomy, and sourdough community-type exposure.
5. `21_antismash_dark_matter_bacteria_diversity.ipynb` maps bacterial BGC potential to samples and tests BGC alpha- and beta-diversity patterns across sourdough community classes.

## Script groups

- `1_get_antismash_databases.sh` downloads and stages antiSMASH databases.
- `2_antismash_bacteria_array.sh` runs antiSMASH on bacterial contigs.
- `3_build_mmseqs_uniref100.sh`, `3.1_build_mmseqs_uniref90.sh`, `4_metaeuk_antismash_fungi_array.sh`, and `4.1_metaeuk_antismash_fungi_array_large_files.sh` support MetaEuk gene prediction and fungal antiSMASH runs.
- `5_dedup_gff_cds.py`, `6_indices_missing_antismash.sh`, and `7_rerun_antismash_fun_only.sh` support failed fungal-job diagnosis and reruns.
- `9_collect_antismash_areas_v804.py` through `18_classify_and_aggregate_bgc_by_taxonomy.py` parse antiSMASH outputs, add MiBiG evidence, rebuild taxonomy mappings, classify BGC status, and aggregate results by taxonomy and product.

## Notes for reuse

Notebook outputs are included as examples of expected antiSMASH summaries, threshold diagnostics, BGC tables, and figure appearance. Before rerunning, verify antiSMASH and MetaEuk/MMseqs database paths, SLURM array lists, bacterial and fungal contig FASTA naming, Kraken contig-taxonomy inputs, MiBiG/KnownClusterBlast output structure, selected dark-matter thresholds, local output paths, and required Python, QIIME 2, scikit-bio, and plotting dependencies.

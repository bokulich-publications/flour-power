# Biosynthetic gene clusters

This folder contains the antiSMASH workflow for detecting biosynthetic gene clusters (BGCs) in shotgun contigs, parsing KnownClusterBlast/MiBiG evidence, classifying biosynthetic dark matter, and analyzing BGC patterns across sourdough taxa and community classes.

## Workflow

| Stage | Notebooks | Purpose and dependencies |
| --- | --- | --- |
| Run antiSMASH | [Setup and cluster jobs](0_antismash_bgc_annotations_of_contigs.ipynb) | Database preparation, bacterial arrays, fungal MetaEuk prediction, antiSMASH runs, failed-output checks, duplicate-CDS cleanup, and selected reruns. Companion scripts `1_`–`7_`. |
| Extract and classify | [Region post-processing](8_contig_antismash_data_extraction.ipynb) | Audit outputs, parse reference hits, repair contig-taxonomy joins, build region masters, run sweeps, and generate `thresholded_v0` classifications. Companion scripts `9_`–`18_`. |
| Threshold sensitivity | [Bacteria](19_antismash_dark_matter_sensitivity_tests.ipynb), [fungi](19_antismash_dark_matter_sensitivity_tests_fungi.ipynb) | Load precomputed sweep summaries and parameter tables, plot status/product sensitivity, and record the selected classifier settings. |
| Status summaries and projected exposure | [Bacterial/fungal summaries](20_antismash_dark_matter_bacteria_and_fungi.ipynb) | Summarize statuses, products, and taxonomy, then project taxon-level dark-matter rates onto amplicon composition. Its BGC-count branch loads matrices and metadata exported by notebook 21. |
| Projected bacterial BGC diversity | [Taxon-based potential profiles](21_antismash_dark_matter_bacteria_diversity.ipynb) | Build species/genus BGC matrices, project onto 16S relative abundances, and compare alpha diversity, PERMANOVA, dispersion, and ordinations across classes. |
| Contig-recruitment ecology | [Focused ecology figures](22_BGC_ecology_final_figure.ipynb) | Use bacterial/fungal region annotations, recruited parent-contig profiles, sample mapping, and class labels for the shotgun subset. Compare grouped-label richness, products, PERMDISP/PERMANOVA, PCoA, and aggregation sensitivity. |

Numbering groups analysis stages rather than defining one complete linear run. Bacterial/fungal contig preparation is documented in [shotgun contig preprocessing](../shotgun-metagenomics-preprocessing/contigs/README.md), and the class labels come from the [community-type workflow](../sourdough-community-types/README.md). Generate the species/genus matrices and BGC metadata in notebook 21 before using that branch of notebook 20. Notebook 22 uses direct contig-recruitment inputs instead of the taxon-based projections in notebooks 20/21.

## Script groups

- `1_get_antismash_databases.sh` downloads and stages antiSMASH databases.
- `2_antismash_bacteria_array.sh` runs antiSMASH on bacterial contigs.
- `3_build_mmseqs_uniref100.sh`, `3.1_build_mmseqs_uniref90.sh`, `4_metaeuk_antismash_fungi_array.sh`, and `4.1_metaeuk_antismash_fungi_array_large_files.sh` support MetaEuk gene prediction and fungal antiSMASH runs.
- `5_dedup_gff_cds.py`, `6_indices_missing_antismash.sh`, and `7_rerun_antismash_fun_only.sh` support failed fungal-job diagnosis and reruns.
- `9_collect_antismash_areas_v804.py` through `18_classify_and_aggregate_bgc_by_taxonomy.py` parse antiSMASH outputs, add MiBiG evidence, rebuild taxonomy mappings, classify BGC status, and aggregate results by taxonomy and product.

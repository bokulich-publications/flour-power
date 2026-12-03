# Metagenomics-informed functional inference

This folder prepares validation inputs and benchmark figures for `intelligrate.extrapolate`, then explores inferred bacterial functional potential alongside metabolite modules and sourdough community classes. Baselines include standard PICRUSt2 and PICRUSt2 with a sourdough-specific database.

Prediction/evaluation runs use the external [Intelligrate workflow](https://github.com/anninameyer/Intelligrate). The custom database is built separately with [Custom-PICRUSt2-DB](https://github.com/michelleneugebauer/Custom-PICRUSt2-DB); its construction is outside this folder.

## Validation and benchmarking

| File | Role and handoff |
| --- | --- |
| [1 — Standard PICRUSt2](1_picrust2_16S.ipynb) | Records installation history, the Colab route, QIIME 2 input preparation, and the retained standalone Euler workflow. These sections span separate environments. |
| [2 — Euler SLURM script](2_run_picrust2_for_16S.sh) | Runs the PICRUSt2 pipeline using staged sequence/table inputs and cluster-specific paths/resources. |
| [3 — HealthFerm pathway validation inputs](3_preprocessing_kNN_test_dataset_HF_pathway_table.ipynb) | Maps MAG-derived pathway profiles to sample IDs, checks alignment with external k-mer inputs, and exports full/subset tables plus superclass mappings. |
| [3.1 — KO/EC validation inputs](3.1_preprocessing_kNN_test_datasets.ipynb) | Prepares HMP, Indian, primate, and HealthFerm validation tables; combines custom per-ASV PICRUSt2 predictions with ASV abundances; reconciles annotations; exports body-site and EC subsets. |
| [4 — Benchmark figures](4_benchmarking_figs_intelligrate_extrapolate_HF_sourdough.ipynb) | Loads precomputed standard/custom/pathway comparison metrics from Intelligrate and assembles figures. Inference and metric calculation happen upstream. |

The preparation notebooks export validation inputs rather than fitting prediction models. Some missing-function annotations are exported for review outside the notebooks and then reloaded from completed TSVs. Those files must exist before continuing past the handoff.

## Functional associations and diversity

| Notebook | Analysis |
| --- | --- |
| [5 — KO-focused module associations](5_microbiome_metabolome_community_types_only_KO_associations.ipynb) | Relates predicted functions to precomputed WGCNA modules/classes, explores broad categories, builds MAG-derived taxon profiles, and examines species fingerprints and selected MIND-related scores. |
| [5.1 — Pathway-focused module associations](5.1_microbiome_metabolome_community_types_only_PWY_associations.ipynb) | Uses pathway-to-KEGG/category aggregation for the module analysis, while retaining KO-based taxon fingerprints and exploratory follow-ups. |
| [6 — KO diversity](6_functional_potential_diversity_KOs.ipynb) | Uses Intelligrate KO predictions for richness, Shannon diversity, evenness, Jaccard/Bray–Curtis distances, class tests, and ordination figures. |
| [6.1 — Pathway diversity](6.1_functional_potential_diversity_PWYs.ipynb) | Uses the dated annotated KEGG pathway table for the corresponding pathway analysis. Its input differs from the KO notebook. |

These notebooks consume existing [community assignments](../sourdough-community-types/README.md), [WGCNA metabolite modules](../metabolomics-analysis/README.md), [network summaries](../networks/README.md), functional predictions, and [MAG/taxonomy mappings](../shotgun-metagenomics-preprocessing/mags/README.md). Functional category annotation is documented in [superpathway annotation](../superpathway-nlp-classifier/README.md). Module correlations use BH correction within module/class families. Species fingerprints compare a focal aggregated profile with background species profiles; they are descriptive specificity scores rather than replicated sample-level differential-abundance tests.

In both diversity notebooks, richness uses a `1e-6` cutoff, while Shannon/evenness and beta distances use the original profiles. Inspect PERMDISP alongside PERMANOVA, and check that reloaded PERMANOVA workbooks match the current inputs before plotting.

## Targeted pathway/KO–metabolite associations

| Notebook | Configured functional input |
| --- | --- |
| [7 — Aromatic pathway abundances](7_aromatic_pathway_metabolite_correlations_pathway_abundances.ipynb) | CLR-transformed annotated KEGG pathway profiles. |
| [7.1 — Aromatic pathway gene-content estimates](7.1_aromatic_pathway_metabolite_correlations_pathway_counts.ipynb) | Per-sample pathway gene-content estimates based on MAG mapping. The retained `PATHWAY_SCALE="clr"` is a label, not a transformation of this input. |
| [8 — Polyol KO gene-content estimates](8_polyol_pathway_metabolite_correlations_ko_counts.ipynb) | Selected enzyme/KO gene-content estimates. |
| [8.1 — Polyol pathway gene-content estimates](8.1_polyol_pathway_metabolite_correlations_pathway_counts.ipynb) | Selected carbohydrate/polyol-related pathway gene-content estimates. |

These are alternative analyses, not successive pipeline steps. Each joins functional profiles with annotated log-metabolites and class metadata, calculates overall/within-class/class-adjusted rank correlations, and applies BH correction separately for each scope. The retained minimum is only three complete samples and three unique values; inspect sample counts and uncertainty in small classes. Lollipop plots can fall back to nominal hits when no FDR-significant hits exist, and forest intervals use an approximate Fisher-z calculation.

Start these notebooks with a fresh kernel: preexisting DataFrames take precedence over configured file paths. Aromatic variants share `stats/aromatic_pathway_metabolite/`; polyol variants share `stats/polyol_pathway_metabolite/`. Some filenames overlap, and many figures are saved under `OUT` despite the separate `OUT_FIG` directory. Preserve variant-specific results before rerunning siblings.

## Reuse

Paths refer to the original analysis data tree and local Intelligrate checkout, rather than data bundled in this folder. Check working directories, dated filenames, sample-ID normalization, exact functional labels, and annotation versions. The preparation notebooks record `qiime2-moshpit-2025.4`; PICRUSt2/Colab/Euler stages use their own environments. Downstream analysis requires the scientific Python/QIIME 2 packages imported in each notebook.

Saved outputs record historical runs and are not evidence that current inputs have been rerun. Predicted abundances and MAG-derived gene-content estimates describe functional potential; correlations do not establish expression, metabolite production, or flux.

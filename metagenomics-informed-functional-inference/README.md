# Metagenomics-informed functional inference

This folder validates metagenomics-informed functional inference for HealthFerm sourdoughs. The main method evaluated here is `intelligrate.extrapolate` from the Intelligrate Python package (<https://github.com/anninameyer/Intelligrate>). Its predictions are benchmarked against standard PICRUSt2 and against PICRUSt2 run with a sourdough-specific custom database.

The sourdough custom PICRUSt2 database itself is built outside this repository with the Custom-PICRUSt2-DB pipeline: <https://github.com/michelleneugebauer/Custom-PICRUSt2-DB>. This folder uses the resulting custom-database PICRUSt2 outputs for validation and benchmarking, rather than documenting the database-building pipeline itself.

## Workflow

1. `1_picrust2_16S.ipynb` documents the standard PICRUSt2 run on HealthFerm 16S ASV data, including installation attempts, QIIME 2 artifact preparation, Google Colab notes, and the final Euler run.
2. `2_run_picrust2_for_16S.sh` is the SLURM script used for the cluster PICRUSt2 full-pipeline run, producing KO, EC, and pathway abundance artifacts.
3. `3_preprocessing_kNN_test_dataset_HF_pathway_table.ipynb` prepares HealthFerm pathway-level validation tables from MAG-derived pathway profiles for Intelligrate extrapolate.
4. `3.1_preprocessing_kNN_test_datasets.ipynb` prepares KO and EC validation datasets for Intelligrate extrapolate, including HMP, Indian, primate, standard PICRUSt2, sourdough custom-database PICRUSt2, and shotgun functional tables.
5. `4_benchmarking_figs_intelligrate_extrapolate_HF_sourdough.ipynb` creates benchmarking figures comparing Intelligrate extrapolate against standard PICRUSt2, custom-database PICRUSt2, and pathway-level prediction baselines.
6. `5_microbiome_metabolome_community_types_only_KO_associations.ipynb` links Intelligrate-predicted KO/pathway functional potential to metabolite WGCNA modules, sourdough community types, and focal taxa.
7. `6_functional_potential_diversity_KOs.ipynb` tests alpha- and beta-diversity patterns in Intelligrate-predicted KO functional potential across sourdough community classes.

## Notes for reuse

Notebook outputs are included as examples of expected validation tables, benchmarking summaries, and figure appearance. Before rerunning, verify the Intelligrate version, standard PICRUSt2 version, custom PICRUSt2 database output files, KO/EC/pathway annotation mappings, MAG-derived shotgun functional tables, sample-ID normalization, local Intelligrate result paths, and required QIIME 2, PICRUSt2, scikit-bio, and plotting dependencies.

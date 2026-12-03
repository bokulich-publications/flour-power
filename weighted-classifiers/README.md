# Weighted classifiers

This folder contains workflows for selecting the shotgun sequencing subset and evaluating shotgun-informed weighted amplicon classifiers for HealthFerm 16S and ITS data.

## Workflow

1. `0_k10_medoids_sample_subselection_genetic_algorithm.ipynb` documents the original sample-subselection workflow used to choose approximately 100 representative samples for shotgun sequencing. It combines k-medoids clustering on merged 16S/ITS Bray-Curtis distances with metadata- and geography-aware genetic-algorithm optimization. The packaged workflow is available as `intelligrate.subset` in [Intelligrate](https://github.com/anninameyer/Intelligrate).
2. `1_weighted_classifiers_reclassify_SILVA.ipynb` and `1_weighted_classifiers_UNITE.ipynb` prepare SILVA and UNITE reference data, reclassify reference sequences against Kraken2/NCBI taxonomy where needed, and generate QIIME-compatible taxonomy artifacts for classifier training.
3. `4_weighted_classifiers_making_weights_reads.ipynb`, `4_weighted_classifiers_making_weights_contigs.ipynb`, and `4_weighted_classifiers_making_weights_mags.ipynb` build q2-clawback class weights from shotgun read, contig, and MAG taxonomic profiles and train weighted classifiers where appropriate.
4. `5_classifier_tests_16S_all_classifications.ipynb` and `6_classifier_tests_ITS_all_classifications.ipynb` test unweighted, amplicon-weighted, reclassified-reference, and shotgun-weighted classifiers on HealthFerm amplicon data.
5. `5_classifier_16S_all_classifications_cleaning_ferm_rel.ipynb` and `6_classifier_ITS_all_classifications_cleaning_ferm_rel.ipynb` apply selected classifiers to fermentative-taxon subsets and clean the resulting taxonomy and feature tables.
6. `7_classifier_tests_16S_visuals.ipynb` and `7_classifier_tests_ITS_visuals_with_unite_ncbi_reclassification.ipynb` compare classifier confidence and taxonomic assignments across weighted and unweighted classifications.
7. `8_classifier_tests_16S_visuals_diversity_shifts.ipynb` and `8_classifier_tests_ITS_visuals_diversity_shifts.ipynb` quantify how classifier choice changes taxonomic profiles, Mantel similarities, alpha diversity, label disagreement, and final cleaned taxonomy summaries.

## Scripts

Shotgun taxonomy inputs are documented in the preprocessing guides for [reads](../shotgun-metagenomics-preprocessing/reads/README.md), [contigs](../shotgun-metagenomics-preprocessing/contigs/README.md), and [MAGs](../shotgun-metagenomics-preprocessing/mags/README.md).

- `2_get_silva.sh` and `2_get_unite.sh` prepare SILVA and UNITE reference data and train selected weighted or unweighted reference classifiers.
- `3_classify_kraken2_silva.sh` and `3_classify_kraken2_unite.sh` classify reference sequences with Kraken2 so SILVA/UNITE labels can be aligned with NCBI-style shotgun classifications.

## Notes for reuse

Notebook outputs are included as examples of expected classifier outputs, taxonomic comparison tables, and figure appearance. Before rerunning, verify the selected shotgun sample subset, Intelligrate/package version if using the packaged sample-subselection algorithm, SILVA/UNITE reference versions, Kraken2 database, NCBI taxdump mapping, shotgun read/contig/MAG taxonomy tables, q2-clawback settings, final classifier choices, local artifact paths, and required QIIME 2, q2-moshpit, q2-clawback, scikit-bio, and plotting dependencies.

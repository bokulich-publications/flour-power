# MFA multi-omics integrations

This folder contains the multi-factor analysis (MFA) workflow used to integrate bacterial 16S ASVs, fungal ITS ASVs, metabolomics features, and KO functional predictions for the HealthFerm sourdough samples.

## Workflow

1. `1_MFA_16S_ITS_metabolome_KOs_ASV_level_collapsed.R` runs the MFA in R with FactoMineR. It aligns sample IDs across 16S, ITS, metabolomics, and KO tables, combines the four feature blocks, fits a five-component MFA, and exports sample coordinates, variable coordinates, contributions, cos2 values, group coordinates, eigenvalues, partial axes, and a text summary.
2. `2_MFA_16S_ITS_KOs_metabolomics.ipynb` annotates metabolite and KO feature names, imports the MFA outputs, creates 2D and 3D MFA plots, assigns five MFA-space clusters, tests cluster associations with metadata, overlays metadata vectors on biplots, and summarizes block contributions across MFA dimensions.

## Notes for reuse

Notebook outputs are included as examples of expected MFA tables and figure appearance. Before rerunning, verify the 16S, ITS, metabolomics, and Intelligrate KO input tables, sample-ID normalization, exported MFA file paths, metabolite and KO annotation files, selected five-cluster solution, metadata columns, and required R FactoMineR/factoextra and Python plotting/statistics dependencies.

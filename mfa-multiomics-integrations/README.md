# MFA multi-omics integration

This folder integrates four blocks for the HealthFerm sourdough samples: species-collapsed bacterial 16S relative abundances, species-collapsed fungal ITS relative abundances, log-transformed metabolomics, and KO profiles predicted with [Intelligrate](https://github.com/anninameyer/Intelligrate). Multiple factor analysis (MFA) is fitted in R; annotation, clustering, and most figures are handled in Python. The related prediction/validation inputs and downstream functional analyses are documented in [metagenomics-informed functional inference](../metagenomics-informed-functional-inference/README.md).

## Workflow

| File | Role |
| --- | --- |
| [1 — Fit and export MFA in R](1_MFA_16S_ITS_metabolome_KOs_ASV_level_collapsed.R) | Removes dashes/spaces from sample IDs, retains the shared samples in the same order, combines the four blocks, and fits FactoMineR MFA with `type = rep("c", 4)` and five dimensions. Exports sample/variable coordinates, variable contributions and cos2, group coordinates, eigenvalues, partial-axis coordinates, and a text summary. |
| [2 — Annotate and visualize MFA](2_MFA_16S_ITS_KOs_metabolomics.ipynb) | Reads the R exports, attaches metabolite/KO names, plots 2D/3D ordinations and biplots, explores clusters, tests metadata associations, and summarizes group coordinates and variable contributions. |

Run the R script before the notebook. Their handoff is the dated CSV collection under `stats/MFA/ASV_collapsed/`. The notebook consumes this fitted model's results; it does not refit MFA. Sample-ID cleaning can merge otherwise distinct labels, so inspect uniqueness and dropped samples when adapting the input tables.

## Reading the downstream analyses

The retained K-means solution uses five clusters fitted on **Dim.1 and Dim.2**, after an elbow plot for k = 2–10. These clusters describe this MFA projection and are not automatically the community classes used elsewhere. Metadata associations use chi-square tests for categorical variables and Kruskal–Wallis tests for numerical variables, with BH correction within the corresponding result families. Later plotting variants redefine earlier helpers and use selected variable lists.

In the notebook, `group_contrib` contains exported **group coordinates**; `group_contrib_sq` contains exported **variable contributions**. Check the actual table behind each cumulative/contribution plot. Similar group-coordinate curves alone do not establish equal block influence or biological independence. Predicted KO functions also describe inferred potential, rather than measured activity.

## Reuse

The data are external to this folder. Update the original absolute R paths and notebook-relative paths to the same four input tables, annotation files, metadata, and dated R exports. Run notebook cells in order from the original analysis data directory. R dependencies include FactoMineR, factoextra, and ggplot2; Python dependencies are listed in the notebook imports.

Check that `stats/MFA/ASV_collapsed/` and `Figs/MFA/` exist before exports. Saved outputs and the retained five-cluster choice describe the original run and should be reassessed when inputs change.

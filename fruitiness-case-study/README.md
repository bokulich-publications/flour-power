# Fruitiness case study

This folder documents the fruitiness-focused sensory case study for HealthFerm sourdoughs. It defines sensory proxies, prepares annotated feature tables, compares prediction layers, and explores fungal abundance states, community structure, enrichment, and sensory spatial autocorrelation.

## Notebook flow

| Analysis | Notebook | Main inputs and purpose |
| --- | --- | --- |
| Phenotype and annotation | [1. Sensory preparation](1_sensory_case_studies_integrations.ipynb) | Screen sensory fields, define the combined sourdough fruity/vegetal proxy and binary labels, and export annotated log-metabolomics and predicted KO tables. |
| Initial prediction | [2. Initial fruitiness models](2_fruitiness_predictions.ipynb) | Use July 2025 fermentation-relevant species tables, metabolomics, and selected metadata to predict intense fruitiness. Includes targeted associations and contingency-table screens. |
| Updated prediction | [2. KO extension](2_fruitiness_predictions2.ipynb) | Use February 2026 microbial tables, add predicted KOs, and compare individual/combined layers. Review this variant's broader metadata selection. |
| Fungal-state prediction | [3. Fungal presence and cutoffs](3_fruitiness_predictions_fruity_fungi_presence.ipynb) | Define targets for W. anomalus, M. servazzii, H. uvarum, H. valbyensis, and S. apicola; remove those species from fungal predictors; compare layers and inspect SHAP-associated metadata ranges. |
| Geographic fungal states | [4. Fungal enrichment surfaces](4_enrichments_fruity_fungi.ipynb) | Map supplied fruitiness-associated abundance intervals and alternative presence/cutoff states using sampling-corrected spatial smoothing. |
| Community structure and enrichment | [5. Multi-omics diversity](5_fruitiness_diversity_multi_omics.ipynb) | Use externally prepared MFA coordinates, class metadata, sensory variables, and fungal abundances for distance tests, dispersion, ordinations, and continuous/binary class enrichments. |
| Sensory spatial structure | [6. Fruitiness autocorrelation](6_autocorrelations_fruitiness.ipynb) | Build fruity/vegetal sensory dissimilarities and calculate Local Moran's I on neighborhood mean dissimilarity across radii. |

Notebook 1 supplies phenotype/annotation exports to prediction workflows. Other inputs, including species tables, predicted functional profiles, MFA coordinates, class labels, raw sensory mappings, and compiled AUC workbooks, are prepared separately. Related guides describe [functional inference](../metagenomics-informed-functional-inference/README.md), [MFA coordinates](../mfa-multiomics-integrations/README.md), and [community-class labels](../sourdough-community-types/README.md). Notebook numbers group related analyses; not every notebook is a mandatory sequential step.

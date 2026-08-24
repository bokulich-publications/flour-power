# Networks

This folder contains network analyses for HealthFerm sourdough bacterial and fungal communities, plus downstream integration of microbial network structure with metabolite modules.

## Notebook flow

1. `1_ITS_16S_sankeys_taxonomy.ipynb` creates bacterial and fungal taxonomy Sankey diagrams from 16S and ITS relative-abundance and taxonomy tables.
2. `2_ITS_16S_networks_cooccurrence_ferm_core_score.ipynb` builds fermentative-taxon co-occurrence networks using core-score-based node filtering and compares all-sample, household, and commercial sourdough networks.
3. `3_ITS_16S_networks_core_score.ipynb` and `3_ITS_16S_networks_ferm_core_score.ipynb` build sparse graphical-lasso microbial association networks for all taxa and fermentative taxa, respectively.
4. `4_ITS_16S_networks_all_core_score_sd_communities_and_functional_modules_pos_neg_edges.ipynb` and `4_ITS_16S_networks_ferm_core_score_sd_communities_and_functional_modules_pos_neg_edges.ipynb` construct signed, bootstrap-stable community-type networks with core-score filtering and summarize rewiring, centrality, signed balance, cross-kingdom mixing, and node roles.
5. `5_ITS_16S_networks_all_sd_communities_and_functional_modules_pos_neg_edges.ipynb` and `5_ITS_16S_networks_ferm_sd_communities_and_functional_modules_pos_neg_edges.ipynb` extend the signed community-type networks with metabolite WGCNA module summaries and taxon/edge-module association analyses.
6. `6_microbiome_metabolome_community_type_network_edges_all.ipynb` and `6_microbiome_metabolome_community_type_network_edges_ferm.ipynb` focus on selected microbiome-metabolome links between stable microbial network edges, taxa, and class-varying metabolite modules.

## Notes for reuse

Notebook outputs are included as examples of expected network tables, diagnostics, and figure appearance. Before rerunning, verify the 16S and ITS feature-table versions, taxonomy files, community-type metadata, core-score thresholds, graphical-lasso alpha choices, bootstrap stability thresholds, WGCNA metabolite module outputs, local output paths, and required Python network, scikit-learn, scikit-bio, statistics, and plotting dependencies.

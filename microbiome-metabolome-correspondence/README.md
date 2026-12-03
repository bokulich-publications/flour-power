# Microbiome–metabolome correspondence

These notebooks compare microbial and metabolomics distance/ordination spaces and explore fungal trait composition and taxon associations.

## Notebook map

| Notebook | Inputs and analysis |
| --- | --- |
| [1 — Separate microbiome/metabolome spaces](1_metabolome_microbiome_disparity.ipynb) | Loads 16S/ITS ASV, OTU, and k-mer distances for full/fermentation-related subsets plus precomputed metabolomics distances. Runs full-distance Mantel tests, then two-axis PCoA/Procrustes comparisons, exports, heatmaps, and selected overlays. |
| [2 — Combined microbiome spaces](2_metabolome_combined_microbiome_disparity.ipynb) | Aligns 16S/ITS feature tables, combines blocks using equal or fixed CFU-informed weights, computes combined Jaccard/Bray–Curtis distances, and compares two-axis PCoA spaces with metabolomics using Procrustes tests. |
| [3 — ITS fungal trait profiles](3_ITS_q2_fungal_traits_diversity.ipynb) | Maps ITS labels to UNITE/OTU IDs, imports existing q2-fungal-traits metadata, summarizes dominance/prevalence and growth-form composition, explores clusters, and tests growth-form associations with sample metadata. Exports the reannotated rarefied table used by notebook 4. |
| [4 — Taxon associations within growth forms](4_ITS_q2_fungal_traits_enrichments_no_norm.ipynb) | Uses that reannotated ITS table plus taxonomy/traits to compare filamentous fungal and yeast genera/orders across country/flour categories, followed by selected metadata correlations. |

Notebooks 1 and 2 are alternative correspondence analyses. The fungal-trait branch runs 3 → 4 and consumes an upstream trait export; it does not build the q2-fungal-traits database here.

## Interpreting the comparisons

Notebook 1 uses two-sided Spearman Mantel tests with 9,999 permutations and at least 10 shared samples. BH correction is applied jointly across valid tests from the three assay-pair families. Both correspondence notebooks use the **first two PCoA axes** for Procrustes, aligning each pair on shared IDs after ordination; sample sets can differ between pairs. Lower disparity indicates closer agreement in these reduced spaces. Procrustes tests use 1,000 row permutations and a plus-one p-value correction, without correction across pairs. Their percentile bounds describe the permutation null distribution rather than a confidence interval on observed disparity.

Notebook 2's retained CFU-informed weights are approximately 88% bacterial and 12% fungal, using one fixed recorded constant for all samples. These are analysis weights, not measured biomass fractions. Check the CFU metadata's log base against the implemented `np.exp` calculation; the weighting cell uses a hard-coded ratio rather than the recalculated median. Positive weighting affects abundance distances but can leave Jaccard presence/absence unchanged.

Notebook 3's three growth-form composition clusters are exploratory. Its metadata tests concern CLR growth-form variables, using Pearson correlations/one-way ANOVA with BH correction within each growth-form family. Database traits describe annotated potential phenotypes, rather than directly measured traits.

Despite `no_norm` in notebook 4's filename, it first converts the full ITS table to per-sample relative abundances. Yeast/filamentous subsets keep that denominator, rather than being renormalized within growth form. The helper called `bootstrapped_rank_test` shuffles pooled ranks, preserving group sizes; the country one-versus-rest block uses 1,000 shuffles and requires more than four samples per group. BH correction is applied within each collected test block. Later selected-taxon correlation panels are exploratory follow-ups.
